import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:http/http.dart' as http;

import '../model/mock_interview_model.dart';

class MockInterviewRepository {
  final String mlBaseUrl;

  MockInterviewRepository({this.mlBaseUrl = 'http://10.0.2.2:8000'});

  Future<List<String>> fetchQuestions({
    required String targetRole,
    required List<String> skills,
  }) async {
    try {
      final response = await http
          .post(
            Uri.parse('$mlBaseUrl/api/mock-interview/questions'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({
              'target_role': targetRole,
              'skills': skills,
            }),
          )
          .timeout(const Duration(seconds: 6));

      if (response.statusCode == 200) {
        final decoded = jsonDecode(response.body);
        if (decoded is Map<String, dynamic> && decoded['questions'] is List) {
          return (decoded['questions'] as List)
              .map((e) => e.toString())
              .toList();
        }
      }
    } catch (_) {
      // Fallback if ML backend is unreachable.
    }

    return [
      'Tell me about a challenging $targetRole project you built.',
      'How do you debug a difficult issue in production or testing?',
      'How do you collaborate with a team to deliver features on time?',
      if (skills.isNotEmpty)
        'Describe how you have applied ${skills.first} in a real project.',
    ];
  }

  Future<MockInterviewEvaluation> evaluateAndSave({
    required String targetRole,
    required List<Map<String, String>> qaList,
  }) async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) throw Exception('Please login first');

    MockInterviewEvaluation? evaluation;
    try {
      final response = await http
          .post(
            Uri.parse('$mlBaseUrl/api/mock-interview/evaluate'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({
              'user_id': uid,
              'target_role': targetRole,
              'qa_list': qaList,
            }),
          )
          .timeout(const Duration(seconds: 6));

      if (response.statusCode == 200) {
        final decoded = jsonDecode(response.body);
        if (decoded is Map<String, dynamic> &&
            decoded['evaluation'] is Map<String, dynamic>) {
          evaluation = MockInterviewEvaluation.fromMap(
            Map<String, dynamic>.from(decoded['evaluation'] as Map),
          );
        }
      }
    } catch (_) {
      // Local fallback if ML backend is unreachable.
    }

    evaluation ??= _localEvaluate(targetRole, qaList);

    await FirebaseFirestore.instance.collection('users').doc(uid).set({
      'mockInterview': {
        'targetRole': targetRole,
        'qaList': qaList,
        'evaluation': evaluation.toMap(),
      },
      'mockInterviewUpdatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));

    return evaluation;
  }

  MockInterviewEvaluation _localEvaluate(
    String targetRole,
    List<Map<String, String>> qaList,
  ) {
    final answered =
        qaList.where((qa) => (qa['answer'] ?? '').trim().isNotEmpty).toList();
    final score = answered.isEmpty
        ? 0
        : ((answered.length / qaList.length) * 85).round().clamp(0, 100);
    return MockInterviewEvaluation(
      score: score,
      feedback: 'Mock interview completed for $targetRole ($score%).',
      strengths: ['Answered ${answered.length} of ${qaList.length} questions.'],
      improvements: ['Add concrete examples and measurable results.'],
    );
  }
}
