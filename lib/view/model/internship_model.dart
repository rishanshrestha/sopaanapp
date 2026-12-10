class Internship {
  final String id;
  final String title;
  final String organization;
  final String location;
  final String duration;
  final String stipend;
  final String description;
  final String requirements;
  final List<String> skills;

  final int? matchScore;

  const Internship({
    required this.id,
    required this.title,
    required this.organization,
    required this.location,
    required this.duration,
    required this.stipend,
    required this.description,
    required this.requirements,
    required this.skills,
    this.matchScore,
  });

  factory Internship.fromMap(String id, Map<String, dynamic> map) {
    var org = _text(map['organization'], '');
    if (org.isEmpty) org = _text(map['company'], '');
    return Internship(
      id: id,
      title: _text(map['title'], 'Internship Opportunity'),
      organization: org,
      location: _text(map['location'], 'Nepal'),
      duration: _text(map['duration'], 'Flexible'),
      stipend: _text(map['stipend'], 'Competitive'),
      description: _text(map['description'], ''),
      requirements: _text(map['requirements'], ''),
      skills: listFrom(map['skills']),
    );
  }

  Internship withMatch(int? score) {
    return Internship(
      id: id,
      title: title,
      organization: organization,
      location: location,
      duration: duration,
      stipend: stipend,
      description: description,
      requirements: requirements,
      skills: skills,
      matchScore: score,
    );
  }

  Map<String, dynamic> toCardMap() => {
    'id': id,
    'title': title,
    'organization': organization,
    'location': location,
    'duration': duration,
    'stipend': stipend,
    'description': description,
    'requirements': requirements,
    'skills': skills,
    'matchScore': matchScore,
  };

  static List<String> listFrom(dynamic raw) {
    if (raw is List) {
      return raw
          .map((e) => e.toString().trim())
          .where((s) => s.isNotEmpty)
          .toList();
    }
    if (raw is String && raw.trim().isNotEmpty) {
      return raw
          .split(',')
          .map((s) => s.trim())
          .where((s) => s.isNotEmpty)
          .toList();
    }
    return [];
  }

  static String _text(dynamic v, String fallback) {
    final s = (v ?? '').toString().trim();
    return s.isEmpty ? fallback : s;
  }
}