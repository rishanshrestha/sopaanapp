import 'dart:convert';

class CareerRecommendation {
  final String id;
  final String roleTitle;
  final String category;
  final int matchScore;
  final String salaryRange;
  final String demandGrowth;
  final String description;
  final List<String> matchingSkills;
  final List<String> missingSkills;
  final List<String> roadmapSteps;

  const CareerRecommendation({
    required this.id,
    required this.roleTitle,
    required this.category,
    required this.matchScore,
    required this.salaryRange,
    required this.demandGrowth,
    required this.description,
    required this.matchingSkills,
    required this.missingSkills,
    required this.roadmapSteps,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'roleTitle': roleTitle,
      'category': category,
      'matchScore': matchScore,
      'salaryRange': salaryRange,
      'demandGrowth': demandGrowth,
      'description': description,
      'matchingSkills': matchingSkills,
      'missingSkills': missingSkills,
      'roadmapSteps': roadmapSteps,
    };
  }

  factory CareerRecommendation.fromMap(Map<String, dynamic> map) {
    return CareerRecommendation(
      id: map['id']?.toString() ?? '',
      roleTitle: map['roleTitle']?.toString() ?? '',
      category: map['category']?.toString() ?? 'General Tech',
      matchScore: (map['matchScore'] as num?)?.toInt() ?? 50,
      salaryRange: map['salaryRange']?.toString() ?? '\$80,000 - \$120,000',
      demandGrowth: map['demandGrowth']?.toString() ?? '+15% Growth',
      description: map['description']?.toString() ?? '',
      matchingSkills: (map['matchingSkills'] as List?)
              ?.map((e) => e.toString())
              .toList() ??
          [],
      missingSkills: (map['missingSkills'] as List?)
              ?.map((e) => e.toString())
              .toList() ??
          [],
      roadmapSteps: (map['roadmapSteps'] as List?)
              ?.map((e) => e.toString())
              .toList() ??
          [],
    );
  }

  String toJson() => json.encode(toMap());

  factory CareerRecommendation.fromJson(String source) =>
      CareerRecommendation.fromMap(json.decode(source));
}
