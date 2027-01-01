class ApplicationTrackerItem {
  final String id;
  final String jobTitle;
  final String company;
  final String location;
  final String salary;
  final String status; // 'Saved', 'Applied', 'Screening', 'Interview', 'Offer', 'Rejected'
  final DateTime appliedDate;
  final DateTime? interviewDate;
  final String contactPerson;
  final String notes;

  const ApplicationTrackerItem({
    required this.id,
    required this.jobTitle,
    required this.company,
    this.location = 'Remote / Nepal',
    this.salary = 'Competitive',
    required this.status,
    required this.appliedDate,
    this.interviewDate,
    this.contactPerson = '',
    this.notes = '',
  });

  ApplicationTrackerItem copyWith({
    String? jobTitle,
    String? company,
    String? location,
    String? salary,
    String? status,
    DateTime? appliedDate,
    DateTime? interviewDate,
    String? contactPerson,
    String? notes,
  }) {
    return ApplicationTrackerItem(
      id: id,
      jobTitle: jobTitle ?? this.jobTitle,
      company: company ?? this.company,
      location: location ?? this.location,
      salary: salary ?? this.salary,
      status: status ?? this.status,
      appliedDate: appliedDate ?? this.appliedDate,
      interviewDate: interviewDate ?? this.interviewDate,
      contactPerson: contactPerson ?? this.contactPerson,
      notes: notes ?? this.notes,
    );
  }

  Map<String, dynamic> toMap() => {
    'id': id,
    'jobTitle': jobTitle,
    'company': company,
    'location': location,
    'salary': salary,
    'status': status,
    'appliedDate': appliedDate.toIso8601String(),
    'interviewDate': interviewDate?.toIso8601String(),
    'contactPerson': contactPerson,
    'notes': notes,
  };

  factory ApplicationTrackerItem.fromMap(Map<String, dynamic> map) {
    return ApplicationTrackerItem(
      id: map['id'] ?? '',
      jobTitle: map['jobTitle'] ?? '',
      company: map['company'] ?? '',
      location: map['location'] ?? 'Remote / Nepal',
      salary: map['salary'] ?? 'Competitive',
      status: map['status'] ?? 'Applied',
      appliedDate: DateTime.tryParse(map['appliedDate'] ?? '') ?? DateTime.now(),
      interviewDate: map['interviewDate'] != null ? DateTime.tryParse(map['interviewDate']) : null,
      contactPerson: map['contactPerson'] ?? '',
      notes: map['notes'] ?? '',
    );
  }
}
