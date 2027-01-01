import 'package:flutter/foundation.dart';
import '../model/application_timeline_model.dart';

class ApplicationTimelineViewModel extends ChangeNotifier {
  List<JobApplication> _applications = [
    JobApplication(
      id: '1',
      jobTitle: 'Senior Flutter Developer',
      company: 'TechCorp Nepal',
      status: 'Interview Scheduled',
      appliedDate: DateTime.now().subtract(const Duration(days: 7)),
      interviewDate: DateTime.now().add(const Duration(days: 2)),
      events: [
        TimelineEvent(
          id: 'e1',
          title: 'Application Submitted',
          description: 'Submitted resume and portfolio for Senior Flutter Developer position.',
          date: DateTime.now().subtract(const Duration(days: 7)),
          status: 'Applied',
        ),
        TimelineEvent(
          id: 'e2',
          title: 'Resume Reviewed & Shortlisted',
          description: 'Recruiter reviewed application and moved candidate to technical screening.',
          date: DateTime.now().subtract(const Duration(days: 4)),
          status: 'Screening',
        ),
        TimelineEvent(
          id: 'e3',
          title: 'Interview Scheduled',
          description: 'Technical interview scheduled with Engineering Lead.',
          date: DateTime.now().subtract(const Duration(days: 1)),
          status: 'Interview Scheduled',
        ),
      ],
      notes: 'Prepare system design architecture and state management talking points.',
    ),
    JobApplication(
      id: '2',
      jobTitle: 'Backend Python Engineer',
      company: 'CloudScale AI',
      status: 'Applied',
      appliedDate: DateTime.now().subtract(const Duration(days: 3)),
      events: [
        TimelineEvent(
          id: 'e4',
          title: 'Application Submitted',
          description: 'Applied via Sopaan job portal with AI-tailored CV.',
          date: DateTime.now().subtract(const Duration(days: 3)),
          status: 'Applied',
        ),
      ],
      notes: 'Waiting for recruiter initial screening feedback.',
    ),
    JobApplication(
      id: '3',
      jobTitle: 'Full Stack Engineer',
      company: 'Himalayan Digital',
      status: 'Offer',
      appliedDate: DateTime.now().subtract(const Duration(days: 14)),
      interviewDate: DateTime.now().subtract(const Duration(days: 5)),
      events: [
        TimelineEvent(
          id: 'e5',
          title: 'Application Submitted',
          description: 'Application sent.',
          date: DateTime.now().subtract(const Duration(days: 14)),
          status: 'Applied',
        ),
        TimelineEvent(
          id: 'e6',
          title: 'Technical Interview',
          description: 'Completed live coding and system design round.',
          date: DateTime.now().subtract(const Duration(days: 5)),
          status: 'Interview Scheduled',
        ),
        TimelineEvent(
          id: 'e7',
          title: 'Offer Received',
          description: 'Received official offer letter with competitive package.',
          date: DateTime.now().subtract(const Duration(days: 1)),
          status: 'Offer',
        ),
      ],
      notes: 'Reviewing offer letter and benefits.',
    ),
  ];

  List<JobApplication> get applications => _applications;

  void updateStatus(String appId, String newStatus, {String? notes}) {
    final index = _applications.indexWhere((app) => app.id == appId);
    if (index != -1) {
      final app = _applications[index];
      final now = DateTime.now();
      final newEvent = TimelineEvent(
        id: 'ev_${now.millisecondsSinceEpoch}',
        title: 'Status Updated: $newStatus',
        description: notes != null && notes.isNotEmpty ? notes : 'Application status changed to $newStatus.',
        date: now,
        status: newStatus,
      );

      final updatedEvents = [newEvent, ...app.events];

      _applications[index] = app.copyWith(
        status: newStatus,
        events: updatedEvents,
      );
      notifyListeners();
    }
  }

  void recordInterviewDate(String appId, DateTime interviewDate) {
    final index = _applications.indexWhere((app) => app.id == appId);
    if (index != -1) {
      final app = _applications[index];
      final now = DateTime.now();
      final formattedDate = '${interviewDate.year}-${interviewDate.month.toString().padLeft(2, '0')}-${interviewDate.day.toString().padLeft(2, '0')}';
      final newEvent = TimelineEvent(
        id: 'ev_${now.millisecondsSinceEpoch}',
        title: 'Interview Scheduled',
        description: 'Interview scheduled for $formattedDate',
        date: now,
        status: 'Interview Scheduled',
      );

      final updatedEvents = [newEvent, ...app.events];

      _applications[index] = app.copyWith(
        status: 'Interview Scheduled',
        interviewDate: interviewDate,
        events: updatedEvents,
      );
      notifyListeners();
    }
  }

  void addApplication(JobApplication app) {
    _applications.insert(0, app);
    notifyListeners();
  }
}
