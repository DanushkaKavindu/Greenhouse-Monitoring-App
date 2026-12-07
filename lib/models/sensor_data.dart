class SensorData {
  final double temperature;
  final double humidity;
  final double moisture;
  final double lightLux;
  final double nitrogen;
  final double phosphorus;
  final double potassium;
  final DateTime updatedAt;

  const SensorData({
    required this.temperature,
    required this.humidity,
    required this.moisture,
    required this.lightLux,
    required this.nitrogen,
    required this.phosphorus,
    required this.potassium,
    required this.updatedAt,
  });

  factory SensorData.initial() => SensorData(
        temperature: 25.4,
        humidity: 61,
        moisture: 72,
        lightLux: 14200,
        nitrogen: 142,
        phosphorus: 58,
        potassium: 195,
        updatedAt: DateTime.now(),
      );

  factory SensorData.fromJson(Map<String, dynamic> json) {
    double toDouble(dynamic v, double fallback) {
      if (v is num) return v.toDouble();
      if (v is String) return double.tryParse(v) ?? fallback;
      return fallback;
    }

    return SensorData(
      temperature: toDouble(json['temperature'] ?? json['temp'], 25.4),
      humidity: toDouble(json['humidity'] ?? json['hum'], 61),
      moisture: toDouble(json['moisture'] ?? json['soilMoisture'], 72),
      lightLux: toDouble(json['light'] ?? json['lightLux'] ?? json['lux'], 14200),
      nitrogen: toDouble(json['nitrogen'] ?? json['n'], 142),
      phosphorus: toDouble(json['phosphorus'] ?? json['p'], 58),
      potassium: toDouble(json['potassium'] ?? json['k'], 195),
      updatedAt: DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() => {
        'temperature': temperature,
        'humidity': humidity,
        'moisture': moisture,
        'lightLux': lightLux,
        'nitrogen': nitrogen,
        'phosphorus': phosphorus,
        'potassium': potassium,
        'updatedAt': updatedAt.toIso8601String(),
      };

  SensorData copyWith({
    double? temperature,
    double? humidity,
    double? moisture,
    double? lightLux,
    double? nitrogen,
    double? phosphorus,
    double? potassium,
    DateTime? updatedAt,
  }) {
    return SensorData(
      temperature: temperature ?? this.temperature,
      humidity: humidity ?? this.humidity,
      moisture: moisture ?? this.moisture,
      lightLux: lightLux ?? this.lightLux,
      nitrogen: nitrogen ?? this.nitrogen,
      phosphorus: phosphorus ?? this.phosphorus,
      potassium: potassium ?? this.potassium,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}

class GreenhouseAlert {
  final String title;
  final String description;

  const GreenhouseAlert({
    required this.title,
    required this.description,
  });
}
