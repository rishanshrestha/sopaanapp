import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:http/http.dart' as http;

import '../model/cover_letter_model.dart';

class CoverLetterRepository {
  final String mlBaseUrl;

  CoverLetterRepository({this.mlBaseUrl = 'http://10.0.2.2:8000'});

  Future<CoverLetterModel?> fetchSaved() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return null;

    final doc =
        await FirebaseFirestore.instance.collection('users').doc(uid).get();
    final data = doc.data();
    if (data != null && data['coverLetter'] is Map<String, dynamic>) {
      return CoverLetterModel.fromMap(
        Map<String, dynamic>.from(data['coverLetter'] as Map),
      );
    }
    return null;
  }

  Future<CoverLetterModel> generate({
    required String fullName,
    required String jobTitle,
    required String company,
    required String tone,
    required List<String> skills,
    required List<String> projects,
  }) async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) throw Exception('Please login first');

    String? generated;
    try {
      final response = await http
          .post(
            Uri.parse('$mlBaseUrl/api/generate-cover-letter'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({
              'user_id': uid,
              'full_name': fullName,
              'job_title': jobTitle,
              'company': company,
              'tone': tone,
              'skills': skills,
              'projects': projects,
            }),
          )
          .timeout(const Duration(seconds: 6));

      if (response.statusCode == 200) {
        final decoded = jsonDecode(response.body);
        if (decoded is Map<String, dynamic> &&
            decoded['cover_letter'] is String) {
          generated = decoded['cover_letter'] as String;
        }
      }
    } catch (_) {
      // Fallback if ML backend is unreachable from physical device.
    }

    generated ??= _localFallback(
      fullName: fullName,
      jobTitle: jobTitle,
      company: company,
      skills: skills,
      projects: projects,
    );

    final model = CoverLetterModel(
      jobTitle: jobTitle,
      company: company,
      tone: tone,
      content: generated,
    );

    await FirebaseFirestore.instance.collection('users').doc(uid).set({
      'coverLetter': model.toMap(),
      'coverLetterUpdatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));

    return model;
  }

  String _localFallback({
    required String fullName,
    required String jobTitle,
    required String company,
    required List<String> skills,
    required List<String> projects,
  }) {
    final name = fullName.isEmpty ? 'Candidate' : fullName;
    final role = jobTitle.isEmpty ? 'Software Developer' : jobTitle;
    final org = company.isEmpty ? 'your organization' : company;
    final skillsStr = skills.isEmpty ? 'software development' : skills.join(', ');
    final projStr = projects.isEmpty ? 'technical projects' : projects.join(', ');
    return 'Dear Hiring Manager,\n\n'
        'I am writing to apply for the $role position at $org. '
        'With hands-on experience in $skillsStr, I am excited to contribute to your team.\n\n'
        'Through my work on $projStr, I have built reliable solutions and delivered measurable results.\n\n'
        'Sincerely,\n$name';
  }
}
