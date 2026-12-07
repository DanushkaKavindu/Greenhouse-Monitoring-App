/*
 * Verdant Smart Greenhouse — Main ESP32 Controller Firmware
 * Sensors: DHT22, Soil Moisture, Light (LDR), RS485 Soil NPK (MAX485), 0.96" I2C OLED
 * Cloud:   Firebase Realtime Database (100% Free Spark Plan)
 *
 * Required Arduino Libraries:
 *  - DHT sensor library (by Adafruit)
 *  - ArduinoJson (v7+, by Benoit Blanchon)
 *  - Adafruit SSD1306 (by Adafruit)
 *  - Adafruit GFX Library (by Adafruit)
 *
 * Complete ESP32 Pin Map:
 *  - DHT22 Data:          GPIO 4
 *  - Soil Moisture AO:    GPIO 34 (ADC1)
 *  - Light Sensor AO:     GPIO 35 (ADC1)
 *  - Relay Water Pump:    GPIO 26
 *  - Relay Cooling Fan:   GPIO 27
 *  - Relay Grow Light:    GPIO 25
 *  - OLED I2C SDA:        GPIO 21
 *  - OLED I2C SCL:        GPIO 22 (Addr 0x3C)
 *  - MAX485 RO (RX2):     GPIO 16
 *  - MAX485 DI (TX2):     GPIO 17
 *  - MAX485 DE + RE:      GPIO 18 (connect DE and RE together to GPIO 18)
 */

#include <WiFi.h>
#include <WiFiClientSecure.h>
#include <HTTPClient.h>
#include <Preferences.h>
#include <ArduinoJson.h>
#include <DHT.h>
#include <Wire.h>
#include <Adafruit_GFX.h>
#include <Adafruit_SSD1306.h>

// ===================== USER CONFIGURATION =====================
const char* WIFI_SSID     = "YOUR_WIFI_SSID";
const char* WIFI_PASSWORD = "YOUR_WIFI_PASSWORD";

const char* FIREBASE_DB_URL =
    "https://smart-greenhouse-63c5f-default-rtdb.asia-southeast1.firebasedatabase.app";
const char* BAY_ID = "bay01";

// Set true for standard active-LOW relay modules, false for active-HIGH relays
const bool RELAY_ACTIVE_LOW = true;

// Pin Definitions
#define DHT_PIN         4
#define DHT_TYPE        DHT22
#define SOIL_PIN        34
#define LIGHT_PIN       35
#define RELAY_PUMP_PIN  26
#define RELAY_FAN_PIN   27
#define RELAY_LIGHT_PIN 25
#define OLED_SDA_PIN    21
#define OLED_SCL_PIN    22
#define RS485_RX_PIN    16 // MAX485 RO
#define RS485_TX_PIN    17 // MAX485 DI
#define RS485_DE_RE_PIN 18 // MAX485 DE & RE tied together

// OLED Display (0.96" 128x64 I2C)
#define SCREEN_WIDTH    128
#define SCREEN_HEIGHT   64
#define OLED_RESET      -1
#define OLED_I2C_ADDR   0x3C

// Calibration values for analog soil moisture sensor (adjust after testing)
const int SOIL_DRY_ADC = 3400; // Reading in dry air
const int SOIL_WET_ADC = 1400; // Reading in water

// Sync interval
const unsigned long SYNC_INTERVAL_MS = 5000;
// ==============================================================

// Standard Modbus RTU query frames for RS485 Soil NPK Sensor (9600 baud, Slave ID 0x01)
const byte NPK_QUERY_N[] = {0x01, 0x03, 0x00, 0x1E, 0x00, 0x01, 0xE4, 0x0C};
const byte NPK_QUERY_P[] = {0x01, 0x03, 0x00, 0x1F, 0x00, 0x01, 0xB5, 0xCC};
const byte NPK_QUERY_K[] = {0x01, 0x03, 0x00, 0x20, 0x00, 0x01, 0x85, 0xC0};

DHT dht(DHT_PIN, DHT_TYPE);
Preferences prefs;
Adafruit_SSD1306 display(SCREEN_WIDTH, SCREEN_HEIGHT, &Wire, OLED_RESET);
bool oledReady = false;

// Local thresholds (persisted in ESP32 NVS so auto mode works even if Wi-Fi drops)
float tempMax  = 28.0;
float humMax   = 75.0;
float moistMin = 55.0;
float lightMin = 10000.0;

// Control state
bool isManualMode = false;
bool manualPump   = false;
bool manualFan    = false;
bool manualLight  = false;

// Current active relay outputs
bool currentPumpOn  = false;
bool currentFanOn   = false;
bool currentLightOn = false;

unsigned long lastSyncMs = 0;

void setRelay(int pin, bool turnOn) {
  if (RELAY_ACTIVE_LOW) {
    digitalWrite(pin, turnOn ? LOW : HIGH);
  } else {
    digitalWrite(pin, turnOn ? HIGH : LOW);
  }
}

int readNpkRegister(const byte* query, size_t len) {
  // Flush old bytes
  while (Serial2.available()) Serial2.read();

  // Transmit Modbus RTU request
  digitalWrite(RS485_DE_RE_PIN, HIGH);
  delay(5);
  Serial2.write(query, len);
  Serial2.flush();
  delay(5);
  digitalWrite(RS485_DE_RE_PIN, LOW);

  // Wait up to 300ms for 7-byte Modbus response
  byte buf[7];
  int idx = 0;
  unsigned long start = millis();
  while (millis() - start < 300 && idx < 7) {
    if (Serial2.available()) {
      buf[idx++] = Serial2.read();
    }
  }

  if (idx == 7 && buf[0] == 0x01 && buf[1] == 0x03 && buf[2] == 0x02) {
    return (buf[3] << 8) | buf[4]; // mg/kg
  }
  return -1; // Read error / probe disconnected
}

void showBootScreen(const char* line1, const char* line2) {
  if (!oledReady) return;
  display.clearDisplay();
  display.setTextSize(1);
  display.setTextColor(SSD1306_WHITE);
  display.setCursor(0, 12);
  display.println("VERDANT GREENHOUSE");
  display.drawLine(0, 24, 127, 24, SSD1306_WHITE);
  display.setCursor(0, 34);
  display.println(line1);
  display.setCursor(0, 48);
  display.println(line2);
  display.display();
}

void updateOledDashboard(float temp, float hum, float moist, float lux, int nVal, int pVal, int kVal) {
  if (!oledReady) return;
  display.clearDisplay();
  display.setTextColor(SSD1306_WHITE);
  display.setTextSize(1);

  // Header: Title + WiFi + Mode
  display.setCursor(0, 0);
  display.print("VERDANT ");
  display.print(WiFi.status() == WL_CONNECTED ? "WIFI" : "OFF ");
  display.print(" ");
  display.print(isManualMode ? "[MAN]" : "[AUTO]");
  display.drawLine(0, 9, 127, 9, SSD1306_WHITE);

  // Sensor Readings
  display.setCursor(0, 13);
  display.printf("T:%.1fC  H:%.0f%%", temp, hum);

  display.setCursor(0, 23);
  display.printf("M:%.0f%%   L:%.1fk", moist, lux / 1000.0f);

  display.setCursor(0, 33);
  display.printf("NPK:%d/%d/%d", nVal, pVal, kVal);

  // Bottom Relay Bar
  display.drawLine(0, 46, 127, 46, SSD1306_WHITE);
  display.setCursor(0, 52);
  display.printf("P:%s F:%s L:%s",
                 currentPumpOn ? "ON " : "OFF",
                 currentFanOn ? "ON " : "OFF",
                 currentLightOn ? "ON" : "OFF");

  display.display();
}

void loadLocalThresholds() {
  prefs.begin("verdant", true);
  tempMax  = prefs.getFloat("tempMax", 28.0);
  humMax   = prefs.getFloat("humMax", 75.0);
  moistMin = prefs.getFloat("moistMin", 55.0);
  lightMin = prefs.getFloat("lightMin", 10000.0);
  prefs.end();
}

void saveLocalThresholds() {
  prefs.begin("verdant", false);
  prefs.putFloat("tempMax", tempMax);
  prefs.putFloat("humMax", humMax);
  prefs.putFloat("moistMin", moistMin);
  prefs.putFloat("lightMin", lightMin);
  prefs.end();
}

void connectWiFi() {
  if (WiFi.status() == WL_CONNECTED) return;
  showBootScreen("Connecting Wi-Fi...", WIFI_SSID);
  Serial.print("Connecting to Wi-Fi");
  WiFi.mode(WIFI_STA);
  WiFi.begin(WIFI_SSID, WIFI_PASSWORD);
  int tries = 0;
  while (WiFi.status() != WL_CONNECTED && tries < 25) {
    delay(400);
    Serial.print(".");
    tries++;
  }
  Serial.println();
  if (WiFi.status() == WL_CONNECTED) {
    Serial.print("Wi-Fi Connected! IP: ");
    Serial.println(WiFi.localIP());
    showBootScreen("Wi-Fi Connected!", WiFi.localIP().toString().c_str());
    delay(800);
  } else {
    Serial.println("Wi-Fi offline — running local Auto-Threshold failsafe.");
    showBootScreen("Wi-Fi Offline", "Local Auto Mode ON");
    delay(800);
  }
}

float readSoilMoisturePercent() {
  int raw = analogRead(SOIL_PIN);
  float pct = map(raw, SOIL_DRY_ADC, SOIL_WET_ADC, 0, 100);
  return constrain(pct, 0.0f, 100.0f);
}

float readLightLux() {
  int raw = analogRead(LIGHT_PIN);
  float lux = (raw / 4095.0f) * 24000.0f;
  return constrain(lux, 0.0f, 24000.0f);
}

void applyActuators(float temp, float hum, float moist, float lux) {
  if (isManualMode) {
    currentPumpOn  = manualPump;
    currentFanOn   = manualFan;
    currentLightOn = manualLight;
  } else {
    currentPumpOn  = (moist < moistMin);
    currentFanOn   = (temp > tempMax) || (hum > humMax);
    currentLightOn = (lux < lightMin);
  }

  setRelay(RELAY_PUMP_PIN, currentPumpOn);
  setRelay(RELAY_FAN_PIN, currentFanOn);
  setRelay(RELAY_LIGHT_PIN, currentLightOn);

  Serial.printf("Mode: %s | Pump:%d Fan:%d Light:%d\n",
                isManualMode ? "MANUAL" : "AUTO",
                currentPumpOn, currentFanOn, currentLightOn);
}

void pushSensorsToFirebase(float temp, float hum, float moist, float lux, int nVal, int pVal, int kVal) {
  WiFiClientSecure client;
  client.setInsecure();
  HTTPClient http;

  String url = String(FIREBASE_DB_URL) + "/greenhouse/" + BAY_ID + "/sensors.json";
  http.begin(client, url);
  http.addHeader("Content-Type", "application/json");

  JsonDocument doc;
  doc["temperature"] = round(temp * 10.0) / 10.0;
  doc["humidity"]    = round(hum * 10.0) / 10.0;
  doc["moisture"]    = round(moist * 10.0) / 10.0;
  doc["lightLux"]    = round(lux);
  doc["nitrogen"]    = nVal;
  doc["phosphorus"]  = pVal;
  doc["potassium"]   = kVal;

  String payload;
  serializeJson(doc, payload);

  int code = http.PUT(payload);
  if (code >= 200 && code < 300) {
    Serial.println("Sensors synced to Firebase.");
  } else {
    Serial.printf("Sensor sync failed (HTTP %d)\n", code);
  }
  http.end();
}

void fetchControlAndThresholds() {
  WiFiClientSecure client;
  client.setInsecure();
  HTTPClient http;

  // 1. Fetch thresholds
  String threshUrl = String(FIREBASE_DB_URL) + "/greenhouse/" + BAY_ID + "/thresholds.json";
  http.begin(client, threshUrl);
  int code = http.GET();
  if (code == 200) {
    String body = http.getString();
    if (body != "null" && body.length() > 2) {
      JsonDocument doc;
      if (!deserializeJson(doc, body)) {
        float newTemp  = doc["tempMax"]  | tempMax;
        float newHum   = doc["humMax"]   | humMax;
        float newMoist = doc["moistMin"] | moistMin;
        float newLight = doc["lightMin"] | lightMin;

        if (newTemp != tempMax || newHum != humMax ||
            newMoist != moistMin || newLight != lightMin) {
          tempMax  = newTemp;
          humMax   = newHum;
          moistMin = newMoist;
          lightMin = newLight;
          saveLocalThresholds();
          Serial.println("Updated local NVS thresholds from Firebase.");
        }
      }
    }
  }
  http.end();

  // 2. Fetch control mode & manual relays
  String ctrlUrl = String(FIREBASE_DB_URL) + "/greenhouse/" + BAY_ID + "/control.json";
  http.begin(client, ctrlUrl);
  code = http.GET();
  if (code == 200) {
    String body = http.getString();
    if (body != "null" && body.length() > 2) {
      JsonDocument doc;
      if (!deserializeJson(doc, body)) {
        const char* modeStr = doc["mode"] | "auto";
        isManualMode = (strcmp(modeStr, "manual") == 0);
        if (doc["actuators"].is<JsonObject>()) {
          manualPump  = doc["actuators"]["pump"]  | false;
          manualFan   = doc["actuators"]["fan"]   | false;
          manualLight = doc["actuators"]["light"] | false;
        }
      }
    }
  }
  http.end();
}

void setup() {
  Serial.begin(115200);
  dht.begin();

  // Initialize RS485 NPK Sensor on Serial2 (9600 baud, 8N1)
  pinMode(RS485_DE_RE_PIN, OUTPUT);
  digitalWrite(RS485_DE_RE_PIN, LOW);
  Serial2.begin(9600, SERIAL_8N1, RS485_RX_PIN, RS485_TX_PIN);

  // Initialize I2C OLED (SDA=21, SCL=22)
  Wire.begin(OLED_SDA_PIN, OLED_SCL_PIN);
  if (display.begin(SSD1306_SWITCHCAPVCC, OLED_I2C_ADDR)) {
    oledReady = true;
    showBootScreen("Starting up...", "Loading settings");
  } else {
    Serial.println("OLED SSD1306 not found at 0x3C (check wiring).");
  }

  pinMode(RELAY_PUMP_PIN, OUTPUT);
  pinMode(RELAY_FAN_PIN, OUTPUT);
  pinMode(RELAY_LIGHT_PIN, OUTPUT);
  setRelay(RELAY_PUMP_PIN, false);
  setRelay(RELAY_FAN_PIN, false);
  setRelay(RELAY_LIGHT_PIN, false);

  loadLocalThresholds();
  connectWiFi();
}

void loop() {
  unsigned long now = millis();
  if (now - lastSyncMs >= SYNC_INTERVAL_MS) {
    lastSyncMs = now;

    float temp  = dht.readTemperature();
    float hum   = dht.readHumidity();
    if (isnan(temp) || isnan(hum)) {
      Serial.println("DHT22 read failed! Check wiring.");
      temp = 0.0;
      hum  = 0.0;
    }
    float moist = readSoilMoisturePercent();
    float lux   = readLightLux();

    // Read RS485 Soil NPK (returns 0 if sensor temporarily disconnected)
    int nVal = readNpkRegister(NPK_QUERY_N, sizeof(NPK_QUERY_N));
    delay(60);
    int pVal = readNpkRegister(NPK_QUERY_P, sizeof(NPK_QUERY_P));
    delay(60);
    int kVal = readNpkRegister(NPK_QUERY_K, sizeof(NPK_QUERY_K));
    if (nVal < 0) nVal = 0;
    if (pVal < 0) pVal = 0;
    if (kVal < 0) kVal = 0;

    Serial.printf("Temp:%.1fC | Hum:%.1f%% | Moist:%.1f%% | Light:%.0f | NPK:%d/%d/%d\n",
                  temp, hum, moist, lux, nVal, pVal, kVal);

    if (WiFi.status() != WL_CONNECTED) {
      connectWiFi();
    }

    if (WiFi.status() == WL_CONNECTED) {
      pushSensorsToFirebase(temp, hum, moist, lux, nVal, pVal, kVal);
      fetchControlAndThresholds();
    }

    applyActuators(temp, hum, moist, lux);
    updateOledDashboard(temp, hum, moist, lux, nVal, pVal, kVal);
  }
}
