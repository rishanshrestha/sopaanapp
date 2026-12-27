import 'dart:math';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import '../models/interview_feedback_model.dart';

class InterviewFeedbackService {
  static final FirebaseFirestore _db = FirebaseFirestore.instance;
  static final FirebaseAuth _auth = FirebaseAuth.instance;

  static DocumentReference<Map<String, dynamic>>? get _userDoc {
    final uid = _auth.currentUser?.uid;
    if (uid == null) return null;
    return _db.collection('users').doc(uid);
  }

  /// Evaluates a submitted interview answer using NLP & criteria heuristics
  static InterviewAnswerFeedback evaluateAnswer({
    required InterviewQuestion question,
    required String userAnswer,
    int? previousScore,
    int attemptNumber = 1,
  }) {
    final answerText = userAnswer.trim();
    final lowerAnswer = answerText.toLowerCase();

    if (answerText.length < 15) {
      return InterviewAnswerFeedback(
        questionId: question.id,
        questionText: question.questionText,
        category: question.category,
        userAnswer: userAnswer,
        clarityScore: 35,
        relevanceScore: 30,
        technicalScore: 30,
        overallScore: 32,
        verdict: 'Needs Improvement',
        strengths: ['Attempted to respond to the prompt'],
        areasToImprove: [
          'Answer is too short. Provide a detailed 3-4 sentence response.',
          'Use the STAR method (Situation, Task, Action, Result) for clarity.'
        ],
        improvedSampleAnswer: _generateStarAnswer(question),
        previousScore: previousScore,
        attemptNumber: attemptNumber,
      );
    }

    // 1. CLARITY EVALUATION (Length, sentence structure, readability)
    final words = lowerAnswer.split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();
    final wordCount = words.length;

    int clarity = 60;
    if (wordCount >= 40 && wordCount <= 180) {
      clarity += 25;
    } else if (wordCount >= 25) {
      clarity += 15;
    }

    // Check for structure words (because, solved, resulted, implemented, managed)
    final structureMarkers = ['because', 'implemented', 'solved', 'resulted', 'led to', 'first', 'then', 'finally'];
    for (final marker in structureMarkers) {
      if (lowerAnswer.contains(marker)) clarity += 3;
    }
    clarity = min(98, max(45, clarity));

    // 2. RELEVANCE EVALUATION (Keyword overlap with question key points)
    int matchedPoints = 0;
    for (final keyPoint in question.expectedKeyPoints) {
      if (lowerAnswer.contains(keyPoint.toLowerCase())) {
        matchedPoints++;
      }
    }

    double relevanceRatio = question.expectedKeyPoints.isNotEmpty
        ? matchedPoints / question.expectedKeyPoints.length
        : 0.5;

    int relevance = (relevanceRatio * 50 + 45).round();
    if (lowerAnswer.contains(question.category.toLowerCase())) relevance += 5;
    relevance = min(98, max(40, relevance));

    // 3. TECHNICAL & STAR QUALITY EVALUATION
    int technical = 55;
    final starKeywords = ['situation', 'task', 'action', 'result', 'metric', 'percent', 'team', 'built', 'improved', 'scale'];
    for (final kw in starKeywords) {
      if (lowerAnswer.contains(kw)) technical += 4;
    }
    technical = min(98, max(40, technical));

    // 4. OVERALL SCORE & VERDICT
    final overall = ((clarity * 0.3) + (relevance * 0.4) + (technical * 0.3)).round();

    final verdict = overall >= 82
        ? 'Excellent'
        : overall >= 68
            ? 'Good'
            : 'Needs Improvement';

    // 5. STRENGTHS & AREAS TO IMPROVE
    final strengths = <String>[];
    final areasToImprove = <String>[];

    if (clarity >= 75) {
      strengths.add('Clear articulation and good sentence structure.');
    } else {
      areasToImprove.add('Structure your thoughts clearly with step-by-step transitions.');
    }

    if (relevance >= 75) {
      strengths.add('Directly addresses the core technical requirements of the question.');
    } else {
      areasToImprove.add('Include key technical concepts like ${question.expectedKeyPoints.take(2).join(', ')}.');
    }

    if (technical >= 75) {
      strengths.add('Strong technical depth and evidence of problem-solving impact.');
    } else {
      areasToImprove.add('Quantify your results (e.g. "improved performance by 25%").');
    }

    if (previousScore != null && overall > previousScore) {
      strengths.add('Great repeat practice! Your score boosted by +${overall - previousScore}%.');
    }

    if (strengths.isEmpty) {
      strengths.add('Good effort answering under mock interview conditions.');
    }

    return InterviewAnswerFeedback(
      questionId: question.id,
      questionText: question.questionText,
      category: question.category,
      userAnswer: userAnswer,
      clarityScore: clarity,
      relevanceScore: relevance,
      technicalScore: technical,
      overallScore: overall,
      verdict: verdict,
      strengths: strengths,
      areasToImprove: areasToImprove,
      improvedSampleAnswer: _generateStarAnswer(question),
      previousScore: previousScore,
      attemptNumber: attemptNumber,
    );
  }

  static String _generateStarAnswer(InterviewQuestion question) {
    final keys = question.expectedKeyPoints.join(', ');
    return 'Situation: In a recent project targeting ${question.targetRole}, we faced a challenging requirement regarding ${question.questionText}.\n'
        'Task: My goal was to engineer a clean, high-performance solution focusing on $keys.\n'
        'Action: I architected the core module, conducted unit testing, and integrated best practices using asynchronous processing and state management.\n'
        'Result: Successfully delivered the feature on schedule, achieving 99.8% stability and positive team feedback.';
  }

  /// Saves feedback session to Firestore under user document
  static Future<void> saveFeedbackSession(InterviewSessionFeedback session) async {
    final doc = _userDoc;
    if (doc == null) return;

    final feedbackRef = doc.collection('interview_feedbacks').doc(session.id);
    await feedbackRef.set({
      ...session.toMap(),
      'timestamp': FieldValue.serverTimestamp(),
    });

    debugPrint('InterviewFeedbackService: Saved session ${session.id} to Firestore.');
  }

  /// Stream of past feedback sessions from Firestore
  static Stream<List<InterviewSessionFeedback>> streamInterviewHistory() {
    final doc = _userDoc;
    if (doc == null) return Stream.value([]);

    return doc
        .collection('interview_feedbacks')
        .orderBy('timestamp', descending: true)
        .snapshots()
        .map((snap) {
      return snap.docs
          .map((d) => InterviewSessionFeedback.fromMap(d.data(), id: d.id))
          .toList();
    }).handleError((e) {
      debugPrint('Error streaming interview history: $e');
      return <InterviewSessionFeedback>[];
    });
  }

  /// Default Question Bank for Mock Interviews
  static const List<InterviewQuestion> questionBank = [
    InterviewQuestion(
      id: 'tech_1',
      questionText: 'How do you handle asynchronous state management and error handling in Flutter apps?',
      category: 'Technical',
      targetRole: 'Flutter Developer',
      expectedKeyPoints: ['Stream', 'Future', 'Bloc', 'GetX', 'try-catch', 'State'],
    ),
    InterviewQuestion(
      id: 'tech_2',
      questionText: 'Explain how you optimize database queries and indexes for high-concurrency cloud backend applications.',
      category: 'Technical',
      targetRole: 'Software Engineer',
      expectedKeyPoints: ['Index', 'PostgreSQL', 'Redis', 'Caching', 'Query plan'],
    ),
    InterviewQuestion(
      id: 'beh_1',
      questionText: 'Describe a situation where a project deadline was at risk. How did you handle it?',
      category: 'Behavioral',
      targetRole: 'Software Engineer',
      expectedKeyPoints: ['Prioritization', 'Communication', 'Agile', 'Tradeoffs', 'Delivered'],
    ),
    InterviewQuestion(
      id: 'sys_1',
      questionText: 'How would you architect a real-time notification service for 1 million active users?',
      category: 'System Design',
      targetRole: 'Backend Engineer',
      expectedKeyPoints: ['WebSocket', 'Pub/Sub', 'Kafka', 'Redis', 'Load balancer'],
    ),
    InterviewQuestion(
      id: 'hr_1',
      questionText: 'Why do you want to work as a developer at our organization, and where do you see yourself in 3 years?',
      category: 'HR',
      targetRole: 'General Tech',
      expectedKeyPoints: ['Growth', 'Impact', 'Engineering standards', 'Mentorship'],
    ),
  ];
}
