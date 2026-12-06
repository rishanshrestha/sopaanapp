import 'dart:convert';
import 'package:http/http.dart' as http;
import '../model/skills_analysis_model.dart';

class SkillsAnalysisRepo {
  Future<SkillsAnalysisModel> analyseSkills({
    required List<String> projects,
    required List<String> skills,
    required String targetRole,
  }) async {
    final payload = jsonEncode({
      'projects': projects,
      'skills': skills,
      'target_role': targetRole,
    });

    for (final url in const [
      'http://10.0.2.2:8000/api/analyze-career',
      'http://127.0.0.1:8000/api/analyze-career',
    ]) {
      try {
        final res = await http
            .post(
              Uri.parse(url),
              headers: {'Content-Type': 'application/json'},
              body: payload,
            )
            .timeout(const Duration(seconds: 4));
        if (res.statusCode == 200) {
          final decoded = jsonDecode(res.body) as Map<String, dynamic>;
          if (decoded['analysis'] is Map<String, dynamic>) {
            return SkillsAnalysisModel.fromJson(
              decoded['analysis'] as Map<String, dynamic>,
              source: 'Sopaan AI Backend',
            );
          }
        }
      } catch (_) {}
    }

    final combined =
        '${projects.join(' ')} ${skills.join(' ')} $targetRole'.toLowerCase();
    final gaps = <String>[
      if (!combined.contains('docker')) 'Docker & Containerization',
      if (!combined.contains('ci/cd') && !combined.contains('test'))
        'Automated Testing & CI/CD',
      if (!combined.contains('cloud') && !combined.contains('aws'))
        'Cloud Deployment (AWS / GCP)',
    ];

    return SkillsAnalysisModel(
      topRole: targetRole.isNotEmpty ? targetRole : 'Software Engineer',
      readinessScore:
          (45 + skills.length * 5 + projects.length * 8).clamp(30, 95),
      skillGaps: gaps,
      recommendations: const [
        'Quantify impact in your project descriptions with measurable metrics.',
        'Add 1-2 more domain-aligned skills to boost your readiness score.',
      ],
      source: 'On-Device AI Analyzer',
    );
  }
}
