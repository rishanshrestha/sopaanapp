import 'package:flutter/foundation.dart';
import '../model/build_my_cv_model.dart';
import '../repo/build_my_cv_repo.dart';
import '../repo/build_my_cv_repo_impl.dart';

class CvBuilderViewModel extends ChangeNotifier {
  final CvBuilderRepo _repo;

  CvBuilderViewModel({
    CvBuilderRepo? repo,
    CvBuilderModel? initialCv,
  })  : _repo = repo ?? CvBuilderRepoImpl(),
        _cv = initialCv ?? const CvBuilderModel();

  bool _isLoading = false;
  bool _isSaving = false;
  bool _isLoadingAi = false;
  String? _errorMessage;
  String? _successMessage;
  String? _lastExportedText;
  CvBuilderModel _cv;
  final Map<String, List<String>> _suggestionsBySection = {};

  bool get isLoading => _isLoading;
  bool get isSaving => _isSaving;
  bool get isLoadingAi => _isLoadingAi;
  String? get errorMessage => _errorMessage;
  String? get successMessage => _successMessage;
  String? get lastExportedText => _lastExportedText;
  CvBuilderModel get cv => _cv;
  Map<String, List<String>> get suggestionsBySection =>
      Map.unmodifiable(_suggestionsBySection);

  Future<void> loadInitialCv() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final loaded = await _repo.loadLatestCv();
      if (loaded != null) {
        _cv = loaded;
      }
    } catch (e) {
      _errorMessage = 'Could not load CV data: $e';
      debugPrint(_errorMessage);
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  void updateFromMap(Map<String, dynamic> data) {
    _cv = CvBuilderModel.fromMap({
      ..._cv.toMap(),
      ...data,
    });
    notifyListeners();
  }

  /// Directly compatible with `BuildMyCvScreen.onSave`.
  Future<bool> saveCv(Map<String, dynamic> data) async {
    if (_isSaving) return false;

    _isSaving = true;
    _errorMessage = null;
    _successMessage = null;
    notifyListeners();

    try {
      _cv = CvBuilderModel.fromMap({
        ..._cv.toMap(),
        ...data,
      });
      await _repo.saveCv(_cv);
      _successMessage = 'CV saved successfully!';
      return true;
    } catch (e) {
      _errorMessage = e is StateError
          ? e.message
          : 'Could not save CV. Please try again.';
      debugPrint('CvBuilderViewModel.saveCv error: $e');
      return false;
    } finally {
      _isSaving = false;
      notifyListeners();
    }
  }

  /// Directly compatible with `BuildMyCvScreen.onAiSuggestions`.
  Future<List<String>> fetchAiSuggestions(
      String section, {
        Map<String, dynamic>? draftData,
      }) async {
    _isLoadingAi = true;
    _errorMessage = null;
    notifyListeners();

    try {
      if (draftData != null) {
        _cv = CvBuilderModel.fromMap({
          ..._cv.toMap(),
          ...draftData,
        });
      }
      final tips = await _repo.getAiSuggestions(section: section, cv: _cv);
      _suggestionsBySection[section] = tips;
      return tips;
    } catch (e) {
      debugPrint('CvBuilderViewModel.fetchAiSuggestions error: $e');
      return const [];
    } finally {
      _isLoadingAi = false;
      notifyListeners();
    }
  }

  /// Works with `BuildMyCvScreen.onDownload`.
  Future<String?> downloadCv([Map<String, dynamic>? draftData]) async {
    _errorMessage = null;
    try {
      if (draftData != null) {
        _cv = CvBuilderModel.fromMap({
          ..._cv.toMap(),
          ...draftData,
        });
      }
      await _repo.saveCv(_cv);
      final formatted = await _repo.exportCvText(_cv);
      _lastExportedText = formatted;
      _successMessage = 'CV exported.';
      notifyListeners();
      return formatted;
    } catch (e) {
      _errorMessage = 'Could not export CV: $e';
      debugPrint(_errorMessage);
      notifyListeners();
      return null;
    }
  }
}