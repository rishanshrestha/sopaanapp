import 'package:flutter/foundation.dart';
import '../model/career_recommendation_model.dart';
import '../repo/career_recommendation_repo.dart';

class CareerRecommendationViewModel extends ChangeNotifier {
  final List<String> skills;
  final List<String> projects;
  final String targetRole;
  final CareerRecommendationRepo _repo;

  bool _isLoading = false;
  List<CareerRecommendation> _recommendations = [];

  bool get isLoading => _isLoading;
  List<CareerRecommendation> get recommendations => _recommendations;

  CareerRecommendationViewModel({
    required this.skills,
    required this.projects,
    this.targetRole = '',
    CareerRecommendationRepo? repo,
  }) : _repo = repo ?? CareerRecommendationRepo();

  Future<void> loadRecommendations() async {
    _isLoading = true;
    notifyListeners();

    _recommendations = await _repo.getCareerRecommendations(
      skills: skills,
      projects: projects,
      targetRole: targetRole,
    );

    _isLoading = false;
    notifyListeners();
  }
}
