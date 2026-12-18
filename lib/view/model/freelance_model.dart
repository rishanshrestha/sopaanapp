enum ApplyResult { submitted, alreadyApplied, notLoggedIn, failed }

class FreelanceProject {
  final String id;
  final String title;
  final String budget;
  final String duration;
  final String description;
  final List<String> skills;


  final int? matchScore;

  const FreelanceProject({
    required this.id,
    required this.title,
    required this.budget,
    required this.duration,
    required this.description,
    required this.skills,
    this.matchScore,
  });

  /// Builds a project from one Firestore document in `freelance_projects`.
  factory FreelanceProject.fromMap(String id, Map<String, dynamic> map) {
    return FreelanceProject(
      id: id,
      title: _text(map['title'], 'Freelance Project'),
      budget: _text(map['budget'] ?? map['location'], 'Negotiable'),
      duration: _text(map['duration'], ''),
      description: _text(map['description'], ''),
      skills: listFrom(map['skills']),
    );
  }

  /// Same project with a different match score.
  FreelanceProject withMatch(int? score) {
    return FreelanceProject(
      id: id,
      title: title,
      budget: budget,
      duration: duration,
      description: description,
      skills: skills,
      matchScore: score,
    );
  }

  /// The plain map the Freelance screen (frontend) reads for each card.
  /// [applied] is true when the signed-in user already sent a proposal.
  Map<String, dynamic> toCardMap({bool applied = false}) => {
    'id': id,
    'title': title,
    'budget': budget,
    'duration': duration,
    'description': description,
    'skills': skills,
    'matchScore': matchScore,
    'applied': applied,
  };

  /// Turns a Firestore value into a clean list of strings.
  /// Accepts a List or a comma-separated String.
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