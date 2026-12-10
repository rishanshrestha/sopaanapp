List<String> parseStringList(dynamic raw) {
  if (raw is List) {
    return raw
        .map((e) => e.toString().trim())
        .where((s) => s.isNotEmpty)
        .toList();
  }
  if (raw is String && raw.trim().isNotEmpty) {
    return raw
        .split(',')
        .map((s) => s.trim())
        .where((s) => s.isNotEmpty)
        .toList();
  }
  return [];
}

class SkillRequirement {
  final String name;
  final String priority; // 'High', 'Medium' or 'Low'

  const SkillRequirement(this.name, this.priority);

  factory SkillRequirement.fromMap(Map<String, dynamic> map) {
    return SkillRequirement(
      (map['name'] ?? '').toString().trim(),
      normalizePriority(map['priority']),
    );
  }

  Map<String, dynamic> toMap() => {'name': name, 'priority': priority};

  static String normalizePriority(dynamic p) {
    final s = (p ?? '').toString().toLowerCase();
    if (s.startsWith('h')) return 'High';
    if (s.startsWith('l')) return 'Low';
    return 'Medium';
  }
}

class SkillProfile {
  final List<String> skills;
  final String targetRole;

  const SkillProfile({required this.skills, required this.targetRole});

  factory SkillProfile.fromMap(Map<String, dynamic> map) {
    var role = '';
    for (final key in ['targetRole', 'careerRole', 'role']) {
      final v = (map[key] ?? '').toString().trim();
      if (v.isNotEmpty) {
        role = v;
        break;
      }
    }
    return SkillProfile(skills: parseStringList(map['skills']), targetRole: role);
  }
}

class MlSkillAnalysis {
  final List<String> missingSkills;
  final double? readiness; // 0.0 to 1.0, null if the backend did not send it
  final List<String> insights;
  final String nextAction;

  const MlSkillAnalysis({
    required this.missingSkills,
    required this.readiness,
    required this.insights,
    required this.nextAction,
  });

  factory MlSkillAnalysis.fromJson(Map<String, dynamic> json) {
    double? readiness;
    final cr = json['career_readiness'] ?? json['readiness_score'];
    if (cr is num) {
      // accept both 0.74 and 74
      readiness = (cr > 1 ? cr / 100 : cr).toDouble().clamp(0.0, 1.0).toDouble();
    }
    return MlSkillAnalysis(
      missingSkills: parseStringList(json['missing_skills'] ?? json['skill_gaps']),
      readiness: readiness,
      insights: parseStringList(json['insights']),
      nextAction: (json['next_action'] ?? '').toString(),
    );
  }
}

class SkillGapResult {
  final String targetRole;
  final double readiness; // 0.0 to 1.0
  final List<String> haveSkills;
  final List<SkillRequirement> gapSkills;
  final String insight;
  final String nextAction;
  final bool fromMl;

  const SkillGapResult({
    required this.targetRole,
    required this.readiness,
    required this.haveSkills,
    required this.gapSkills,
    required this.insight,
    required this.nextAction,
    required this.fromMl,
  });

  Map<String, dynamic> toMap() => {
    'targetRole': targetRole,
    'readinessPercent': (readiness * 100).round(),
    'haveSkills': haveSkills,
    'missingSkills': gapSkills.map((g) => g.name).toList(),
    'gapDetails': gapSkills.map((g) => g.toMap()).toList(),
    'insight': insight,
    'nextAction': nextAction,
    'source': fromMl ? 'ml' : 'local',
    'updatedAt': DateTime.now().toIso8601String(),
  };
}