import '../model/build_my_cv_model.dart';
import '../model/job_cv_improvement_model.dart';
import '../view/model/job_model.dart';

abstract class JobCvImprovementRepo {
  Future<CvBuilderModel> loadCurrentCv();

  Future<JobCvAnalysis> analyzeForJob({
    required CvBuilderModel cv,
    required JobModel job,
  });

  /// Updates both `user_cvs/{uid}` and the main profile `users/{uid}`
  /// so "My CV" and "Build My CV" both reflect the updated CV.
  Future<void> updateMainCv(CvBuilderModel cv);
}