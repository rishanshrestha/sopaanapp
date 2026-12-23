import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:http/http.dart' as http;

import '../model/cv_analysis_model.dart';

class CvAnalysisRepository {
  final String mlBaseUrl;

  CvAnalysisRepository({this.mlBaseUrl = 'http://10.0.2.2:8000'});

  Future<CvAnalysisModel?> fetchSavedAnalysis() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return null;

    final doc =
        await FirebaseFirestore.instance.collection('users').doc(uid).get();
    final data = doc.data();
    if (data != null && data['cvAnalysis'] is Map<String, dynamic>) {
      return CvAnalysisModel.fromMap(
        Map<String, dynamic>.from(data['cvAnalysis'] as Map),
      );
    }
    return null;
  }

  Future<CvAnalysisModel> analyzeCv({
    required String targetRole,
    required List<String> skills,
    required List<String> projects,
  }) async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) {
      throw Exception('Please login first');
    }

    final response = await http
        .post(
          Uri.parse('$mlBaseUrl/api/upload-cv'),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({
            'user_id': uid,
            'target_role': targetRole,
            'skills': skills,
            'projects': projects,
          }),
        )
        .timeout(const Duration(seconds: 10));

    if (response.statusCode != 200) {
      throw Exception('ML analysis failed (${response.statusCode})');
    }

    final decoded = jsonDecode(response.body);
    if (decoded is Map<String, dynamic> &&
        decoded['analysis'] is Map<String, dynamic>) {
      final analysisMap = Map<String, dynamic>.from(decoded['analysis'] as Map);
      await FirebaseFirestore.instance.collection('users').doc(uid).set({
        'cvAnalysis': analysisMap,
        'cvAnalysisUpdatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
      return CvAnalysisModel.fromMap(analysisMap);
    }
    throw Exception('Invalid analysis response');
  }
}
