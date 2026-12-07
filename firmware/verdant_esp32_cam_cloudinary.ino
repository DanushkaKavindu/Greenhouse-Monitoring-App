/*
 * Verdant Smart Greenhouse — ESP32-CAM (AI-Thinker) Cloudinary + Firebase Firmware
 *
 * How it works (100% Free — No Node.js Backend, No Firebase Storage):
 *  1. Captures an SVGA (800x600) JPEG snapshot from OV2640 camera.
 *  2. Uploads directly to Cloudinary unsigned preset (`verdant_cam`) in `greenhouse` folder.
 *  3. Saves the returned HTTPS `secure_url` to Firebase RTDB:
 *     /greenhouse/bay01/camera/latestUrl
 *  4. Auto-uploads every 10 minutes (to preserve Cloudinary free credits) AND listens to
 *     /greenhouse/bay01/camera/captureNow every 5s for instant Capture button presses!
 *
 * Required Arduino Libraries:
 *  - ArduinoJson (v7+, by Benoit Blanchon)
 *  - Board: "AI Thinker ESP32-CAM" (esp32 by Espressif Systems)
 *
 * Power Tip: Use a dedicated 5V 2A power supply to prevent brownout resets during Wi-Fi upload.
 */

#include <WiFi.h>
#include <WiFiClientSecure.h>
#include <HTTPClient.h>
#include <ArduinoJson.h>
#include "esp_camera.h"

// ===================== USER CONFIGURATION =====================
const char* WIFI_SSID     = "YOUR_WIFI_SSID";
const char* WIFI_PASSWORD = "YOUR_WIFI_PASSWORD";

// Cloudinary (100% Free Unsigned Upload)
const char* CLOUDINARY_HOST   = "api.cloudinary.com";
const char* CLOUDINARY_CLOUD  = "g7dm9yce";
const char* CLOUDINARY_PRESET = "verdant_cam";
const char* CLOUDINARY_FOLDER = "greenhouse";

// Firebase Realtime Database
const char* FIREBASE_DB_URL =
    "https://smart-greenhouse-63c5f-default-rtdb.asia-southeast1.firebasedatabase.app";
const char* BAY_ID = "bay01";

// Timing
const unsigned long AUTO_CAPTURE_INTERVAL_MS = 10UL * 60UL * 1000UL; // 10 minutes
const unsigned long TRIGGER_POLL_INTERVAL_MS = 5000UL;               // 5 seconds
// ==============================================================

// AI-Thinker ESP32-CAM Pin Map
#define PWDN_GPIO_NUM     32
#define RESET_GPIO_NUM    -1
#define XCLK_GPIO_NUM      0
#define SIOD_GPIO_NUM     26
#define SIOC_GPIO_NUM     27
#define Y9_GPIO_NUM       35
#define Y8_GPIO_NUM       34
#define Y7_GPIO_NUM       39
#define Y6_GPIO_NUM       36
#define Y5_GPIO_NUM       21
#define Y4_GPIO_NUM       19
#define Y3_GPIO_NUM       18
#define Y2_GPIO_NUM        5
#define VSYNC_GPIO_NUM    25
#define HREF_GPIO_NUM     23
#define PCLK_GPIO_NUM     22
#define FLASH_LED_PIN      4

unsigned long lastAutoCaptureMs = 0;
unsigned long lastTriggerPollMs = 0;

bool initCamera() {
  camera_config_t config;
  config.ledc_channel = LEDC_CHANNEL_0;
  config.ledc_timer   = LEDC_TIMER_0;
  config.pin_d0       = Y2_GPIO_NUM;
  config.pin_d1       = Y3_GPIO_NUM;
  config.pin_d2       = Y4_GPIO_NUM;
  config.pin_d3       = Y5_GPIO_NUM;
  config.pin_d4       = Y6_GPIO_NUM;
  config.pin_d5       = Y7_GPIO_NUM;
  config.pin_d6       = Y8_GPIO_NUM;
  config.pin_d7       = Y9_GPIO_NUM;
  config.pin_xclk     = XCLK_GPIO_NUM;
  config.pin_pclk     = PCLK_GPIO_NUM;
  config.pin_vsync    = VSYNC_GPIO_NUM;
  config.pin_href     = HREF_GPIO_NUM;
  config.pin_sccb_sda = SIOD_GPIO_NUM;
  config.pin_sccb_scl = SIOC_GPIO_NUM;
  config.pin_pwdn     = PWDN_GPIO_NUM;
  config.pin_reset    = RESET_GPIO_NUM;
  config.xclk_freq_hz = 20000000;
  config.pixel_format = PIXFORMAT_JPEG;

  if (psramFound()) {
    config.frame_size   = FRAMESIZE_SVGA; // 800x600 — sharp for Gemini Vision
    config.jpeg_quality = 12;
    config.fb_count     = 2;
  } else {
    config.frame_size   = FRAMESIZE_VGA;  // 640x480
    config.jpeg_quality = 14;
    config.fb_count     = 1;
  }

  esp_err_t err = esp_camera_init(&config);
  if (err != ESP_OK) {
    Serial.printf("Camera init failed (0x%x)\n", err);
    return false;
  }
  return true;
}

void connectWiFi() {
  if (WiFi.status() == WL_CONNECTED) return;
  Serial.print("Connecting ESP32-CAM to Wi-Fi");
  WiFi.mode(WIFI_STA);
  WiFi.begin(WIFI_SSID, WIFI_PASSWORD);
  int tries = 0;
  while (WiFi.status() != WL_CONNECTED && tries < 30) {
    delay(400);
    Serial.print(".");
    tries++;
  }
  Serial.println();
  if (WiFi.status() == WL_CONNECTED) {
    Serial.print("Connected! IP: ");
    Serial.println(WiFi.localIP());
  }
}

void updateFirebaseCameraUrl(const String& secureUrl) {
  WiFiClientSecure client;
  client.setInsecure();
  HTTPClient http;

  String url = String(FIREBASE_DB_URL) + "/greenhouse/" + BAY_ID + "/camera/latestUrl.json";
  http.begin(client, url);
  http.addHeader("Content-Type", "application/json");
  int code = http.PUT("\"" + secureUrl + "\"");
  Serial.printf("Firebase latestUrl PUT -> HTTP %d\n", code);
  http.end();
}

void resetCaptureTrigger() {
  WiFiClientSecure client;
  client.setInsecure();
  HTTPClient http;

  String url = String(FIREBASE_DB_URL) + "/greenhouse/" + BAY_ID + "/camera/captureNow.json";
  http.begin(client, url);
  http.addHeader("Content-Type", "application/json");
  http.PUT("false");
  http.end();
}

bool checkCaptureTrigger() {
  WiFiClientSecure client;
  client.setInsecure();
  HTTPClient http;

  String url = String(FIREBASE_DB_URL) + "/greenhouse/" + BAY_ID + "/camera/captureNow.json";
  http.begin(client, url);
  int code = http.GET();
  bool triggered = false;
  if (code == 200) {
    String body = http.getString();
    body.trim();
    triggered = (body == "true");
  }
  http.end();
  return triggered;
}

bool captureAndUploadToCloudinary() {
  // Brief flash pulse if needed (comment out if natural greenhouse light is enough)
  // digitalWrite(FLASH_LED_PIN, HIGH);
  // delay(120);

  camera_fb_t* fb = esp_camera_fb_get();
  // digitalWrite(FLASH_LED_PIN, LOW);

  if (!fb) {
    Serial.println("Camera capture failed!");
    return false;
  }

  Serial.printf("Captured %u bytes. Uploading to Cloudinary...\n", fb->len);

  WiFiClientSecure client;
  client.setInsecure();
  if (!client.connect(CLOUDINARY_HOST, 443)) {
    Serial.println("Cloudinary TLS connection failed!");
    esp_camera_fb_return(fb);
    return false;
  }

  String boundary = "----VerdantCamBoundary7MA4YWxkTrZu0gW";
  String head =
      "--" + boundary + "\r\n"
      "Content-Disposition: form-data; name=\"upload_preset\"\r\n\r\n" +
      String(CLOUDINARY_PRESET) + "\r\n"
      "--" + boundary + "\r\n"
      "Content-Disposition: form-data; name=\"folder\"\r\n\r\n" +
      String(CLOUDINARY_FOLDER) + "\r\n"
      "--" + boundary + "\r\n"
      "Content-Disposition: form-data; name=\"file\"; filename=\"esp32cam.jpg\"\r\n"
      "Content-Type: image/jpeg\r\n\r\n";
  String tail = "\r\n--" + boundary + "--\r\n";

  size_t totalLen = head.length() + fb->len + tail.length();
  String path = "/v1_1/" + String(CLOUDINARY_CLOUD) + "/image/upload";

  client.println("POST " + path + " HTTP/1.1");
  client.println("Host: " + String(CLOUDINARY_HOST));
  client.println("Content-Length: " + String(totalLen));
  client.println("Content-Type: multipart/form-data; boundary=" + boundary);
  client.println("Connection: close");
  client.println();
  client.print(head);

  // Stream JPEG buffer in 2KB chunks
  const size_t chunkSize = 2048;
  size_t sent = 0;
  while (sent < fb->len) {
    size_t toSend = min(chunkSize, fb->len - sent);
    client.write(fb->buf + sent, toSend);
    sent += toSend;
  }
  client.print(tail);
  esp_camera_fb_return(fb);

  // Read HTTP response
  String responseBody = "";
  bool headersEnded = false;
  unsigned long startWait = millis();
  while ((client.connected() || client.available()) && millis() - startWait < 15000) {
    if (client.available()) {
      String line = client.readStringUntil('\n');
      if (!headersEnded) {
        if (line == "\r") headersEnded = true;
      } else {
        responseBody += line;
      }
    }
  }
  client.stop();

  // Extract secure_url from JSON
  int jsonStart = responseBody.indexOf('{');
  if (jsonStart >= 0) {
    responseBody = responseBody.substring(jsonStart);
  }

  JsonDocument doc;
  if (!deserializeJson(doc, responseBody)) {
    const char* secureUrl = doc["secure_url"];
    if (secureUrl && strlen(secureUrl) > 10) {
      Serial.print("Cloudinary Upload Success: ");
      Serial.println(secureUrl);
      updateFirebaseCameraUrl(String(secureUrl));
      return true;
    }
  }

  Serial.println("Cloudinary upload failed. Response:");
  Serial.println(responseBody);
  return false;
}

void setup() {
  Serial.begin(115200);
  pinMode(FLASH_LED_PIN, OUTPUT);
  digitalWrite(FLASH_LED_PIN, LOW);

  if (!initCamera()) {
    Serial.println("Restarting in 5s...");
    delay(5000);
    ESP.restart();
  }

  connectWiFi();
  if (WiFi.status() == WL_CONNECTED) {
    captureAndUploadToCloudinary();
    lastAutoCaptureMs = millis();
  }
}

void loop() {
  if (WiFi.status() != WL_CONNECTED) {
    connectWiFi();
    delay(1000);
    return;
  }

  unsigned long now = millis();

  // 1. Check instant Capture trigger from Flutter app every 5 seconds
  if (now - lastTriggerPollMs >= TRIGGER_POLL_INTERVAL_MS) {
    lastTriggerPollMs = now;
    if (checkCaptureTrigger()) {
      Serial.println("Capture requested from Flutter app!");
      captureAndUploadToCloudinary();
      resetCaptureTrigger();
      lastAutoCaptureMs = now;
    }
  }

  // 2. Periodic auto snapshot every 10 minutes
  if (now - lastAutoCaptureMs >= AUTO_CAPTURE_INTERVAL_MS) {
    lastAutoCaptureMs = now;
    captureAndUploadToCloudinary();
  }
}
