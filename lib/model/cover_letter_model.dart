class CoverLetterModel {
  final String jobTitle;
  final String company;
  final String tone;
  final String content;

  const CoverLetterModel({
    required this.jobTitle,
    required this.company,
    required this.tone,
    required this.content,
  });

  Map<String, dynamic> toMap() {
    return {
      'jobTitle': jobTitle,
      'company': company,
      'tone': tone,
      'content': content,
    };
  }

  factory CoverLetterModel.fromMap(Map<String, dynamic> map) {
    return CoverLetterModel(
      jobTitle: (map['jobTitle'] ?? '').toString(),
      company: (map['company'] ?? '').toString(),
      tone: (map['tone'] ?? 'Professional').toString(),
      content: (map['content'] ?? '').toString(),
    );
  }
}
