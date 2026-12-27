import 'package:flutter/foundation.dart';

import '../model/mock_interview_model.dart';
import '../repo/mock_interview_repository.dart';

class MockInterviewViewModel extends ChangeNotifier {
  final MockInterviewRepository _repository;

  MockInterviewViewModel({MockInterviewRepository? repository})
      : _repository = repository ?? MockInterviewRepository();

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  String? _error;
  String? get error => _error;

  List<String> _questions = const [];
  List<String> get questions => _questions;

  MockInterviewEvaluation? _evaluation;
  MockInterviewEvaluation? get evaluation => _evaluation;

  Future<void> loadQuestions({
    required String targetRole,
    required List<String> skills,
  }) async {
    _isLoading = true;
    _error = null;
    notifyListeners();
    try {
      _questions = await _repository.fetchQuestions(
        targetRole: targetRole,
        skills: skills,
      );
    } catch (e) {
      _error = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> submitAnswers({
    required String targetRole,
    required List<Map<String, String>> qaList,
  }) async {
    _isLoading = true;
    _error = null;
    notifyListeners();
    try {
      _evaluation = await _repository.evaluateAndSave(
        targetRole: targetRole,
        qaList: qaList,
      );
    } catch (e) {
      _error = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
}
