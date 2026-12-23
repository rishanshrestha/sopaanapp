enum CvImprovementSection {
  targetRole,
  skills,
  projects,
  experience,
  certifications,
}

class CvImprovementSuggestion {
  final String id;
  final CvImprovementSection section;
  final String title;
  final String reason;
  final String valueToAdd;
  final bool isApplied;

  const CvImprovementSuggestion({
    required this.id,
    required this.section,
    required this.title,
    required this.reason,
    required this.valueToAdd,
    this.isApplied = false,
  });

  String get sectionLabel {
    switch (section) {
      case CvImprovementSection.targetRole:
        return 'Target Role';
      case CvImprovementSection.skills:
        return 'Skills';
      case CvImprovementSection.projects:
        return 'Projects';
      case CvImprovementSection.experience:
        return 'Experience';
      case CvImprovementSection.certifications:
        return 'Certifications';
    }
  }

  CvImprovementSuggestion copyWith({bool? isApplied}) {
    return CvImprovementSuggestion(
      id: id,
      section: section,
      title: title,
      reason: reason,
      valueToAdd: valueToAdd,
      isApplied: isApplied ?? this.isApplied,
    );
  }
}

class JobCvAnalysis {
  final int matchScore;
  final List<String> missingSkills;
  final List<CvImprovementSuggestion> suggestions;

  const JobCvAnalysis({
    required this.matchScore,
    required this.missingSkills,
    required this.suggestions,
  });
}