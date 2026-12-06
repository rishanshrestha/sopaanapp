import 'package:flutter/foundation.dart';
import '../model/skills_analysis_model.dart';
import '../repo/skills_analysis_repo.dart';

class AnalyseSkillsViewModel extends ChangeNotifier {
  final List<String> projects;
  final List<String> skills;
  final String targetRole;
  final SkillsAnalysisRepo _repo;

  bool _isAnalyzing = true;
  SkillsAnalysisModel? _analysisResult;

  bool get isAnalyzing => _isAnalyzing;
  SkillsAnalysisModel? get analysisResult => _analysisResult;

  AnalyseSkillsViewModel({
    required this.projects,
    required this.skills,
    required this.targetRole,
    SkillsAnalysisRepo? repo,
  }) : _repo = repo ?? SkillsAnalysisRepo();

  Future<void> runAnalysis() async {
    _isAnalyzing = true;
    notifyListeners();

    _analysisResult = await _repo.analyseSkills(
      projects: projects,
      skills: skills,
      targetRole: targetRole,
    );

    _isAnalyzing = false;
    notifyListeners();
  }
}
