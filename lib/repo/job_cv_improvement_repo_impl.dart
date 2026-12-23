import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../model/build_my_cv_model.dart';
import '../model/job_cv_improvement_model.dart';
import '../view/model/job_model.dart';
import 'job_cv_improvement_repo.dart';

class JobCvImprovementRepoImpl implements JobCvImprovementRepo {
  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;

  static const List<String> _mlBaseUrls = [
    'http://10.0.2.2:8000',
    'http://127.0.0.1:8000',
  ];

  JobCvImprovementRepoImpl({
    FirebaseFirestore? firestore,
    FirebaseAuth? auth,
  })  : _firestore = firestore ?? FirebaseFirestore.instance,
        _auth = auth ?? FirebaseAuth.instance;

  String? get _uid => _auth.currentUser?.uid;

  @override
  Future<CvBuilderModel> loadCurrentCv() async {
    final user = _auth.currentUser;
    final uid = user?.uid;
    if (uid == null) return const CvBuilderModel();

    final userData = <String, dynamic>{};

    // 1. Read users/{uid} (same source as My CV / CVFromProfileScreen)
    try {
      final userDoc = await _firestore.collection('users').doc(uid).get();
      if (userDoc.data() != null) {
        userData.addAll(userDoc.data()!);
      }
    } catch (e) {
      debugPrint('JobCvImprovementRepoImpl users read error: $e');
    }

    // 2. Apply FirebaseAuth fallbacks for name & email
    final authName = user?.displayName?.trim() ?? '';
    final authEmail = user?.email?.trim() ?? '';
    if ((userData['displayName'] ?? '').toString().trim().isEmpty &&
        (userData['fullName'] ?? '').toString().trim().isEmpty &&
        (userData['name'] ?? '').toString().trim().isEmpty) {
      if (authName.isNotEmpty) {
        userData['fullName'] = authName;
      } else if (authEmail.contains('@')) {
        final p = authEmail.split('@').first;
        userData['fullName'] =
        p.isEmpty ? '' : p[0].toUpperCase() + p.substring(1);
      }
    }
    if ((userData['email'] ?? '').toString().trim().isEmpty &&
        authEmail.isNotEmpty) {
      userData['email'] = authEmail;
    }

    // 3. Optionally fill missing fields from user_cvs/{uid} without failing
    try {
      final cvDoc = await _firestore.collection('user_cvs').doc(uid).get();
      if (cvDoc.exists && cvDoc.data() != null) {
        for (final entry in cvDoc.data()!.entries) {
          if (entry.key == 'skillList') continue;
          final existing = userData[entry.key];
          final isEmptyExisting = existing == null ||
              (existing is String && existing.trim().isEmpty) ||
              (existing is List && existing.isEmpty);
          if (isEmptyExisting) {
            userData[entry.key] = entry.value;
          }
        }
      }
    } catch (e) {
      debugPrint('JobCvImprovementRepoImpl user_cvs read skipped: $e');
    }

    return CvBuilderModel.fromMap(userData);
  }

  @override
  Future<JobCvAnalysis> analyzeForJob({
    required CvBuilderModel cv,
    required JobModel job,
  }) async {
    final normalizedCvSkills =
    cv.skills.map((s) => s.toLowerCase().trim()).toSet();

    // 1. Find required skills from the job that are missing in the current CV
    final missingSkills = <String>[];
    for (final req in job.requirements) {
      final clean = req.trim();
      if (clean.isEmpty) continue;
      final hasSkill = normalizedCvSkills.any(
            (s) => s == clean.toLowerCase() || s.contains(clean.toLowerCase()),
      );
      if (!hasSkill) {
        missingSkills.add(clean);
      }
    }

    // 2. Optionally enrich with ML backend (/api/analyze-career)
    final mlGaps = await _fetchMlGaps(cv, job);
    for (final gap in mlGaps) {
      if (!missingSkills.any((m) => m.toLowerCase() == gap.toLowerCase()) &&
          !normalizedCvSkills.any((s) => s.toLowerCase() == gap.toLowerCase())) {
        missingSkills.add(gap);
      }
    }

    final suggestions = <CvImprovementSuggestion>[];

    // Target Role alignment
    if (cv.targetRole.trim().toLowerCase() != job.title.trim().toLowerCase()) {
      suggestions.add(
        CvImprovementSuggestion(
          id: 'role_${job.id}',
          section: CvImprovementSection.targetRole,
          title: 'Align Target Role',
          reason: 'Matches "${job.title}" at ${job.company}.',
          valueToAdd: job.title,
        ),
      );
    }

    // Missing Skills
    for (final skill in missingSkills.take(5)) {
      suggestions.add(
        CvImprovementSuggestion(
          id: 'skill_${skill.toLowerCase()}',
          section: CvImprovementSection.skills,
          title: 'Add "$skill"',
          reason: 'Listed in ${job.title} requirements.',
          valueToAdd: skill,
        ),
      );
    }

    // Job-tailored Project bullet
    final topKeywords = (job.requirements.isNotEmpty
        ? job.requirements.take(3)
        : ['problem solving', 'clean architecture'])
        .join(', ');
    final projectIdea =
        '${job.title} Portfolio Project — Built with $topKeywords to solve real-world workflows for ${job.company}.';
    if (!cv.projectItems.any((p) => p.toLowerCase().contains(job.title.toLowerCase()))) {
      suggestions.add(
        CvImprovementSuggestion(
          id: 'project_${job.id}',
          section: CvImprovementSection.projects,
          title: 'Add Tailored Project',
          reason: 'Demonstrates hands-on experience with $topKeywords.',
          valueToAdd: projectIdea,
        ),
      );
    }

    // Job-tailored Experience highlight
    if (job.description.trim().isNotEmpty) {
      final expSuggestion =
          'Relevant Experience — Applied $topKeywords aligned with ${job.title} responsibilities.';
      if (!cv.experienceItems.any((e) => e.toLowerCase().contains(job.title.toLowerCase()))) {
        suggestions.add(
          CvImprovementSuggestion(
            id: 'exp_${job.id}',
            section: CvImprovementSection.experience,
            title: 'Highlight Relevant Experience',
            reason: 'Connects your background to the job description.',
            valueToAdd: expSuggestion,
          ),
        );
      }
    }

    final totalReqs = job.requirements.isEmpty ? 1 : job.requirements.length;
    final matchedCount = (totalReqs -
        job.requirements
            .where((r) => !normalizedCvSkills.contains(r.toLowerCase().trim()))
            .length)
        .clamp(0, totalReqs);
    final score = job.requirements.isEmpty
        ? (cv.skills.isEmpty ? 45 : 75)
        : ((matchedCount / totalReqs) * 100).round().clamp(15, 100);

    return JobCvAnalysis(
      matchScore: score,
      missingSkills: missingSkills,
      suggestions: suggestions,
    );
  }

  Future<List<String>> _fetchMlGaps(CvBuilderModel cv, JobModel job) async {
    final payload = jsonEncode({
      'user_id': 'guest',
      'target_role': job.title,
      'projects': cv.projectItems,
      'skills': cv.skills,
    });

    for (final base in _mlBaseUrls) {
      try {
        final res = await http
            .post(
          Uri.parse('$base/api/analyze-career'),
          headers: {'Content-Type': 'application/json'},
          body: payload,
        )
            .timeout(const Duration(seconds: 3));

        if (res.statusCode == 200) {
          final decoded = jsonDecode(res.body) as Map<String, dynamic>;
          final analysis = decoded['analysis'];
          if (analysis is Map<String, dynamic>) {
            return (analysis['skill_gaps'] as List? ?? [])
                .map((e) => e.toString().trim())
                .where((s) => s.isNotEmpty)
                .toList();
          }
        }
      } catch (_) {}
    }
    return const [];
  }

  @override
  Future<void> updateMainCv(CvBuilderModel cv) async {
    final uid = _uid;
    if (uid == null) {
      throw StateError('Please log in to update your main CV.');
    }

    final now = DateTime.now().toIso8601String();
    final cvData = cv.toFirestoreMap(uid: uid);
    cvData['createdAt'] = now;

    // 1. Update `user_cvs/{uid}`
    await _firestore
        .collection('user_cvs')
        .doc(uid)
        .set(cvData, SetOptions(merge: true));

    // 2. Update main profile `users/{uid}` so My CV & Profile stay in sync
    await _firestore.collection('users').doc(uid).set({
      'targetRole': cv.targetRole,
      'skills': cv.skills,
      'educationItems': cv.educationItems,
      'projects': cv.projectItems,
      'experience': cv.experienceItems,
      'certifications': cv.certificationItems,
      'lastCv': cvData,
      'cvUpdatedAt': now,
    }, SetOptions(merge: true));
  }
}