import 'package:flutter/foundation.dart';

import '../model/cv_analysis_model.dart';
import '../repo/cv_analysis_repository.dart';

class CvAnalysisViewModel extends ChangeNotifier {
  final CvAnalysisRepository _repository;

  CvAnalysisViewModel({CvAnalysisRepository? repository})
      : _repository = repository ?? CvAnalysisRepository();

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  String? _error;
  String? get error => _error;

  CvAnalysisModel? _analysis;
  CvAnalysisModel? get analysis => _analysis;

  Future<void> loadSaved() async {
    _isLoading = true;
    _error = null;
    notifyListeners();
    try {
      _analysis = await _repository.fetchSavedAnalysis();
    } catch (e) {
      _error = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> runAnalysis({
    required String targetRole,
    required List<String> skills,
    required List<String> projects,
  }) async {
    _isLoading = true;
    _error = null;
    notifyListeners();
    try {
      _analysis = await _repository.analyzeCv(
        targetRole: targetRole,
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
