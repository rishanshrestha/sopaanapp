import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../model/build_my_cv_model.dart';
import 'build_my_cv_repo.dart';

class CvBuilderRepoImpl implements CvBuilderRepo {
  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;

  static const List<String> _mlBaseUrls = [
    'http://10.0.2.2:8000',
    'http://127.0.0.1:8000',
  ];

  CvBuilderRepoImpl({
    FirebaseFirestore? firestore,
    FirebaseAuth? auth,
  })  : _firestore = firestore ?? FirebaseFirestore.instance,
        _auth = auth ?? FirebaseAuth.instance;

  @override
  bool get isLoggedIn => _auth.currentUser != null;

  String? get _uid => _auth.currentUser?.uid;

  @override
  Future<CvBuilderModel?> loadLatestCv() async {
    final uid = _uid;
    if (uid == null) return null;

    try {
      final cvDoc = await _firestore.collection('user_cvs').doc(uid).get();
      if (cvDoc.exists && cvDoc.data() != null) {
        return CvBuilderModel.fromMap(cvDoc.data()!);
      }

      final userDoc = await _firestore.collection('users').doc(uid).get();
      final userData = userDoc.data();
      if (userData == null) return null;

      final lastCv = userData['lastCv'];
      if (lastCv is Map<String, dynamic>) {
        return CvBuilderModel.fromMap(lastCv);
      }

      return CvBuilderModel.fromMap(userData);
    } catch (e) {
      debugPrint('CvBuilderRepoImpl.loadLatestCv error: $e');
      return null;
    }
  }

  @override
  Future<void> saveCv(CvBuilderModel cv) async {
    final uid = _uid;
    if (uid == null) {
      throw StateError('Please log in before saving your CV.');
    }

    final now = DateTime.now().toIso8601String();
    final data = cv.toFirestoreMap(uid: uid);
    data['createdAt'] = now;

    // Save into `user_cvs/{uid}` and update `users/{uid}.lastCv` only,
    // leaving the user's profile sections untouched.
    await _firestore
        .collection('user_cvs')
        .doc(uid)
        .set(data, SetOptions(merge: true));

    await _firestore.collection('users').doc(uid).set({
      'lastCv': data,
      'cvUpdatedAt': now,
    }, SetOptions(merge: true));
  }

  @override
  Future<List<String>> getAiSuggestions({
    required String section,
    required CvBuilderModel cv,
  }) async {
    if (section == 'Projects' && cv.projectItems.isNotEmpty) {
      final mlTips = await _fetchProjectStarSuggestions(cv.projectItems);
      if (mlTips.isNotEmpty) return mlTips;
    }

    if (section == 'Skills') {
      final mlTips = await _fetchSkillGapSuggestions(cv);
      if (mlTips.isNotEmpty) return mlTips;
    }

    return _contextualSuggestions(section, cv);
  }

  Future<List<String>> _fetchProjectStarSuggestions(
      List<String> projects,
      ) async {
    final payload = jsonEncode({'projects': projects});

    for (final base in _mlBaseUrls) {
      try {
        final res = await http
            .post(
          Uri.parse('$base/api/convert-to-cv-evidence'),
          headers: {'Content-Type': 'application/json'},
          body: payload,
        )
            .timeout(const Duration(seconds: 4));

        if (res.statusCode == 200) {
          final decoded = jsonDecode(res.body) as Map<String, dynamic>;
          final evidences = decoded['evidences'] as List? ?? [];
          final tips = <String>[];
          for (final ev in evidences) {
            if (ev is Map<String, dynamic>) {
              final title = (ev['title'] ?? 'Project').toString();
              final bullets = (ev['evidence_bullets'] as List? ?? [])
                  .map((b) => b.toString().replaceAll('**', '').trim())
                  .where((b) => b.isNotEmpty)
                  .take(2);
              for (final b in bullets) {
                tips.add('$title: $b');
              }
            }
          }
          if (tips.isNotEmpty) return tips.take(5).toList();
        }
      } catch (_) {}
    }
    return const [];
  }

  Future<List<String>> _fetchSkillGapSuggestions(CvBuilderModel cv) async {
    // Use user_id: 'guest' so ml_backend does not overwrite profile fields
    // in Firestore with CV-only edits.
    final payload = jsonEncode({
      'user_id': 'guest',
      'target_role': cv.targetRole,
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
            .timeout(const Duration(seconds: 4));

        if (res.statusCode == 200) {
          final decoded = jsonDecode(res.body) as Map<String, dynamic>;
          final analysis = decoded['analysis'];
          if (analysis is Map<String, dynamic>) {
            final topRole = (analysis['top_career_match'] ?? '').toString();
            final gaps = (analysis['skill_gaps'] as List? ?? [])
                .map((e) => e.toString().trim())
                .where((s) => s.isNotEmpty)
                .toList();

            final tips = <String>[];
            if (topRole.isNotEmpty) {
              tips.add('Best matching role for your CV: $topRole.');
            }
            if (gaps.isNotEmpty) {
              tips.add(
                'Consider adding or learning high-impact skills: ${gaps.join(', ')}.',
              );
            }
            if (cv.skills.length < 6) {
              tips.add(
                'Aim for 6–12 concrete technical skills tailored to your target role.',
              );
            }
            if (tips.isNotEmpty) return tips;
          }
        }
      } catch (_) {}
    }
    return const [];
  }

  List<String> _contextualSuggestions(String section, CvBuilderModel cv) {
    switch (section) {
      case 'Personal Info':
        return [
          if (cv.fullName.isEmpty) 'Add your full name as it appears on official documents.',
          if (cv.email.isEmpty) 'Include a professional email address.',
          if (cv.linkedin.isEmpty) 'Add your LinkedIn URL so recruiters can verify your profile.',
          if (cv.github.isEmpty) 'Add your GitHub link to showcase code and projects.',
          if (cv.location.isEmpty) 'Add your city and country for location-based job matching.',
          if (cv.linkedin.isNotEmpty && cv.github.isNotEmpty)
            'Your contact header looks complete. Double-check that all links are public.',
        ];
      case 'Education':
        return [
          if (cv.educationItems.isEmpty)
            'Add your degree, institution, and graduation year (or expected year).',
          'Include relevant coursework (e.g., Data Structures, Databases, Software Engineering).',
          'Mention honors, scholarships, or notable academic projects.',
        ];
      case 'Skills':
        return [
          if (cv.skills.isEmpty)
            'Add 6–12 core technical skills separated by commas.',
          if (cv.skills.length > 14)
            'Focus on your strongest 8–12 skills most relevant to the role.',
          'Place skills mentioned in your target job description at the front.',
          'Avoid overly generic tools like MS Word or basic OS usage.',
        ];
      case 'Projects':
        return [
          if (cv.projectItems.isEmpty)
            'Add 2–3 projects showing what you built, the tech stack, and the outcome.',
          'Include measurable impact (e.g., "reduced query time by 35%" or "200+ active users").',
          'Include a GitHub repository or live demo link for each project.',
        ];
      case 'Experience':
        return [
          if (cv.experienceItems.isEmpty)
            'Add internships, part-time roles, freelance gigs, or open-source contributions.',
          'Begin each line with a strong action verb (Built, Led, Automated, Improved).',
          'Mention team size, tools used, and timeline.',
        ];
      case 'Certifications':
        return [
          if (cv.certificationItems.isEmpty)
            'Add verified certifications from Google, AWS, Meta, Coursera, or university workshops.',
          'Include the issuing organization and completion year.',
        ];
      default:
        return const [];
    }
  }

  @override
  Future<String> exportCvText(CvBuilderModel cv) async {
    final text = cv.toFormattedText();
    final uid = _uid;
    if (uid != null) {
      try {
        await _firestore.collection('users').doc(uid).set({
          'cvDownloadedAt': DateTime.now().toIso8601String(),
        }, SetOptions(merge: true));
      } catch (e) {
        debugPrint('CvBuilderRepoImpl.exportCvText metadata update skipped: $e');
      }
    }
    return text;
  }
}