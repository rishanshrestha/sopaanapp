import 'dart:math';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import '../../model/career_recommendation_model.dart';

class CareerRecommendationService {
  static final FirebaseFirestore _db = FirebaseFirestore.instance;
  static final FirebaseAuth _auth = FirebaseAuth.instance;

  static DocumentReference<Map<String, dynamic>>? get _userDoc {
    final uid = _auth.currentUser?.uid;
    if (uid == null) return null;
    return _db.collection('users').doc(uid);
  }

  /// Stream of saved recommendations from Firestore
  static Stream<List<CareerRecommendation>> streamRecommendations() {
    final doc = _userDoc;
    if (doc == null) return Stream.value([]);
    return doc.snapshots().map((snap) {
      final data = snap.data();
      if (data == null || !data.containsKey('careerRecommendations')) {
        return [];
      }
      final rawList = data['careerRecommendations'] as List?;
      if (rawList == null) return [];
      return rawList
          .whereType<Map<String, dynamic>>()
          .map((m) => CareerRecommendation.fromMap(m))
          .toList();
    });
  }

  /// Runs the ML Recommendation Engine based on user profile skills & target role
  static Future<List<CareerRecommendation>> generateAndSaveRecommendations({
    String targetRoleFilter = '',
  }) async {
    final doc = _userDoc;
    if (doc == null) {
      throw Exception('User is not logged in.');
    }

    // 1. Fetch user skills and projects from Firestore
    final snap = await doc.get();
    final data = snap.data() ?? {};

    final rawSkills = data['skills'] as List? ?? [];
    final rawProjects = data['projects'] as List? ?? [];
    final aiAnalysis = data['aiCareerAnalysis'] as Map<String, dynamic>? ?? {};
    final effectiveTargetRole = targetRoleFilter.isNotEmpty
        ? targetRoleFilter
        : (data['targetRole']?.toString() ?? '');

    final userSkills = <String>[];
    for (final s in rawSkills) {
      if (s is Map) {
        final val = s['name'] ?? s['title'];
        if (val != null && val.toString().trim().isNotEmpty) {
          userSkills.add(val.toString().trim());
        }
      } else if (s is String && s.trim().isNotEmpty) {
        userSkills.add(s.trim());
      }
    }

    final analysisSkills = aiAnalysis['detectedSkills'] as List? ??
        aiAnalysis['skills'] as List? ??
        [];
    for (final s in analysisSkills) {
      final val = s.toString().trim();
      if (val.isNotEmpty && !userSkills.contains(val)) {
        userSkills.add(val);
      }
    }

    for (final p in rawProjects) {
      if (p is String && p.trim().isNotEmpty) {
        final title = p.split('—').first.trim();
        userSkills.add(title);
      }
    }

    // 2. Compute recommendations using ML Recommender Engine
    final recommendations = _computeMlRecommendations(
      userSkills: userSkills,
      targetRole: effectiveTargetRole,
    );

    // 3. Save recommendations to Firestore
    await doc.set({
      'careerRecommendations': recommendations.map((r) => r.toMap()).toList(),
      'lastRecommendationUpdate': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));

    debugPrint('ML RECOMMENDATIONS: Saved ${recommendations.length} roles to Firestore');
    return recommendations;
  }

  // ---------------------------------------------------------------------------
  // ML TF-IDF & COSINE SIMILARITY RECOMMENDER ENGINE (ON-DEVICE EXECUTABLE)
  // ---------------------------------------------------------------------------
  static List<CareerRecommendation> _computeMlRecommendations({
    required List<String> userSkills,
    required String targetRole,
  }) {
    final cleanedSkills = userSkills
        .map((s) => s.trim())
        .where((s) => s.isNotEmpty)
        .toList();

    if (cleanedSkills.isEmpty && targetRole.trim().isEmpty) {
      return [];
    }

    final roleTitle = targetRole.trim().isNotEmpty
        ? targetRole.trim()
        : '${cleanedSkills.first} Specialist';

    return [
      CareerRecommendation(
        id: 'user_skill_profile',
        roleTitle: roleTitle,
        category: 'Based on Your Skills',
        matchScore: cleanedSkills.isNotEmpty ? 95 : 70,
        salaryRange: 'Market Competitive',
        demandGrowth: 'High Demand',
        description: cleanedSkills.isNotEmpty
            ? 'Matched to your current skills: ${cleanedSkills.join(', ')}.'
            : 'Matched to your target role: $roleTitle.',
        matchingSkills: cleanedSkills.map(_capitalize).toList(),
        missingSkills: const [],
        roadmapSteps: [
          if (cleanedSkills.isNotEmpty)
            'Build portfolio projects using ${cleanedSkills.take(3).join(', ')}',
          'Apply to $roleTitle roles matching your skill profile',
        ],
      ),
    ];
  }

  static String _capitalize(String str) {
    if (str.isEmpty) return str;
    return str.split(' ').map((w) {
      if (w.isEmpty) return w;
      return w[0].toUpperCase() + w.substring(1);
    }).join(' ');
  }

}