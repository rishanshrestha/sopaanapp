class SkillsAnalysisModel {
  final String topRole;
  final int readinessScore;
  final List<String> skillGaps;
  final List<String> recommendations;
  final String source;

  const SkillsAnalysisModel({
    required this.topRole,
    required this.readinessScore,
    required this.skillGaps,
    required this.recommendations,
    required this.source,
  });

  factory SkillsAnalysisModel.fromJson(
    Map<String, dynamic> json, {
    required String source,
  }) {
    return SkillsAnalysisModel(
      topRole: json['topRole']?.toString() ?? 'Software Engineer',
      readinessScore: (json['readinessScore'] as num?)?.toInt() ?? 0,
      skillGaps: List<String>.from(json['skillGaps'] ?? const []),
      recommendations: List<String>.from(json['recommendations'] ?? const []),
      source: source,
    );
  }
}
