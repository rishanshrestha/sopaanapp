import 'package:flutter/foundation.dart';
import 'package:get/get.dart';

import '../view/model/skill_gap_model.dart';
import '../repo/skill_gap_repo.dart';

class SkillGapViewModel extends GetxController {
  SkillGapViewModel({SkillGapRepo? repo}) : _repo = repo ?? SkillGapRepo();

  final SkillGapRepo _repo;

  final isLoading = true.obs;
  final loggedIn = true.obs;
  final errorMessage = ''.obs;
  final targetRole = ''.obs;
  final readiness = 0.0.obs; // 0.0 to 1.0
  final haveSkills = <String>[].obs;
  final gapSkills = <SkillRequirement>[].obs;
  final insight = ''.obs;
  final nextAction = ''.obs;
  final fromMl = false.obs;

  @override
  void onInit() {
    super.onInit();
    load();
  }

  Future<void> load({String? overrideRole}) async {
    isLoading.value = true;
    errorMessage.value = '';

    if (!_repo.isLoggedIn) {
      loggedIn.value = false;
      isLoading.value = false;
      return;
    }
    loggedIn.value = true;

    try {
      final profile = await _repo.fetchProfile();

      var role = (overrideRole ?? '').trim();
      if (role.isEmpty) role = profile.targetRole;
      if (role.isEmpty) role = '';
      if (overrideRole != null && overrideRole.trim().isNotEmpty) {
        await _repo.saveTargetRole(role);
      }

      final reqs = await _repo.fetchRoleRequirements(role);

      final matchedReq = <SkillRequirement>[];
      var missing = <SkillRequirement>[];
      for (final r in reqs) {
        if (profile.skills.any((s) => _matches(s, r.name))) {
          matchedReq.add(r);
        } else {
          missing.add(r);
        }
      }

      MlSkillAnalysis? ml;
      if (profile.skills.isNotEmpty) {
        ml = await _repo.analyzeWithMl(role: role, skills: profile.skills);
      }

      var usedMl = false;
      if (ml != null && ml.missingSkills.isNotEmpty) {
        final mlMissing = ml.missingSkills;
        missing = mlMissing.map((name) {
          final hit = reqs.where((r) => _matches(name, r.name));
          return SkillRequirement(
              name, hit.isNotEmpty ? hit.first.priority : 'Medium');
        }).toList();
        matchedReq.removeWhere((r) => mlMissing.any((m) => _matches(m, r.name)));
        usedMl = true;
      }

      var readinessValue =
      reqs.isEmpty ? 0.0 : matchedReq.length / reqs.length;
      if (ml != null && ml.readiness != null) {
        readinessValue = ml.readiness!;
        usedMl = true;
      }

      const order = {'High': 0, 'Medium': 1, 'Low': 2};
      missing.sort((a, b) =>
          (order[a.priority] ?? 1).compareTo(order[b.priority] ?? 1));

      final insightText = (ml != null && ml.insights.isNotEmpty)
          ? ml.insights.first
          : _buildInsight(role, profile.skills, missing);

      final haveList = profile.skills.isNotEmpty
          ? List<String>.from(profile.skills)
          : matchedReq.map((r) => r.name).toList();

      final result = SkillGapResult(
        targetRole: role,
        readiness: readinessValue,
        haveSkills: haveList,
        gapSkills: missing,
        insight: insightText,
        nextAction: ml?.nextAction ?? '',
        fromMl: usedMl,
      );

      _apply(result);
      await _repo.saveResult(result);
    } catch (e) {
      errorMessage.value = 'Could not load your skill gap. Please try again.';
      debugPrint('SkillGapViewModel.load failed: $e');
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> changeRole(String role) => load(overrideRole: role);

  void _apply(SkillGapResult r) {
    targetRole.value = r.targetRole;
    readiness.value = r.readiness;
    haveSkills.assignAll(r.haveSkills);
    gapSkills.assignAll(r.gapSkills);
    insight.value = r.insight;
    nextAction.value = r.nextAction;
    fromMl.value = r.fromMl;
  }

  String _buildInsight(
      String role, List<String> userSkills, List<SkillRequirement> missing) {
    if (userSkills.isEmpty) {
      return 'Add your skills to your profile and we will show how ready you are for $role roles.';
    }
    if (missing.isEmpty) {
      return 'You cover every core skill we track for $role. Keep building projects to prove them.';
    }
    final top = missing.take(3).map((m) => m.name).join(', ');
    return 'Improving $top can meaningfully strengthen your preparation for $role opportunities.';
  }

  static String _norm(String s) =>
      s.toLowerCase().replaceAll(RegExp(r'[^a-z0-9+#]'), '');

  static List<String> _variants(String s) {
    final out = <String>{_norm(s)};
    for (final m in RegExp(r'\(([^)]*)\)').allMatches(s)) {
      out.addAll(m.group(1)!.split(RegExp(r'[,/]')).map(_norm));
    }
    final outside = s.replaceAll(RegExp(r'\([^)]*\)'), '');
    out.addAll(outside.split(RegExp(r'[,/]')).map(_norm));
    out.remove('');
    return out.toList();
  }

  static bool _matches(String skill, String requirement) {
    final a = _norm(skill);
    if (a.isEmpty) return false;
    for (final v in _variants(requirement)) {
      if (a == v) return true;
      if (a.length >= 5 && v.length >= 5 && (a.contains(v) || v.contains(a))) {
        return true;
      }
    }
    return false;
  }
}