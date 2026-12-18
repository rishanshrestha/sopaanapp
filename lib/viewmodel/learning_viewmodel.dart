import 'package:flutter/foundation.dart';

import '../model/learning_course_model.dart';
import '../repo/learning_repository.dart';

class LearningViewModel extends ChangeNotifier {
  final LearningRepository _repository;

  LearningViewModel({LearningRepository? repository})
      : _repository = repository ?? LearningRepository();

  static const List<String> tags = [
    'All',
    'Technical',
    'Tools',
    'Soft Skills',
    'Career',
  ];

  String _selectedTag = 'All';
  String get selectedTag => _selectedTag;

  void selectTag(String tag) {
    if (_selectedTag == tag) return;
    _selectedTag = tag;
    notifyListeners();
  }

  Stream<List<LearningCourse>> watchCourses() => _repository.watchLearningPlans();

  List<LearningCourse> filterCourses(List<LearningCourse> courses) {
    if (_selectedTag == 'All') return courses;
    return courses.where((c) => c.tag == _selectedTag).toList();
  }
}
