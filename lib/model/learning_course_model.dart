class LearningCourse {
  final String id;
  final String title;
  final String tag;
  final String priority; // 'High' or 'Medium'
  final String reason;
  final String duration;
  final String difficulty; // Beginner, Intermediate, Advanced
  final String type;
  final int progress; // 0-100
  final String pdfUrl;
  final List<Map<String, dynamic>> quizQuestions;

  const LearningCourse({
    required this.id,
    required this.title,
    required this.tag,
    required this.priority,
    required this.reason,
    required this.duration,
    required this.difficulty,
    required this.type,
    this.progress = 0,
    this.pdfUrl = '',
    this.quizQuestions = const [],
  });

  factory LearningCourse.fromMap(String id, Map<String, dynamic> data) {
    final rawQuiz = data['quiz_questions'];
    final quiz = rawQuiz is List
        ? rawQuiz
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList()
        : <Map<String, dynamic>>[];
    return LearningCourse(
      id: id,
      title: (data['title'] ?? '').toString(),
      tag: (data['tag'] ?? 'Technical').toString(),
      priority: (data['priority'] ?? 'High').toString(),
      reason: (data['reason'] ?? '').toString(),
      duration: (data['duration'] ?? '4 hrs').toString(),
      difficulty: (data['difficulty'] ?? 'Beginner').toString(),
      type: (data['type'] ?? 'PDF + Quiz').toString(),
      progress: (data['progress'] is int) ? data['progress'] as int : 0,
      pdfUrl: (data['pdf_url'] ?? '').toString(),
      quizQuestions: quiz,
    );
  }
}

