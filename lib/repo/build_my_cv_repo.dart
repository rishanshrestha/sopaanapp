import '../model/build_my_cv_model.dart';

abstract class CvBuilderRepo {
  bool get isLoggedIn;

  /// Loads the latest saved CV (`users/{uid}.lastCv` or `user_cvs/{uid}`)
  /// and falls back to the user's profile doc (`users/{uid}`).
  Future<CvBuilderModel?> loadLatestCv();

  /// Saves the CV without overwriting the user's profile fields.
  Future<void> saveCv(CvBuilderModel cv);

  /// Fetches AI-assisted suggestions for a given tab section:
  /// 'Personal Info', 'Education', 'Skills', 'Projects',
  /// 'Experience', or 'Certifications'.
  Future<List<String>> getAiSuggestions({
    required String section,
    required CvBuilderModel cv,
  });

  /// Formats the CV for download/export and records export timestamp if signed in.
  Future<String> exportCvText(CvBuilderModel cv);
}