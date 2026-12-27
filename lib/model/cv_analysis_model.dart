class CvAnalysisModel {
  final int readinessScore;
  final List<String> matchedSkills;
  final List<String> missingSkills;
  final List<String> recommendations;
  final int projectCount;

  const CvAnalysisModel({
    required this.readinessScore,
    required this.matchedSkills,
    required this.missingSkills,
    required this.recommendations,
    this.projectCount = 0,
  });

  factory CvAnalysisModel.fromMap(Map<String, dynamic> map) {
    List<String> toStringList(dynamic value) {
      if (value is List) {
        return value.map((e) => e.toString()).where((e) => e.isNotEmpty).toList();
      }
      return const [];
    }

    return CvAnalysisModel(
      readinessScore: (map['readiness_score'] ?? map['match_score'] ?? 0) is int
          ? (map['readiness_score'] ?? map['match_score'] ?? 0) as int
          : int.tryParse(
                  (map['readiness_score'] ?? map['match_score'] ?? '0').toString()) ??
              0,
      matchedSkills: toStringList(map['matched_skills']),
      missingSkills: toStringList(map['missing_skills']),
      recommendations: toStringList(map['recommendations']),
      projectCount: (map['project_count'] is int) ? map['project_count'] as int : 0,
    );
  }
}
