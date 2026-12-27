class MockInterviewEvaluation {
  final int score;
  final String feedback;
  final List<String> strengths;
  final List<String> improvements;

  const MockInterviewEvaluation({
    required this.score,
    required this.feedback,
    required this.strengths,
    required this.improvements,
  });

  factory MockInterviewEvaluation.fromMap(Map<String, dynamic> map) {
    List<String> toList(dynamic v) =>
        v is List ? v.map((e) => e.toString()).toList() : const [];
    return MockInterviewEvaluation(
      score: (map['score'] is int)
          ? map['score'] as int
          : int.tryParse((map['score'] ?? '0').toString()) ?? 0,
      feedback: (map['feedback'] ?? '').toString(),
      strengths: toList(map['strengths']),
      improvements: toList(map['improvements']),
    );
  }

  Map<String, dynamic> toMap() => {
        'score': score,
        'feedback': feedback,
        'strengths': strengths,
        'improvements': improvements,
      };
}
