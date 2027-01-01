import 'package:flutter/foundation.dart';

import '../repo/professional_summary_repository.dart';

class ProfessionalSummaryViewModel extends ChangeNotifier {
  final ProfessionalSummaryRepository _repository;

  ProfessionalSummaryViewModel({ProfessionalSummaryRepository? repository})
      : _repository = repository ?? ProfessionalSummaryRepository();

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  String? _error;
  String? get error => _error;

  String? _summary;
  String? get summary => _summary;

  Future<void> loadSaved() async {
    _isLoading = true;
    _error = null;
    notifyListeners();
    try {
      _summary = await _repository.fetchSaved();
    } catch (e) {
      _error = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> generate({
    required String fullName,
    required String targetRole,
    required List<String> skills,
    required List<String> projects,
    required List<String> experience,
  }) async {
    _isLoading = true;
    _error = null;
    notifyListeners();
    try {
      _summary = await _repository.generateAndSave(
        fullName: fullName,
        targetRole: targetRole,
        skills: skills,
        projects: projects,
        experience: experience,
      );
    } catch (e) {
      _error = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
}
