class CvBuilderModel {
  final String fullName;
  final String email;
  final String phone;
  final String location;
  final String linkedin;
  final String github;
  final String targetRole;
  final String professionalSummary;
  final List<String> skills;
  final List<String> educationItems;
  final List<String> projectItems;
  final List<String> experienceItems;
  final List<String> certificationItems;

  const CvBuilderModel({
    this.fullName = '',
    this.email = '',
    this.phone = '',
    this.location = '',
    this.linkedin = '',
    this.github = '',
    this.targetRole = '',
    this.professionalSummary = '',
    this.skills = const [],
    this.educationItems = const [],
    this.projectItems = const [],
    this.experienceItems = const [],
    this.certificationItems = const [],
  });

  factory CvBuilderModel.fromMap(Map<String, dynamic> map) {
    List<String> parseList(dynamic raw, {Pattern sep = '\n'}) {
      if (raw is List) {
        return raw
            .map((e) => e.toString().trim())
            .where((s) => s.isNotEmpty)
            .toList();
      }
      if (raw is String && raw.trim().isNotEmpty) {
        return raw
            .split(sep)
            .map((s) => s.trim())
            .where((s) => s.isNotEmpty)
            .toList();
      }
      return const [];
    }

    String pickStr(List<String> keys) {
      for (final k in keys) {
        final v = map[k];
        if (v != null && v.toString().trim().isNotEmpty) {
          return v.toString().trim();
        }
      }
      return '';
    }

    var education = parseList(map['educationItems']);
    if (education.isEmpty) {
      education = parseList(map['education']);
    }

    return CvBuilderModel(
      fullName: pickStr(['fullName', 'displayName', 'userName', 'name']),
      email: pickStr(['email', 'userEmail']),
      phone: pickStr(['phone']),
      location: pickStr(['location', 'city']),
      linkedin: pickStr(['linkedin']),
      github: pickStr(['github']),
      targetRole: pickStr(['targetRole', 'careerRole', 'role']),
      professionalSummary: pickStr(['professionalSummary', 'summary', 'profileSummary']),
      skills: parseList(map['skillList'] ?? map['skills'], sep: RegExp(r'[,\n]')),
      educationItems: education,
      projectItems: parseList(map['projectItems'] ?? map['projects']),
      experienceItems: parseList(map['experienceItems'] ?? map['experience']),
      certificationItems:
      parseList(map['certificationItems'] ?? map['certifications']),
    );
  }

  /// Matches the map shape produced by BuildMyCvScreen._data().
  Map<String, dynamic> toMap() {
    return {
      'fullName': fullName,
      'email': email,
      'phone': phone,
      'location': location,
      'linkedin': linkedin,
      'github': github,
      'targetRole': targetRole,
      'professionalSummary': professionalSummary,
      'skills': skills,
      'educationItems': educationItems,
      'projectItems': projectItems,
      'experienceItems': experienceItems,
      'certificationItems': certificationItems,
    };
  }

  /// Matches the Firestore `user_cvs` and `users/{uid}.lastCv` schema
  /// used in convert_to_cv.dart and the Python admin console.
  Map<String, dynamic> toFirestoreMap({required String uid}) {
    final now = DateTime.now().toIso8601String();
    return {
      'fullName': fullName,
      'email': email,
      'phone': phone,
      'location': location,
      'linkedin': linkedin,
      'github': github,
      'targetRole': targetRole,
      'professionalSummary': professionalSummary,
      'skillList': skills,
      'educationItems': educationItems,
      'projectItems': projectItems,
      'experienceItems': experienceItems,
      'certificationItems': certificationItems,
      // Flat compatibility fields for admin panel / legacy readers
      'userId': uid,
      'userEmail': email,
      'userName': fullName,
      'skills': skills.join(', '),
      'degree': educationItems.isEmpty ? '' : educationItems.first,
      'projectTitle': projectItems.isEmpty ? '' : projectItems.first,
      'experienceRole': experienceItems.isEmpty ? '' : experienceItems.first,
      'certName': certificationItems.isEmpty ? '' : certificationItems.first,
      'status': 'Active',
      'updatedAt': now,
    };
  }

  CvBuilderModel copyWith({
    String? fullName,
    String? email,
    String? phone,
    String? location,
    String? linkedin,
    String? github,
    String? targetRole,
    String? professionalSummary,
    List<String>? skills,
    List<String>? educationItems,
    List<String>? projectItems,
    List<String>? experienceItems,
    List<String>? certificationItems,
  }) {
    return CvBuilderModel(
      fullName: fullName ?? this.fullName,
      email: email ?? this.email,
      phone: phone ?? this.phone,
      location: location ?? this.location,
      linkedin: linkedin ?? this.linkedin,
      github: github ?? this.github,
      targetRole: targetRole ?? this.targetRole,
      professionalSummary: professionalSummary ?? this.professionalSummary,
      skills: skills ?? this.skills,
      educationItems: educationItems ?? this.educationItems,
      projectItems: projectItems ?? this.projectItems,
      experienceItems: experienceItems ?? this.experienceItems,
      certificationItems: certificationItems ?? this.certificationItems,
    );
  }

  /// Generates clean, ATS-friendly plain text for download/copy/export.
  String toFormattedText() {
    final buf = StringBuffer();
    buf.writeln(fullName.isNotEmpty ? fullName : 'Unnamed Candidate');
    if (targetRole.isNotEmpty) buf.writeln(targetRole);

    final contact = [
      if (email.isNotEmpty) email,
      if (phone.isNotEmpty) phone,
      if (location.isNotEmpty) location,
    ].join(' | ');
    if (contact.isNotEmpty) buf.writeln(contact);

    final links = [
      if (linkedin.isNotEmpty) 'LinkedIn: $linkedin',
      if (github.isNotEmpty) 'GitHub: $github',
    ].join(' | ');
    if (links.isNotEmpty) buf.writeln(links);

    if (professionalSummary.isNotEmpty) {
      buf.writeln('\nPROFESSIONAL SUMMARY');
      buf.writeln('--------------------');
      buf.writeln(professionalSummary);
    }

    void writeSection(String title, List<String> items) {
      if (items.isEmpty) return;
      buf.writeln('\n$title');
      buf.writeln('-' * title.length);
      for (final item in items) {
        buf.writeln('• $item');
      }
    }

    if (skills.isNotEmpty) {
      buf.writeln('\nSKILLS');
      buf.writeln('------');
      buf.writeln(skills.join(', '));
    }

    writeSection('EDUCATION', educationItems);
    writeSection('EXPERIENCE', experienceItems);
    writeSection('PROJECTS', projectItems);
    writeSection('CERTIFICATIONS', certificationItems);

    return buf.toString().trim();
  }
}