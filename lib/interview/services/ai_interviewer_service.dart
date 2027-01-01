import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/interview_feedback_model.dart';
import 'interview_feedback_service.dart';

class AiInterviewerService {
  final String baseUrl;

  AiInterviewerService({this.baseUrl = 'http://10.0.2.2:8000'});

  Future<Map<String, dynamic>> startSession({
    required String userId,
    required String targetRole,
    required String category,
    List<String> skills = const [],
  }) async {
    try {
      final response = await http
          .post(
            Uri.parse('$baseUrl/api/interview/start'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({
              'user_id': userId,
              'target_role': targetRole,
              'category': category,
              'skills': skills,
            }),
          )
          .timeout(const Duration(seconds: 6));

      if (response.statusCode == 200) {
        final decoded = jsonDecode(response.body);
        if (decoded is Map<String, dynamic> && decoded['question'] is Map) {
          final qMap = Map<String, dynamic>.from(decoded['question'] as Map);
          return {
            'session_id': decoded['session_id']?.toString() ?? 'local',
            'question': _questionFromMap(qMap, targetRole),
          };
        }
      }
    } catch (_) {}

    final fallback = InterviewFeedbackService.questionBank.firstWhere(
      (q) => category == 'All' || q.category == category,
      orElse: () => InterviewFeedbackService.questionBank.first,
    );
    return {
      'session_id': 'local_${DateTime.now().millisecondsSinceEpoch}',
      'question': fallback,
    };
  }

  Future<Map<String, dynamic>> analyzeAnswer({
    required String sessionId,
    required InterviewQuestion question,
    required String answerText,
  }) async {
    try {
      final response = await http
          .post(
            Uri.parse('$baseUrl/api/interview/answer-analysis'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({
              'session_id': sessionId,
              'question': {
                'id': question.id,
                'question_text': question.questionText,
                'category': question.category,
                'expected_key_points': question.expectedKeyPoints,
              },
              'answer_text': answerText,
            }),
          )
          .timeout(const Duration(seconds: 6));

      if (response.statusCode == 200) {
        final decoded = jsonDecode(response.body);
        if (decoded is Map<String, dynamic> && decoded['analysis'] is Map) {
          return Map<String, dynamic>.from(decoded['analysis'] as Map);
        }
      }
    } catch (_) {}

    final local = InterviewFeedbackService.evaluateAnswer(
      question: question,
      userAnswer: answerText,
    );
    return {
      'question_id': local.questionId,
      'question_text': local.questionText,
      'category': local.category,
      'answer_text': local.userAnswer,
      'overall_score': local.overallScore,
      'technical_score': local.technicalScore,
      'relevance_score': local.relevanceScore,
      'completeness_score': local.clarityScore,
      'clarity_score': local.clarityScore,
      'problem_solving_score': local.technicalScore,
      'strengths': local.strengths,
      'improvements': local.areasToImprove,
      'explanation': 'Evaluated locally (${local.overallScore}/100).',
    };
  }

  Future<InterviewQuestion> nextQuestion({
    required String sessionId,
    required String targetRole,
    required String category,
    required List<String> askedQuestions,
    required String lastAnswer,
    int? lastScore,
  }) async {
    try {
      final response = await http
          .post(
            Uri.parse('$baseUrl/api/interview/next-question'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({
              'session_id': sessionId,
              'target_role': targetRole,
              'category': category,
              'asked_questions': askedQuestions,
              'last_answer': lastAnswer,
              'last_score': lastScore,
            }),
          )
          .timeout(const Duration(seconds: 6));

      if (response.statusCode == 200) {
        final decoded = jsonDecode(response.body);
        if (decoded is Map<String, dynamic> && decoded['question'] is Map) {
          return _questionFromMap(
            Map<String, dynamic>.from(decoded['question'] as Map),
            targetRole,
          );
        }
      }
    } catch (_) {}

    final askedLower = askedQuestions.map((e) => e.toLowerCase()).toSet();
    final next = InterviewFeedbackService.questionBank.firstWhere(
      (q) => !askedLower.contains(q.questionText.toLowerCase()),
      orElse: () => InterviewFeedbackService.questionBank.first,
    );
    return next;
  }

  Future<Map<String, dynamic>?> endSession({
    required String sessionId,
    required String userId,
  }) async {
    try {
      final response = await http
          .post(
            Uri.parse('$baseUrl/api/interview/end'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({
              'session_id': sessionId,
              'user_id': userId,
            }),
          )
          .timeout(const Duration(seconds: 6));

      if (response.statusCode == 200) {
        final decoded = jsonDecode(response.body);
        if (decoded is Map<String, dynamic> && decoded['report'] is Map) {
          return Map<String, dynamic>.from(decoded['report'] as Map);
        }
      }
    } catch (_) {}
    return null;
  }

  InterviewQuestion _questionFromMap(
    Map<String, dynamic> map,
    String targetRole,
  ) {
    return InterviewQuestion(
      id: map['id']?.toString() ?? 'q_dyn',
      questionText: map['question_text']?.toString() ?? '',
      category: map['category']?.toString() ?? 'Technical',
      targetRole: targetRole,
      expectedKeyPoints: (map['expected_key_points'] as List?)
              ?.map((e) => e.toString())
              .toList() ??
          const [],
    );
  }
}
