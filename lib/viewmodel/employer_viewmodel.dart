import 'package:flutter/foundation.dart';

import '../model/employer_model.dart';
import '../repo/employer_repo.dart';
import '../repo/employer_repo_impl.dart';
import '../view/model/job_model.dart';

class EmployerViewModel extends ChangeNotifier {
  final EmployerRepo _repo;

  EmployerViewModel({EmployerRepo? repo})
      : _repo = repo ?? EmployerRepoImpl();

  bool _isLoading = true;
  bool _isSaving = false;
  bool _isPosting = false;
  EmployerCompanyModel _company = const EmployerCompanyModel();
  String? _errorMessage;
  String? _successMessage;

  bool get isLoading => _isLoading;
  bool get isSaving => _isSaving;
  bool get isPosting => _isPosting;
  bool get isLoggedIn => _repo.isLoggedIn;
  EmployerCompanyModel get company => _company;
  String? get errorMessage => _errorMessage;
  String? get successMessage => _successMessage;

  Stream<List<JobModel>> get postedJobsStream => _repo.streamMyPostedJobs();
  Stream<List<JobApplicantModel>> get applicantsStream => _repo.streamApplicants();

  Future<void> init() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final loaded = await _repo.loadCompanyProfile();
      if (loaded != null) {
        _company = loaded;
      }
    } catch (e) {
      _errorMessage = 'Could not load company profile.';
      debugPrint('EmployerViewModel.init error: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> saveCompanyProfile(EmployerCompanyModel updated) async {
    if (_isSaving) return false;
    _isSaving = true;
    _errorMessage = null;
    _successMessage = null;
    notifyListeners();

    try {
      await _repo.saveCompanyProfile(updated);
      _company = updated;
      _successMessage = 'Company profile saved!';
      return true;
    } catch (e) {
      _errorMessage = e is StateError
          ? e.message
          : 'Could not save company profile.';
      return false;
    } finally {
      _isSaving = false;
      notifyListeners();
    }
  }

  Future<bool> postJob({
    required String title,
    required String location,
    required String type,
    required String experienceLevel,
    required String salaryText,
    required String skillsCsv,
    required String description,
  }) async {
    if (_isPosting) return false;
    if (title.trim().isEmpty || description.trim().isEmpty) {
      _errorMessage = 'Please enter a job title and description.';
      notifyListeners();
      return false;
    }
    if (_company.companyName.trim().isEmpty) {
      _errorMessage = 'Please save your company name in Company Profile first.';
      notifyListeners();
      return false;
    }

    _isPosting = true;
    _errorMessage = null;
    _successMessage = null;
    notifyListeners();

    try {
      final reqs = skillsCsv
          .split(',')
          .map((s) => s.trim())
          .where((s) => s.isNotEmpty)
          .toList();

      await _repo.postJob(
        company: _company,
        title: title,
        location: location,
        type: type,
        experienceLevel: experienceLevel,
        salaryText: salaryText,
        requirements: reqs,
        description: description,
      );
      _successMessage = 'Job posted! It is now live on the Jobs screen.';
      return true;
    } catch (e) {
      _errorMessage = e is StateError ? e.message : 'Could not post job.';
      return false;
    } finally {
      _isPosting = false;
      notifyListeners();
    }
  }

  Future<void> deleteJob(String jobId) => _repo.deletePostedJob(jobId);
}