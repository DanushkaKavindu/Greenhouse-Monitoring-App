class DiagnosisResult {
  final String diseaseName;
  final String severityLabel;
  final int confidencePercent;
  final bool isHealthy;
  final String summary;
  final List<String> solutions;
  final String treatmentEventTitle;

  const DiagnosisResult({
    required this.diseaseName,
    required this.severityLabel,
    required this.confidencePercent,
    required this.isHealthy,
    required this.summary,
    required this.solutions,
    required this.treatmentEventTitle,
  });

  String get severityBadge => '$severityLabel • $confidencePercent%';

  factory DiagnosisResult.fromJson(Map<String, dynamic> json) {
    final rawSolutions = json['solutions'];
    final solutions = rawSolutions is List
        ? rawSolutions.map((e) => e.toString()).toList()
        : <String>[];
    final severity = (json['severity'] ?? 'Moderate').toString();
    return DiagnosisResult(
      diseaseName: (json['disease'] ?? 'Plant Analysis Result').toString(),
      severityLabel: severity,
      confidencePercent: (json['confidence'] as num?)?.toInt() ?? 90,
      isHealthy: severity.toLowerCase().contains('healthy') ||
          (json['isHealthy'] == true),
      summary: (json['summary'] ?? '').toString(),
      solutions: solutions,
      treatmentEventTitle: (json['treatmentEvent'] ??
              'Follow-up Treatment — Greenhouse A')
          .toString(),
    );
  }

  static const DiagnosisResult blightPreset = DiagnosisResult(
    diseaseName: 'Early Blight (Alternaria solani)',
    severityLabel: 'Moderate',
    confidencePercent: 94,
    isHealthy: false,
    summary:
        'Concentric brown target-like lesions with mild yellow halos detected on lower foliage. Elevated greenhouse humidity increases spore spread.',
    solutions: [
      'Prune affected lower leaves and sterilize shears.',
      'Apply copper-based or neem fungicide spray at dusk.',
      'Keep cooling fan running to hold humidity below 65%.',
    ],
    treatmentEventTitle: 'Apply Neem Fungicide — Zone A',
  );

  static const DiagnosisResult healthyPreset = DiagnosisResult(
    diseaseName: 'Healthy Foliage — No Disease',
    severityLabel: 'Healthy',
    confidencePercent: 98,
    isHealthy: true,
    summary:
        'Vibrant chlorophyll density and crisp leaf margins across tomato and herb canopies. No fungal lesions, wilting, or pest damage detected.',
    solutions: [
      'Maintain current 55–75% humidity and steady airflow.',
      'Continue automated drip watering when moisture drops below 55%.',
      'Schedule routine NPK check in 3 days to sustain fruiting.',
    ],
    treatmentEventTitle: 'Routine Healthy Canopy Check — Zone B',
  );

  static const DiagnosisResult customFallbackPreset = DiagnosisResult(
    diseaseName: 'Mild Nitrogen Chlorosis',
    severityLabel: 'Mild',
    confidencePercent: 89,
    isHealthy: false,
    summary:
        'Subtle pale-green yellowing observed along older leaf margins in your uploaded image, consistent with early nitrogen depletion.',
    solutions: [
      'Supplement soil with nitrogen-rich organic liquid feed.',
      'Verify soil moisture stays above 55% for nutrient uptake.',
      'Re-scan foliage with ESP32-CAM in 72 hours.',
    ],
    treatmentEventTitle: 'Nitrogen Feed Top-Up — Uploaded Sample',
  );
}
