import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import '../repo/freelance_repo.dart';
import '../view/model/freelance_model.dart';

class FreelanceViewModel extends GetxController {
  FreelanceViewModel({FreelanceRepo? repo}) : _repo = repo ?? FreelanceRepo();

  final FreelanceRepo _repo;

  final isLoading = true.obs;
  final errorMessage = ''.obs;
  final projects = <FreelanceProject>[].obs;

  StreamSubscription<List<FreelanceProject>>? _sub;
  List<FreelanceProject> _raw = [];
  List<String> _userSkills = [];
  Set<String> _applied = <String>{};

  final StreamController<List<Map<String, dynamic>>> _cardsController =
  StreamController<List<Map<String, dynamic>>>.broadcast();

  @override
  void onInit() {
    super.onInit();
    load();
  }

  @override
  void onClose() {
    _sub?.cancel();
    _cardsController.close();
    super.onClose();
  }

  List<Map<String, dynamic>> _cards() => projects
      .map((p) => p.toCardMap(applied: _applied.contains(p.id)))
      .toList();

  Stream<List<Map<String, dynamic>>> cardStream() async* {
    yield _cards();
    yield* _cardsController.stream;
  }

  Future<void> load() async {
    isLoading.value = true;
    errorMessage.value = '';
    await _sub?.cancel();

    _sub = _repo.projectsStream().listen(
          (list) {
        _raw = list;
        _recompute();
        isLoading.value = false;
      },
      onError: (Object e) {
        debugPrint('FreelanceViewModel stream error: $e');
        errorMessage.value = 'Could not load freelance gigs. Please try again.';
        isLoading.value = false;
      },
    );

    _userSkills = await _repo.fetchUserSkills();
    _applied = await _repo.fetchAppliedProjectIds();
    _recompute();
  }

  Future<ApplyResult> apply({
    required String projectId,
    required String title,
  }) async {
    if (projectId.isEmpty) return ApplyResult.failed;
    if (!_repo.isLoggedIn) return ApplyResult.notLoggedIn;
    if (_applied.contains(projectId)) return ApplyResult.alreadyApplied;

    try {
      final saved = await _repo.submitProposal(
        projectId: projectId,
        projectTitle: title,
      );
      _applied = {..._applied, projectId};
      _pushCards();
      return saved ? ApplyResult.submitted : ApplyResult.alreadyApplied;
    } catch (e) {
      debugPrint('FreelanceViewModel.apply failed: $e');
      return ApplyResult.failed;
    }
  }

  void _recompute() {
    final scored = _raw.map((p) => p.withMatch(_scoreFor(p))).toList();
    scored.sort((a, b) {
      final sa = a.matchScore ?? -1;
      final sb = b.matchScore ?? -1;
      if (sa != sb) return sb.compareTo(sa);
      return a.title.toLowerCase().compareTo(b.title.toLowerCase());
    });
    projects.assignAll(scored);
    _pushCards();
  }

  void _pushCards() {
    if (!_cardsController.isClosed) {
      _cardsController.add(_cards());
    }
  }

  int? _scoreFor(FreelanceProject p) {
    if (_userSkills.isEmpty || p.skills.isEmpty) return null;
    final matched = p.skills
        .where((req) => _userSkills.any((s) => _matches(s, req)))
        .length;
    return ((matched / p.skills.length) * 100).round();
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