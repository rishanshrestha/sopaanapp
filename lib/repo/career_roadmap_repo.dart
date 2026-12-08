import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:http/http.dart' as http;
import '../model/career_roadmap_model.dart';

class CareerRoadmapRepo {
  Future<CareerRoadmapModel> getCareerRoadmap({
    required List<String> skills,
    required List<String> projects,
    required String targetRole,
  }) async {
    final uid = FirebaseAuth.instance.currentUser?.uid;

    // 1. Try reading saved roadmap from Firebase Firestore
    if (uid != null) {
      try {
        final doc =
            await FirebaseFirestore.instance.collection('users').doc(uid).get();
        final userData = doc.data();
        if (userData != null && userData['careerRoadmap'] is Map<String, dynamic>) {
          return _fromMap(userData['careerRoadmap'] as Map<String, dynamic>);
        }
      } catch (_) {}
    }

    // 2. Call Python ML backend (/api/career-roadmap), which also saves to Firebase
    final payload = jsonEncode({
      'user_id': uid ?? 'guest',
      'projects': projects,
      'skills': skills,
      'target_role': targetRole,
    });

    for (final url in const [
      'http://10.0.2.2:8000/api/career-roadmap',
      'http://127.0.0.1:8000/api/career-roadmap',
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
          final data = decoded['roadmap'];
          if (data is Map<String, dynamic>) {
            return _fromMap(data);
          }
        }
      } catch (_) {}
    }

    // 3. On-device fallback
    final role = targetRole.isNotEmpty ? targetRole : 'Software Engineer';
    final score = (40 + skills.length * 6 + projects.length * 10).clamp(25, 95);
    final level = score >= 80
        ? 'Job Ready'
        : score >= 60
            ? 'Intermediate'
            : 'Foundation';

    final steps = <RoadmapStep>[
      RoadmapStep(
        title: 'Core Skills Alignment',
        description:
            'Strengthen core fundamentals for $role (${skills.take(3).join(', ').isEmpty ? 'add key skills' : skills.take(3).join(', ')}).',
        timeframe: 'Weeks 1–2',
        isCompleted: skills.length >= 3,
      ),
      RoadmapStep(
        title: 'Portfolio Project Depth',
        description:
            'Build and document at least 2 end-to-end projects with measurable impact.',
        timeframe: 'Weeks 3–4',
        isCompleted: projects.length >= 2,
      ),
      const RoadmapStep(
        title: 'Testing & Cloud Deployment',
        description:
            'Add automated tests, CI/CD, and deploy a project to cloud infrastructure.',
        timeframe: 'Weeks 5–6',
      ),
      RoadmapStep(
        title: 'Interview & CV Readiness',
        description:
            'Tailor your CV to $role and practice system design & behavioural interviews.',
        timeframe: 'Weeks 7–8',
      ),
    ];

    return CareerRoadmapModel(
      targetRole: role,
      readinessScore: score,
      readinessLevel: level,
      steps: steps,
    );
  }

  Future<void> saveRoadmapToFirebase(CareerRoadmapModel roadmap) async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;
    try {
      await FirebaseFirestore.instance.collection('users').doc(uid).set({
        'careerRoadmap': {
          'targetRole': roadmap.targetRole,
          'readinessScore': roadmap.readinessScore,
          'readinessLevel': roadmap.readinessLevel,
          'steps': roadmap.steps
              .map((s) => {
                    'title': s.title,
                    'description': s.description,
                    'timeframe': s.timeframe,
                    'isCompleted': s.isCompleted,
                  })
              .toList(),
        },
      }, SetOptions(merge: true));
    } catch (_) {}
  }

  CareerRoadmapModel _fromMap(Map<String, dynamic> data) {
    final rawSteps = List<Map<String, dynamic>>.from(
      (data['steps'] as List? ?? []).map(
        (e) => Map<String, dynamic>.from(e as Map),
      ),
    );
    return CareerRoadmapModel(
      targetRole: data['targetRole']?.toString() ?? 'Software Engineer',
      readinessScore: (data['readinessScore'] as num?)?.toInt() ?? 0,
      readinessLevel: data['readinessLevel']?.toString() ?? 'Foundation',
      steps: rawSteps
          .map(
            (s) => RoadmapStep(
              title: s['title']?.toString() ?? '',
              description: s['description']?.toString() ?? '',
              timeframe: s['timeframe']?.toString() ?? '',
              isCompleted: s['isCompleted'] == true,
            ),
          )
          .toList(),
    );
  }
}
