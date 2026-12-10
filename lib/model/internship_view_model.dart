import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;

import '../view/model/internship_model.dart';
import '../repo/internship_repo.dart';


class InternshipViewModel extends GetxController {
  InternshipViewModel({InternshipRepo? repo}) : _repo = repo ?? InternshipRepo();

  final InternshipRepo _repo;

  final isLoading = true.obs;
  final errorMessage = ''.obs;
  final internships = <Internship>[].obs;
  final hasProfileSkills = false.obs;

  StreamSubscription<List<Internship>>? _sub;
  List<Internship> _raw = [];
  List<String> _userSkills = [];
  final Map<String, int> _aiScores = {};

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

  List<Map<String, dynamic>> _cards() =>
      internships.map((i) => i.toCardMap()).toList();

  Stream<List<Map<String, dynamic>>> cardStream() async* {
    yield _cards();
    yield* _cardsController.stream;
  }

  Future<void> load() async {
    isLoading.value = true;
    errorMessage.value = '';
    await _sub?.cancel();

    _sub = _repo.internshipsStream().listen(
          (list) {
        _raw = list;
        _recompute();
        isLoading.value = false;
      },
      onError: (Object e) {
        debugPrint('InternshipViewModel stream error: $e');
        errorMessage.value = 'Could not load internships. Please try again.';
        isLoading.value = false;
      },
    );

    _userSkills = await _repo.fetchUserSkills();
    hasProfileSkills.value = _userSkills.isNotEmpty;
    _recompute();
    _fetchAiMatches();
  }

  Future<void> _fetchAiMatches() async {
    if (_userSkills.isEmpty) return;
    final payload = jsonEncode({
      'kind': 'internship',
      'skills': _userSkills,
    });
    for (final url in const [
      'http://10.0.2.2:8000/api/match-jobs',
      'http://127.0.0.1:8000/api/match-jobs',
    ]) {
      try {
        final res = await http
            .post(
              Uri.parse(url),
              headers: {'Content-Type': 'application/json'},
              body: payload,
            )
            .timeout(const Duration(seconds: 4));
        if (res.statusCode == 200) {
          final decoded = jsonDecode(res.body) as Map<String, dynamic>;
          final matches = decoded['matches'] as List? ?? [];
          for (final m in matches) {
            if (m is Map && m['id'] != null && m['matchScore'] is num) {
              _aiScores[m['id'].toString()] = (m['matchScore'] as num).toInt();
            }
          }
          _recompute();
          break;
        }
      } catch (_) {}
    }
  }

  void _recompute() {
    final scored = _raw
        .map((i) => i.withMatch(_aiScores[i.id] ?? _scoreFor(i)))
        .toList();
    scored.sort((a, b) {
      final sa = a.matchScore ?? -1;
      final sb = b.matchScore ?? -1;
      if (sa != sb) return sb.compareTo(sa);
      return a.title.toLowerCase().compareTo(b.title.toLowerCase());
    });
    internships.assignAll(scored);
    if (!_cardsController.isClosed) {
      _cardsController.add(_cards());
    }
  }

  int? _scoreFor(Internship i) {
    if (_userSkills.isEmpty || i.skills.isEmpty) return null;
    final matched = i.skills
        .where((req) => _userSkills.any((s) => _matches(s, req)))
        .length;
    return ((matched / i.skills.length) * 100).round();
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