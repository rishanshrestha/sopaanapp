import '../model/employer_model.dart';
import '../view/model/job_model.dart';

abstract class EmployerRepo {
  bool get isLoggedIn;

  Future<EmployerCompanyModel?> loadCompanyProfile();

  Future<void> saveCompanyProfile(EmployerCompanyModel profile);

  Future<void> postJob({
    required EmployerCompanyModel company,
    required String title,
    required String location,
    required String type,
    required String experienceLevel,
    required String salaryText,
    required List<String> requirements,
    required String description,
  });

  Future<void> deletePostedJob(String jobId);

  Stream<List<JobModel>> streamMyPostedJobs();

  Stream<List<JobApplicantModel>> streamApplicants();
}