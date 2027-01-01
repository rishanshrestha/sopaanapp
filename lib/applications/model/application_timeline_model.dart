class TimelineEvent {
  final String id;
  final String title;
  final String description;
  final DateTime date;
  final String status;

  const TimelineEvent({
    required this.id,
    required this.title,
    required this.description,
    required this.date,
    required this.status,
  });

  Map<String, dynamic> toMap() => {
    'id': id,
    'title': title,
    'description': description,
    'date': date.toIso8601String(),
    'status': status,
  };

  factory TimelineEvent.fromMap(Map<String, dynamic> map) {
    return TimelineEvent(
      id: map['id'] ?? '',
      title: map['title'] ?? '',
      description: map['description'] ?? '',
      date: DateTime.tryParse(map['date'] ?? '') ?? DateTime.now(),
      status: map['status'] ?? 'Applied',
    );
  }
}

class JobApplication {
  final String id;
  final String jobTitle;
  final String company;
  final String status; // 'Applied', 'Screening', 'Interview Scheduled', 'Offer', 'Rejected'
  final DateTime appliedDate;
  final DateTime? interviewDate;
  final List<TimelineEvent> events;
  final String notes;

  const JobApplication({
    required this.id,
    required this.jobTitle,
    required this.company,
    required this.status,
    required this.appliedDate,
    this.interviewDate,
    this.events = const [],
    this.notes = '',
  });

  JobApplication copyWith({
    String? status,
    DateTime? interviewDate,
    List<TimelineEvent>? events,
    String? notes,
  }) {
    return JobApplication(
      id: id,
      jobTitle: jobTitle,
      company: company,
      status: status ?? this.status,
      appliedDate: appliedDate,
      interviewDate: interviewDate ?? this.interviewDate,
      events: events ?? this.events,
      notes: notes ?? this.notes,
    );
  }

  Map<String, dynamic> toMap() => {
    'id': id,
    'jobTitle': jobTitle,
    'company': company,
    'status': status,
    'appliedDate': appliedDate.toIso8601String(),
    'interviewDate': interviewDate?.toIso8601String(),
    'events': events.map((e) => e.toMap()).toList(),
    'notes': notes,
  };

  factory JobApplication.fromMap(Map<String, dynamic> map) {
    final rawEvents = map['events'] as List? ?? [];
    return JobApplication(
      id: map['id'] ?? '',
      jobTitle: map['jobTitle'] ?? '',
      company: map['company'] ?? '',
      status: map['status'] ?? 'Applied',
      appliedDate: DateTime.tryParse(map['appliedDate'] ?? '') ?? DateTime.now(),
      interviewDate: map['interviewDate'] != null ? DateTime.tryParse(map['interviewDate']) : null,
      events: rawEvents.map((e) => TimelineEvent.fromMap(e as Map<String, dynamic>)).toList(),
      notes: map['notes'] ?? '',
    );
  }
}
