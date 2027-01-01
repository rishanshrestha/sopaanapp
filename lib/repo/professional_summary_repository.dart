import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:http/http.dart' as http;

class ProfessionalSummaryRepository {
  final String mlBaseUrl;

  ProfessionalSummaryRepository({this.mlBaseUrl = 'http://10.0.2.2:8000'});

  Future<String?> fetchSaved() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return null;

    final doc =
        await FirebaseFirestore.instance.collection('users').doc(uid).get();
    final data = doc.data();
    return data?['professionalSummary']?.toString();
  }

  Future<String> generateAndSave({
    required String fullName,
    required String targetRole,
    required List<String> skills,
    required List<String> projects,
    required List<String> experience,
  }) async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) throw Exception('Please login first');

    String? summary;
    try {
      final response = await http
          .post(
            Uri.parse('$mlBaseUrl/api/generate-summary'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({
              'user_id': uid,
              'full_name': fullName,
              'target_role': targetRole,
              'skills': skills,
              'projects': projects,
              'experience': experience,
            }),
          )
          .timeout(const Duration(seconds: 6));

      if (response.statusCode == 200) {
        final decoded = jsonDecode(response.body);
        if (decoded is Map<String, dynamic> && decoded['summary'] is String) {
          summary = decoded['summary'] as String;
        }
      }
    } catch (_) {
      // Local fallback if ML backend is unreachable.
    }

    summary ??= 'Results-driven $targetRole with hands-on experience in ${skills.take(5).join(', ')}.';

    await FirebaseFirestore.instance.collection('users').doc(uid).set({
      'professionalSummary': summary,
      'professionalSummaryUpdatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));

    return summary;
  }
}
