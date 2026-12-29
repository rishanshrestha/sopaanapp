class EmployerCompanyModel {
  final String employerId;
  final String companyName;
  final String industry;
  final String location;
  final String website;
  final String email;
  final String description;

  const EmployerCompanyModel({
    this.employerId = '',
    this.companyName = '',
    this.industry = '',
    this.location = '',
    this.website = '',
    this.email = '',
    this.description = '',
  });

  factory EmployerCompanyModel.fromMap(Map<String, dynamic> map, {String? id}) {
    return EmployerCompanyModel(
      employerId: id ?? (map['employerId'] ?? '').toString(),
      companyName: (map['companyName'] ?? '').toString(),
      industry: (map['industry'] ?? '').toString(),
      location: (map['location'] ?? '').toString(),
      website: (map['website'] ?? '').toString(),
      email: (map['email'] ?? '').toString(),
      description: (map['description'] ?? '').toString(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'employerId': employerId,
      'companyName': companyName,
      'industry': industry,
      'location': location,
      'website': website,
      'email': email,
      'description': description,
      'updatedAt': DateTime.now().toIso8601String(),
    };
  }
}

class JobApplicantModel {
  final String id;
  final String jobId;
  final String jobTitle;
  final String applicantId;
  final String applicantName;
  final String applicantEmail;
  final List<String> applicantSkills;
  final String status;
  final String appliedAt;

  const JobApplicantModel({
    required this.id,
    required this.jobId,
    required this.jobTitle,
    required this.applicantId,
    required this.applicantName,
    required this.applicantEmail,
    this.applicantSkills = const [],
    this.status = 'Submitted',
    this.appliedAt = '',
  });

  factory JobApplicantModel.fromMap(Map<String, dynamic> map, {required String id}) {
    final rawSkills = map['applicantSkills'];
    final skills = rawSkills is List
        ? rawSkills.map((e) => e.toString().trim()).where((s) => s.isNotEmpty).toList()
        : <String>[];

    return JobApplicantModel(
      id: id,
      jobId: (map['jobId'] ?? '').toString(),
      jobTitle: (map['jobTitle'] ?? 'Job').toString(),
      applicantId: (map['applicantId'] ?? '').toString(),
      applicantName: (map['applicantName'] ?? 'Applicant').toString(),
      applicantEmail: (map['applicantEmail'] ?? '').toString(),
      applicantSkills: skills,
      status: (map['status'] ?? 'Submitted').toString(),
      appliedAt: (map['appliedAt'] ?? '').toString(),
    );
  }
}