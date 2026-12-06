import 'package:flutter/foundation.dart';
import '../model/career_roadmap_model.dart';
import '../repo/career_roadmap_repo.dart';

class CareerRoadmapViewModel extends ChangeNotifier {
  final List<String> skills;
  final List<String> projects;
  final String targetRole;
  final CareerRoadmapRepo _repo;

  bool _isLoading = true;
  CareerRoadmapModel? _roadmap;

  bool get isLoading => _isLoading;
  CareerRoadmapModel? get roadmap => _roadmap;

  CareerRoadmapViewModel({
    required this.skills,
    required this.projects,
    required this.targetRole,
    CareerRoadmapRepo? repo,
  }) : _repo = repo ?? CareerRoadmapRepo();

  Future<void> loadRoadmap() async {
    _isLoading = true;
    notifyListeners();

    _roadmap = await _repo.getCareerRoadmap(
      skills: skills,
      projects: projects,
      targetRole: targetRole,
    );

    _isLoading = false;
    notifyListeners();
  }

  void toggleStep(int index) {
    final current = _roadmap;
    if (current == null || index < 0 || index >= current.steps.length) return;

    final updatedSteps = List<RoadmapStep>.from(current.steps);
    updatedSteps[index] =
        updatedSteps[index].copyWith(isCompleted: !updatedSteps[index].isCompleted);

    _roadmap = CareerRoadmapModel(
      targetRole: current.targetRole,
      readinessScore: current.readinessScore,
      readinessLevel: current.readinessLevel,
      steps: updatedSteps,
    );
    notifyListeners();
    _repo.saveRoadmapToFirebase(_roadmap!);
  }
}
