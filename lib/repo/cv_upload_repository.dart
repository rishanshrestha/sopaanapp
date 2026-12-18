import 'dart:convert';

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
          .timeout(const Duration(seconds: 8));

      if (response.statusCode == 200) {
        final decoded = jsonDecode(response.body);
        if (decoded is Map<String, dynamic> &&
            decoded['analysis'] is Map<String, dynamic>) {
          return Map<String, dynamic>.from(decoded['analysis'] as Map);
        }
      }
    } catch (_) {
      // ML server may be offline; Firebase save already succeeded.
    }
    return null;
  }
}
