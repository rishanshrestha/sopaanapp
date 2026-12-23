import 'package:flutter/foundation.dart';

import '../model/build_my_cv_model.dart';
import '../model/job_cv_improvement_model.dart';
import '../repo/job_cv_improvement_repo.dart';
import '../repo/job_cv_improvement_repo_impl.dart';
import '../view/model/job_model.dart';

class JobCvImprovementViewModel extends ChangeNotifier {
  final JobCvImprovementRepo _repo;
  final JobModel job;

  JobCvImprovementViewModel({
    required this.job,
    JobCvImprovementRepo? repo,
  }) : _repo = repo ?? JobCvImprovementRepoImpl();

  bool _isLoading = true;
  bool _isSaving = false;
  int _matchScore = 0;
  CvBuilderModel _cv = const CvBuilderModel();
  List<CvImprovementSuggestion> _suggestions = [];
  String? _errorMessage;
  String? _successMessage;

  bool get isLoading => _isLoading;
  bool get isSaving => _isSaving;
  int get matchScore => _matchScore;
  CvBuilderModel get cv => _cv;
  List<CvImprovementSuggestion> get suggestions =>
      List.unmodifiable(_suggestions);
  String? get errorMessage => _errorMessage;
  String? get successMessage => _successMessage;

  int get pendingCount => _suggestions.where((s) => !s.isApplied).length;

  Future<void> init() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _cv = await _repo.loadCurrentCv();
      final result = await _repo.analyzeForJob(cv: _cv, job: job);
      _matchScore = result.matchScore;
      _suggestions = result.suggestions;
    } catch (e) {
      _errorMessage = 'Could not analyze CV for this job.';
      debugPrint('JobCvImprovementViewModel.init error: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Applies one AI suggestion into the local CV draft.
  void applySuggestion(String suggestionId) {
    final idx = _suggestions.indexWhere((s) => s.id == suggestionId);
    if (idx == -1 || _suggestions[idx].isApplied) return;

    final s = _suggestions[idx];
    _applyValue(s.section, s.valueToAdd);
    _suggestions[idx] = s.copyWith(isApplied: true);
    _recomputeMatchScore();
    notifyListeners();
  }

  /// Automatically applies all remaining AI suggestions.
  void applyAllSuggestions() {
    for (int i = 0; i < _suggestions.length; i++) {
      final s = _suggestions[i];
      if (!s.isApplied) {
        _applyValue(s.section, s.valueToAdd);
        _suggestions[i] = s.copyWith(isApplied: true);
      }
    }
    _recomputeMatchScore();
    notifyListeners();
  }

  /// Manually add an entry to any CV section.
  void addManualEntry({
    required CvImprovementSection section,
    required String value,
  }) {
    final clean = value.trim();
    if (clean.isEmpty) return;
    _applyValue(section, clean);
    _recomputeMatchScore();
    notifyListeners();
  }

  /// Manually remove an entry from a list section.
  void removeEntry({
    required CvImprovementSection section,
    required String value,
  }) {
    switch (section) {
      case CvImprovementSection.skills:
        _cv = _cv.copyWith(
          skills: _cv.skills.where((e) => e != value).toList(),
        );
        break;
      case CvImprovementSection.projects:
        _cv = _cv.copyWith(
          projectItems: _cv.projectItems.where((e) => e != value).toList(),
        );
        break;
      case CvImprovementSection.experience:
        _cv = _cv.copyWith(
          experienceItems:
          _cv.experienceItems.where((e) => e != value).toList(),
        );
        break;
      case CvImprovementSection.certifications:
        _cv = _cv.copyWith(
          certificationItems:
          _cv.certificationItems.where((e) => e != value).toList(),
        );
        break;
      case CvImprovementSection.targetRole:
        break;
    }
    _recomputeMatchScore();
    notifyListeners();
  }

  void _applyValue(CvImprovementSection section, String value) {
    final clean = value.trim();
    if (clean.isEmpty) return;

    switch (section) {
      case CvImprovementSection.targetRole:
        _cv = _cv.copyWith(targetRole: clean);
        break;
      case CvImprovementSection.skills:
        if (!_cv.skills.any((s) => s.toLowerCase() == clean.toLowerCase())) {
          _cv = _cv.copyWith(skills: [..._cv.skills, clean]);
        }
        break;
      case CvImprovementSection.projects:
        if (!_cv.projectItems.contains(clean)) {
          _cv = _cv.copyWith(projectItems: [..._cv.projectItems, clean]);
        }
        break;
      case CvImprovementSection.experience:
        if (!_cv.experienceItems.contains(clean)) {
          _cv = _cv.copyWith(experienceItems: [..._cv.experienceItems, clean]);
        }
        break;
      case CvImprovementSection.certifications:
        if (!_cv.certificationItems.contains(clean)) {
          _cv = _cv.copyWith(
              certificationItems: [..._cv.certificationItems, clean]);
        }
        break;
    }
  }

  void _recomputeMatchScore() {
    if (job.requirements.isEmpty) return;
    final cvSkills = _cv.skills.map((s) => s.toLowerCase().trim()).toSet();
    final matched = job.requirements
        .where((r) => cvSkills.any((s) => s == r.toLowerCase().trim() || s.contains(r.toLowerCase().trim())))
        .length;
    _matchScore = ((matched / job.requirements.length) * 100).round().clamp(15, 100);
  }

  /// Updates the user's main CV in Firestore after user consent.
  Future<bool> updateMainCv() async {
    if (_isSaving) return false;
    _isSaving = true;
    _errorMessage = null;
    _successMessage = null;
    notifyListeners();

    try {
      await _repo.updateMainCv(_cv);
      _successMessage = 'Main CV updated for ${job.title}!';
      return true;
    } catch (e) {
      _errorMessage = e is StateError
          ? e.message
          : 'Could not update main CV. Please try again.';
      return false;
    } finally {
      _isSaving = false;
      notifyListeners();
    }
  }
}