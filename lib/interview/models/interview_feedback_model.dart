class InterviewQuestion {
  final String id;
  final String questionText;
  final String category; // 'Technical', 'Behavioral', 'System Design', 'HR'
  final String targetRole;
  final List<String> expectedKeyPoints;

  const InterviewQuestion({
    required this.id,
    required this.questionText,
    required this.category,
    required this.targetRole,
    required this.expectedKeyPoints,
  });
}

class InterviewAnswerFeedback {
  final String questionId;
  final String questionText;
  final String category;
  final String userAnswer;
  final int clarityScore;
  final int relevanceScore;
  final int technicalScore;
  final int overallScore;
  final String verdict;
  final List<String> strengths;
  final List<String> areasToImprove;
  final String improvedSampleAnswer;
  final int? previousScore;
  final int attemptNumber;

  const InterviewAnswerFeedback({
    required this.questionId,
    required this.questionText,
    required this.category,
    required this.userAnswer,
    required this.clarityScore,
    required this.relevanceScore,
    required this.technicalScore,
    required this.overallScore,
    required this.verdict,
    required this.strengths,
    required this.areasToImprove,
    required this.improvedSampleAnswer,
    this.previousScore,
    this.attemptNumber = 1,
  });

  int get scoreDelta =>
      previousScore != null ? overallScore - previousScore! : 0;

  Map<String, dynamic> toMap() {
    return {
      'questionId': questionId,
      'questionText': questionText,
      'category': category,
      'userAnswer': userAnswer,
      'clarityScore': clarityScore,
      'relevanceScore': relevanceScore,
      'technicalScore': technicalScore,
      'overallScore': overallScore,
      'verdict': verdict,
      'strengths': strengths,
      'areasToImprove': areasToImprove,
      'improvedSampleAnswer': improvedSampleAnswer,
      'previousScore': previousScore,
      'attemptNumber': attemptNumber,
    };
  }

  factory InterviewAnswerFeedback.fromMap(Map<String, dynamic> map) {
    return InterviewAnswerFeedback(
      questionId: map['questionId']?.toString() ?? '',
      questionText: map['questionText']?.toString() ?? '',
      category: map['category']?.toString() ?? 'General',
      userAnswer: map['userAnswer']?.toString() ?? '',
      clarityScore: (map['clarityScore'] as num?)?.toInt() ?? 70,
      relevanceScore: (map['relevanceScore'] as num?)?.toInt() ?? 70,
      technicalScore: (map['technicalScore'] as num?)?.toInt() ?? 70,
      overallScore: (map['overallScore'] as num?)?.toInt() ?? 70,
      verdict: map['verdict']?.toString() ?? 'Good',
      strengths: (map['strengths'] as List?)
              ?.map((e) => e.toString())
              .toList() ??
          [],
      areasToImprove: (map['areasToImprove'] as List?)
              ?.map((e) => e.toString())
              .toList() ??
          [],
      improvedSampleAnswer: map['improvedSampleAnswer']?.toString() ?? '',
      previousScore: (map['previousScore'] as num?)?.toInt(),
      attemptNumber: (map['attemptNumber'] as num?)?.toInt() ?? 1,
    );
  }
}

class InterviewSessionFeedback {
  final String id;
  final String targetRole;
  final String dateStr;
  final int averageScore;
  final List<InterviewAnswerFeedback> answers;
  final String interviewMode;
  final String category;
  final int durationMinutes;

  const InterviewSessionFeedback({
    required this.id,
    required this.targetRole,
    required this.dateStr,
    required this.averageScore,
    required this.answers,
    this.interviewMode = 'Text Interview',
    this.category = 'All',
    this.durationMinutes = 15,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'targetRole': targetRole,
      'dateStr': dateStr,
      'averageScore': averageScore,
      'answers': answers.map((a) => a.toMap()).toList(),
      'interviewMode': interviewMode,
      'category': category,
      'durationMinutes': durationMinutes,
    };
  }

  factory InterviewSessionFeedback.fromMap(Map<String, dynamic> map, {String? id}) {
    final rawAnswers = map['answers'] as List?;
    final answersList = rawAnswers != null
        ? rawAnswers
            .whereType<Map<String, dynamic>>()
            .map((m) => InterviewAnswerFeedback.fromMap(m))
            .toList()
        : <InterviewAnswerFeedback>[];

    return InterviewSessionFeedback(
      id: id ?? map['id']?.toString() ?? '',
      targetRole: map['targetRole']?.toString() ?? 'Software Engineer',
      dateStr: map['dateStr']?.toString() ?? 'Recently',
      averageScore: (map['averageScore'] as num?)?.toInt() ?? 75,
      answers: answersList,
      interviewMode: map['interviewMode']?.toString() ?? 'Text Interview',
      category: map['category']?.toString() ??
          (answersList.isNotEmpty ? answersList.first.category : 'All'),
      durationMinutes: (map['durationMinutes'] as num?)?.toInt() ?? 15,
    );
  }
}
