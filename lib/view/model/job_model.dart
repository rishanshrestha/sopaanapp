class JobModel {
  final String id;
  final String title;
  final String company;
  final String location;
  final String type;
  final String experienceLevel;
  final double minSalary;
  final double maxSalary;
  final String salaryText;
  final int matchScore;
  final List<String> requirements;
  final String description;
  final bool isSaved;
  final String postedDate;
  final String employerId;

  const JobModel({
    required this.id,
    required this.title,
    this.company = '',
    this.location = 'Nepal',
    this.type = 'Full-time',
    this.experienceLevel = 'Mid level',
    this.minSalary = 0.0,
    this.maxSalary = 0.0,
    this.salaryText = '',
    this.matchScore = 90,
    this.requirements = const [],
    this.description = '',
    this.isSaved = false,
    this.postedDate = 'Just now',
    this.employerId = '',
  });

  factory JobModel.fromMap(Map<String, dynamic> map, {String? id, bool isSaved = false}) {
    List<String> toList(dynamic val) {
      if (val is List) {
        return val.map((e) => e.toString().trim()).where((e) => e.isNotEmpty).toList();
      } else if (val is String && val.isNotEmpty) {
        return val.split(',').map((e) => e.trim()).where((e) => e.isNotEmpty).toList();
      }
      return const [];
    }

    double? toDouble(dynamic v) {
      if (v is num) return v.toDouble();
      if (v is String) return double.tryParse(v.replaceAll(RegExp(r'[^0-9.]'), ''));
      return null;
    }

    final minSal = toDouble(map['minSalary']) ??
        toDouble(map['salary']) ??
        0.0;
    final maxSal = toDouble(map['maxSalary']) ?? minSal;
    final salText = map['salaryText']?.toString() ??
        map['salary']?.toString() ??
        (minSal > 0
            ? '\$${minSal.toStringAsFixed(0)} - \$${maxSal.toStringAsFixed(0)}'
            : 'Competitive');

    return JobModel(
      id: id ?? (map['id'] ?? '').toString(),
      title: (map['title'] ?? 'Opportunity').toString(),
      company: (map['company'] ?? 'Company').toString(),
      location: (map['location'] ?? 'Nepal').toString(),
      type: (map['type'] ?? 'Full-time').toString(),
      experienceLevel: (map['experienceLevel'] ?? map['level'] ?? 'Mid level').toString(),
      minSalary: minSal,
      maxSalary: maxSal,
      salaryText: salText,
      matchScore: (map['matchScore'] is num) ? (map['matchScore'] as num).toInt() : 90,
      requirements: toList(map['requirements'] ?? map['skills']),
      description: (map['description'] ?? '').toString(),
      isSaved: isSaved || (map['isSaved'] == true),
      postedDate: (map['postedDate'] ?? 'Recently').toString(),
      employerId: (map['employerId'] ?? '').toString(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'company': company,
      'location': location,
      'type': type,
      'experienceLevel': experienceLevel,
      'minSalary': minSalary,
      'maxSalary': maxSalary,
      'salaryText': salaryText,
      'matchScore': matchScore,
      'requirements': requirements,
      'description': description,
      'isSaved': isSaved,
      'postedDate': postedDate,
      'employerId': employerId,
    };
  }

  JobModel copyWith({
    String? id,
    String? title,
    String? company,
    String? location,
    String? type,
    String? experienceLevel,
    double? minSalary,
    double? maxSalary,
    String? salaryText,
    int? matchScore,
    List<String>? requirements,
    String? description,
    bool? isSaved,
    String? postedDate,
  }) {
    return JobModel(
      id: id ?? this.id,
      title: title ?? this.title,
      company: company ?? this.company,
      location: location ?? this.location,
      type: type ?? this.type,
      experienceLevel: experienceLevel ?? this.experienceLevel,
      minSalary: minSalary ?? this.minSalary,
      maxSalary: maxSalary ?? this.maxSalary,
      salaryText: salaryText ?? this.salaryText,
      matchScore: matchScore ?? this.matchScore,
      requirements: requirements ?? this.requirements,
      description: description ?? this.description,
      isSaved: isSaved ?? this.isSaved,
      postedDate: postedDate ?? this.postedDate,
    );
  }
}

class InternshipModel {
  final String id;
  final String title;
  final String company;
  final String duration;
  final String location;
  final String stipend;

  const InternshipModel({
    required this.id,
    required this.title,
    this.company = '',
    this.duration = '3 Months',
    this.location = 'Nepal',
    this.stipend = '',
  });

  factory InternshipModel.fromMap(Map<String, dynamic> map, {String? id}) {
    return InternshipModel(
      id: id ?? (map['id'] ?? '').toString(),
      title: (map['title'] ?? 'Internship').toString(),
      company: (map['company'] ?? 'Organization').toString(),
      duration: (map['duration'] ?? '3 Months').toString(),
      location: (map['location'] ?? 'Nepal').toString(),
      stipend: (map['stipend'] ?? '').toString(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'company': company,
      'duration': duration,
      'location': location,
      'stipend': stipend,
    };
  }
}
