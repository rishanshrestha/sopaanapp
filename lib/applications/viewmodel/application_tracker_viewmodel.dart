import 'package:flutter/foundation.dart';
import '../model/application_tracker_model.dart';

class ApplicationTrackerViewModel extends ChangeNotifier {
  List<ApplicationTrackerItem> _items = [
    ApplicationTrackerItem(
      id: '1',
      jobTitle: 'Senior Flutter Developer',
      company: 'TechCorp Nepal',
      location: 'Kathmandu, Nepal',
      salary: '\$2,500 / mo',
      status: 'Interview',
      appliedDate: DateTime.now().subtract(const Duration(days: 7)),
      interviewDate: DateTime.now().add(const Duration(days: 2)),
      contactPerson: 'Recruiter: Sarah Johnson',
      notes: 'Prepare system design and Flutter state management talking points.',
    ),
    ApplicationTrackerItem(
      id: '2',
      jobTitle: 'Backend Python Engineer',
      company: 'CloudScale AI',
      location: 'Remote',
      salary: '\$3,000 / mo',
      status: 'Applied',
      appliedDate: DateTime.now().subtract(const Duration(days: 3)),
      contactPerson: 'HR: David Smith',
      notes: 'Submitted via Sopaan portal with AI resume.',
    ),
    ApplicationTrackerItem(
      id: '3',
      jobTitle: 'Full Stack Engineer',
      company: 'Himalayan Digital',
      location: 'Lalitpur, Nepal',
      salary: '\$2,000 / mo',
      status: 'Offer',
      appliedDate: DateTime.now().subtract(const Duration(days: 14)),
      interviewDate: DateTime.now().subtract(const Duration(days: 5)),
      contactPerson: 'CTO: Rajesh Sharma',
      notes: 'Received official offer letter. Reviewing contract.',
    ),
    ApplicationTrackerItem(
      id: '4',
      jobTitle: 'UI/UX Product Designer',
      company: 'Creative Works',
      location: 'Remote',
      salary: '\$1,800 / mo',
      status: 'Saved',
      appliedDate: DateTime.now(),
      notes: 'Need to tailor portfolio and apply before Friday.',
    ),
  ];

  List<ApplicationTrackerItem> get items => _items;

  void addApplication(ApplicationTrackerItem item) {
    _items.insert(0, item);
    notifyListeners();
  }

  void updateStatus(String id, String newStatus) {
    final index = _items.indexWhere((item) => item.id == id);
    if (index != -1) {
      _items[index] = _items[index].copyWith(status: newStatus);
      notifyListeners();
    }
  }

  void updateApplication(ApplicationTrackerItem updatedItem) {
    final index = _items.indexWhere((item) => item.id == updatedItem.id);
    if (index != -1) {
      _items[index] = updatedItem;
      notifyListeners();
    }
  }

  void deleteApplication(String id) {
    _items.removeWhere((item) => item.id == id);
    notifyListeners();
  }
}
