import '../model/employer_model.dart';
import '../view/model/job_model.dart';

abstract class EmployerRepo {
  bool get isLoggedIn;

  Future<void> syncEmployerUser({String? displayName});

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
    required DateTime validFrom,
    required DateTime expiresAt,
  });

  Future<void> deletePostedJob(String jobId);

  Stream<List<JobModel>> streamMyPostedJobs();

  Stream<List<JobApplicantModel>> streamApplicantsForJob(String jobId);

  Future<Map<String, dynamic>?> fetchApplicantProfile(String applicantId);
}