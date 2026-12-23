import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:http/http.dart' as http;

import '../model/cv_upload_model.dart';
import 'cv_repository.dart';

class CvUploadRepository {
  final String mlBaseUrl;

  CvUploadRepository({this.mlBaseUrl = 'http://10.0.2.2:8000'});

  Future<Map<String, dynamic>?> uploadCv(CvUploadModel cv) async {
    await saveCV(cv.toMap());

    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return null;

    Map<String, dynamic>? analysis;
    try {
      final response = await http
          .post(
            Uri.parse('$mlBaseUrl/api/upload-cv'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({
              'user_id': uid,
              'cv': cv.toMap(),
              'cv_url': cv.url,
              'file_name': cv.fileName,
              'skills': cv.skills,
              'projects': cv.projects,
              'target_role': cv.targetRole,
            }),
          )
          .timeout(const Duration(seconds: 6));

      if (response.statusCode == 200) {
        final decoded = jsonDecode(response.body);
        if (decoded is Map<String, dynamic> &&
            decoded['analysis'] is Map<String, dynamic>) {
          analysis = Map<String, dynamic>.from(decoded['analysis'] as Map);
        }
      }
    } catch (_) {
      // ML server may be unreachable from a physical device; use local fallback.
    }

    analysis ??= {
      'readiness_score': cv.url.isNotEmpty ? 75 : 50,
      'matched_skills': cv.skills.isNotEmpty ? cv.skills : ['CV Uploaded'],
      'missing_skills': cv.skills.isEmpty ? ['Add skills in profile'] : <String>[],
      'recommendations': [
        'CV "${cv.fileName}" uploaded successfully.',
        'Keep your skills and projects updated for higher job match scores.',
      ],
    };

    await FirebaseFirestore.instance.collection('users').doc(uid).set({
      'cvAnalysis': analysis,
      'cvAnalysisUpdatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));

    return analysis;
  }
}
