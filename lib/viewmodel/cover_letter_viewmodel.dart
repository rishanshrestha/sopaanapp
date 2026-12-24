import 'package:flutter/foundation.dart';

import '../model/cover_letter_model.dart';
import '../repo/cover_letter_repository.dart';

class CoverLetterViewModel extends ChangeNotifier {
  final CoverLetterRepository _repository;

  CoverLetterViewModel({CoverLetterRepository? repository})
      : _repository = repository ?? CoverLetterRepository();

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  String? _error;
  String? get error => _error;

  CoverLetterModel? _coverLetter;
  CoverLetterModel? get coverLetter => _coverLetter;

  Future<void> loadSaved() async {
    _isLoading = true;
    _error = null;
    notifyListeners();
    try {
      _coverLetter = await _repository.fetchSaved();
    } catch (e) {
      _error = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> generate({
    required String fullName,
    required String jobTitle,
    required String company,
    required String tone,
    required List<String> skills,
    required List<String> projects,
  }) async {
    _isLoading = true;
    _error = null;
    notifyListeners();
    try {
      _coverLetter = await _repository.generate(
        fullName: fullName,
        jobTitle: jobTitle,
        company: company,
        tone: tone,
        skills: skills,
        projects: projects,
      );
    } catch (e) {
      _error = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
}
