import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:http/http.dart' as http;
import '../model/career_recommendation_model.dart';

class CareerRecommendationRepo {
  Future<List<CareerRecommendation>> getCareerRecommendations({
    required List<String> skills,
    required List<String> projects,
    String targetRole = '',
  }) async {
    final uid = FirebaseAuth.instance.currentUser?.uid;

    // 1. Try reading saved recommendations from Firebase Firestore
    if (uid != null) {
      try {
        final doc =
            await FirebaseFirestore.instance.collection('users').doc(uid).get();
        final userData = doc.data();
        final raw = userData?['careerRecommendations'];
        if (raw is List && raw.isNotEmpty) {
          return raw
              .whereType<Map<String, dynamic>>()
              .map(_fromMap)
              .toList();
        }
      } catch (_) {}
    }

    // 2. Call Python ML backend (/api/career-recommendations)
    final payload = jsonEncode({
      'user_id': uid ?? 'guest',
      'projects': projects,
      'skills': skills,
      'target_role': targetRole,
    });

    for (final url in const [
      'http://10.0.2.2:8000/api/career-recommendations',
      'http://127.0.0.1:8000/api/career-recommendations',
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
          final data = decoded['recommendations'];
          if (data is List) {
            return data
                .whereType<Map<String, dynamic>>()
                .map(_fromMap)
                .toList();
          }
        }
      } catch (_) {}
    }

    return const [];
  }

  CareerRecommendation _fromMap(Map<String, dynamic> map) {
    final roleTitle =
        (map['roleTitle'] ?? map['role'] ?? 'Software Engineer').toString();
    final matching = (map['matchingSkills'] ?? map['matchedSkills'] ?? []) as List;
    final missing = (map['missingSkills'] ?? []) as List;
    final roadmap = (map['roadmapSteps'] ?? []) as List;

    return CareerRecommendation(
      id: (map['id'] ?? roleTitle.toLowerCase().replaceAll(' ', '_')).toString(),
      roleTitle: roleTitle,
      category: (map['category'] ?? 'General Tech').toString(),
      matchScore: (map['matchScore'] as num?)?.toInt() ?? 50,
      salaryRange: (map['salaryRange'] ?? '\$80,000 - \$120,000').toString(),
      demandGrowth: (map['demandGrowth'] ?? '+15% Growth').toString(),
      description: (map['description'] ?? '').toString(),
      matchingSkills: matching.map((e) => e.toString()).toList(),
      missingSkills: missing.map((e) => e.toString()).toList(),
      roadmapSteps: roadmap.map((e) => e.toString()).toList(),
    );
  }
}
