import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../view/model/skill_gap_model.dart';

class SkillGapRepo {
  static const String mlBaseUrl = 'http://10.0.2.2:8000';

  static const Map<String, List<List<String>>> _defaultRoles = {
    'Backend Developer': [
      ['Python', 'High'],
      ['Firebase', 'High'],
      ['REST API', 'High'],
      ['Docker', 'High'],
      ['Flask / Django', 'Medium'],
      ['Git', 'Medium'],
      ['Unit Testing', 'Medium'],
      ['Cloud (AWS)', 'Medium'],
    ],
    'Frontend Developer': [
      ['HTML/CSS', 'High'],
      ['JavaScript', 'High'],
      ['React', 'High'],
      ['Git', 'Medium'],
      ['TypeScript', 'Medium'],
      ['Responsive Design', 'Medium'],
      ['Unit Testing', 'Medium'],
    ],
    'Mobile Developer': [
      ['Flutter', 'High'],
      ['Dart', 'High'],
      ['Firebase', 'High'],
      ['REST API', 'Medium'],
      ['State Management', 'Medium'],
      ['Git', 'Medium'],
      ['Unit Testing', 'Medium'],
    ],
    'Data Analyst': [
      ['Python', 'High'],
      ['SQL', 'High'],
      ['Statistics', 'High'],
      ['Data Visualization (Tableau / Power BI)', 'High'],
      ['Excel', 'Medium'],
      ['Pandas', 'Medium'],
    ],
  };

  bool get isLoggedIn => FirebaseAuth.instance.currentUser != null;

  DocumentReference<Map<String, dynamic>>? get _userDoc {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return null;
    return FirebaseFirestore.instance.collection('users').doc(uid);
  }

  Future<SkillProfile> fetchProfile() async {
    final doc = _userDoc;
    if (doc == null) {
      return const SkillProfile(skills: [], targetRole: '');
    }
    final snap = await doc.get();
    return SkillProfile.fromMap(snap.data() ?? {});
  }

  Future<List<SkillRequirement>> fetchRoleRequirements(String role) async {
    try {
      final snap = await FirebaseFirestore.instance
          .collection('role_skills')
          .doc(role)
          .get();
      final raw = snap.data()?['skills'];
      if (raw is List) {
        final out = <SkillRequirement>[];
        for (final e in raw) {
          if (e is Map) {
            final r = SkillRequirement.fromMap(Map<String, dynamic>.from(e));
            if (r.name.isNotEmpty) out.add(r);
          } else {
            final name = e.toString().trim();
            if (name.isNotEmpty) out.add(SkillRequirement(name, 'Medium'));
          }
        }
        if (out.isNotEmpty) return out;
      }
    } catch (e) {
      debugPrint('role_skills read failed, using built-in list: $e');
    }
    return defaultRequirementsFor(role);
  }

  List<SkillRequirement> defaultRequirementsFor(String role) {
    final r = role.toLowerCase();
    var key = 'Backend Developer';
    for (final k in _defaultRoles.keys) {
      final kl = k.toLowerCase();
      if (r == kl || r.contains(kl) || kl.contains(r)) {
        key = k;
        break;
      }
    }
    return _defaultRoles[key]!
        .map((e) => SkillRequirement(e[0], e[1]))
        .toList();
  }

  Future<MlSkillAnalysis?> analyzeWithMl({
    required String role,
    required List<String> skills,
  }) async {
    try {
      final response = await http
          .post(
        Uri.parse('$mlBaseUrl/api/analyze-profile'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'user_id': FirebaseAuth.instance.currentUser?.uid ?? '',
          'target_role': role,
          'skills': skills.map((s) => {'name': s, 'level': 0.7}).toList(),
        }),
      )
          .timeout(const Duration(seconds: 4));

      if (response.statusCode == 200) {
        final decoded = jsonDecode(response.body);
        if (decoded is Map<String, dynamic>) {
          return MlSkillAnalysis.fromJson(decoded);
        }
      }
    } catch (e) {
      debugPrint('ML backend unavailable, using local analysis: $e');
    }
    return null;
  }

  Future<void> saveTargetRole(String role) async {
    try {
      await _userDoc?.set({'targetRole': role}, SetOptions(merge: true));
    } catch (e) {
      debugPrint('could not save targetRole: $e');
    }
  }

  Future<void> saveResult(SkillGapResult result) async {
    try {
      await _userDoc?.set({'skillGap': result.toMap()}, SetOptions(merge: true));
    } catch (e) {
      debugPrint('could not save skillGap: $e');
    }
  }
}