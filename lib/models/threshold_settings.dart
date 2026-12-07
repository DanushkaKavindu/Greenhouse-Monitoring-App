class ThresholdSettings {
  final double tempMax;
  final double humMax;
  final double moistMin;
  final double lightMin;
  final int nMin;
  final int pMin;
  final int kMin;

  const ThresholdSettings({
    required this.tempMax,
    required this.humMax,
    required this.moistMin,
    required this.lightMin,
    required this.nMin,
    required this.pMin,
    required this.kMin,
  });

  factory ThresholdSettings.defaults() => const ThresholdSettings(
        tempMax: 28,
        humMax: 75,
        moistMin: 55,
        lightMin: 10000,
        nMin: 120,
        pMin: 45,
        kMin: 160,
      );

  factory ThresholdSettings.fromJson(Map<String, dynamic> json) {
    return ThresholdSettings(
      tempMax: (json['tempMax'] as num?)?.toDouble() ?? 28,
      humMax: (json['humMax'] as num?)?.toDouble() ?? 75,
      moistMin: (json['moistMin'] as num?)?.toDouble() ?? 55,
      lightMin: (json['lightMin'] as num?)?.toDouble() ?? 10000,
      nMin: (json['nMin'] as num?)?.toInt() ?? 120,
      pMin: (json['pMin'] as num?)?.toInt() ?? 45,
      kMin: (json['kMin'] as num?)?.toInt() ?? 160,
    );
  }

  Map<String, dynamic> toJson() => {
        'tempMax': tempMax,
        'humMax': humMax,
        'moistMin': moistMin,
        'lightMin': lightMin,
        'nMin': nMin,
        'pMin': pMin,
        'kMin': kMin,
      };

  ThresholdSettings copyWith({
    double? tempMax,
    double? humMax,
    double? moistMin,
    double? lightMin,
    int? nMin,
    int? pMin,
    int? kMin,
  }) {
    return ThresholdSettings(
      tempMax: tempMax ?? this.tempMax,
      humMax: humMax ?? this.humMax,
      moistMin: moistMin ?? this.moistMin,
      lightMin: lightMin ?? this.lightMin,
      nMin: nMin ?? this.nMin,
      pMin: pMin ?? this.pMin,
      kMin: kMin ?? this.kMin,
    );
  }
}
