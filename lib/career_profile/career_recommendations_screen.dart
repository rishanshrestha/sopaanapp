import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import '../model/career_recommendation_model.dart';
import 'services/career_recommendation_service.dart';

class CareerRecommendationsScreen extends StatefulWidget {
  const CareerRecommendationsScreen({super.key});

  @override
  State<CareerRecommendationsScreen> createState() =>
      _CareerRecommendationsScreenState();
}

class _CareerRecommendationsScreenState
    extends State<CareerRecommendationsScreen> {
  static const _bg = Color(0xFFF7F9FC);
  static const _ink = Color(0xFF0B1220);
  static const _muted = Color(0xFF667085);
  static const _teal = Color(0xFF16B8A6);
  static const _indigo = Color(0xFF5B6CFF);
  static const _amber = Color(0xFFF79009);
  static const _green = Color(0xFF22C55E);

  final TextEditingController _targetRoleController = TextEditingController();
  String _selectedCategory = 'All';
  bool _isAnalyzing = false;
  bool _hasAutoTriggered = false;
  final Set<String> _completedSteps = {};

  final List<String> _categories = [
  'All',
  'Mobile Development',
  'Web Development',
  'Data Science & AI',
  'Machine Learning',
  'Software Engineering',
  'Backend Engineering',
  'Frontend Engineering',
  'Full Stack Development',
  'Cloud & Infrastructure',
  'DevOps',
  'Cybersecurity',
  'UI/UX Design',
  'Design & Product',
  'Database Management',
  'Quality Assurance & Testing',
  'Networking',
  'Game Development',
  'Blockchain',
  'Business & Management',
];

  @override
  void dispose() {
    _targetRoleController.dispose();
    super.dispose();
  }

  Future<void> _runAnalysis() async {
    setState(() => _isAnalyzing = true);
    try {
      final typedQuery = _targetRoleController.text.trim();
      final query = typedQuery.isNotEmpty
          ? typedQuery
          : (_selectedCategory == 'All' ? '' : _selectedCategory);
      await CareerRecommendationService.generateAndSaveRecommendations(
        targetRoleFilter: query,
      );
      await _syncRecommendationsToAdmin(query);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('AI Career Recommendations updated successfully!'),
            backgroundColor: _teal,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Could not update recommendations: $e'),
            backgroundColor: Colors.redAccent,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isAnalyzing = false);
    }
  }

  Future<void> _syncRecommendationsToAdmin(String targetRole) async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;
    try {
      final doc =
          await FirebaseFirestore.instance.collection('users').doc(uid).get();
      final data = doc.data() ?? {};
      final rawSkills = data['skills'] as List? ?? [];
      final skills = rawSkills
          .map((s) => s is Map ? (s['name'] ?? s['title'] ?? '').toString() : s.toString())
          .where((s) => s.trim().isNotEmpty)
          .toList();
      final projects = (data['projects'] as List? ?? [])
          .map((p) => p.toString())
          .where((p) => p.trim().isNotEmpty)
          .toList();

      final payload = jsonEncode({
        'user_id': uid,
        'target_role': targetRole,
        'skills': skills,
        'projects': projects,
      });

      for (final url in const [
        'http://10.0.2.2:8000/api/career-recommendations',
        'http://127.0.0.1:8000/api/career-recommendations',
      ]) {
        try {
          final res = await http
              .post(
                Uri.parse(url),
                headers: {'Content-Type': 'application/json'},
                body: payload,
              )
              .timeout(const Duration(seconds: 4));
          if (res.statusCode == 200) break;
        } catch (_) {}
      }
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded, color: _ink),
          onPressed: () => Navigator.maybePop(context),
        ),
        title: const Text(
          'Career Recommendations',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: _ink,
          ),
        ),
      ),
      body: StreamBuilder<List<CareerRecommendation>>(
        stream: CareerRecommendationService.streamRecommendations(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting &&
              !snapshot.hasData) {
            return const Center(
              child: CircularProgressIndicator(color: _teal),
            );
          }

          final items = snapshot.data ?? [];

          // Auto-run analysis on first load if empty (deferred post-frame)
          if (items.isEmpty && !_isAnalyzing && !_hasAutoTriggered) {
            _hasAutoTriggered = true;
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (mounted && !_isAnalyzing) {
                _runAnalysis();
              }
            });
          }

          final filteredItems = items.where((item) {
            if (_selectedCategory != 'All' &&
                item.category != _selectedCategory) {
              return false;
            }
            final query = _targetRoleController.text.trim().toLowerCase();
            if (query.isNotEmpty) {
              final matchTitle = item.roleTitle.toLowerCase().contains(query);
              final matchCat = item.category.toLowerCase().contains(query);
              return matchTitle || matchCat;
            }
            return true;
          }).toList();

          return SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // ── HEADER AI MATCH BANNER ──────────────────────────
                _buildHeaderBanner(items),
                const SizedBox(height: 16),

                // ── CURRENT USER SKILLS ─────────────────────────────
                _buildUserSkillsCard(),
                const SizedBox(height: 16),

                // ── SEARCH & FILTER CONTROLS ────────────────────────
                _buildSearchAndFilters(),
                const SizedBox(height: 20),

                // ── LIST HEADER ─────────────────────────────────────
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Recommended Paths',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: _ink,
                      ),
                    ),
                    Text(
                      '${filteredItems.length} Roles Found',
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: _muted,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                // ── RECOMMENDATION LIST / EMPTY STATE ───────────────
                if (_isAnalyzing)
                  _buildLoadingState()
                else if (filteredItems.isEmpty)
                  _buildEmptyState()
                else
                  ...filteredItems.map(
                    (rec) => _buildRecommendationCard(rec),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildUserSkillsCard() {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return const SizedBox.shrink();

    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream:
          FirebaseFirestore.instance.collection('users').doc(uid).snapshots(),
      builder: (context, snapshot) {
        final data = snapshot.data?.data();
        final rawSkills = data?['skills'] as List? ?? [];
        final skills = rawSkills
            .map((s) {
              if (s is Map) return (s['name'] ?? s['title'] ?? '').toString();
              return s.toString();
            })
            .where((s) => s.trim().isNotEmpty)
            .toList();

        if (skills.isEmpty) return const SizedBox.shrink();

        return Container(
          width: double.infinity,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFFE2E8F0)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Row(
                children: [
                  Icon(Icons.verified_rounded, size: 16, color: _teal),
                  SizedBox(width: 6),
                  Text(
                    'Based on Your Current Skills',
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      color: _ink,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: skills
                    .map(
                      (s) => Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 5),
                        decoration: BoxDecoration(
                          color: _teal.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: _teal.withOpacity(0.28)),
                        ),
                        child: Text(
                          s,
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: _ink,
                          ),
                        ),
                      ),
                    )
                    .toList(),
              ),
            ],
          ),
        );
      },
    );
  }

  // ── HEADER BANNER WIDGET ─────────────────────────────────────────
  Widget _buildHeaderBanner(List<CareerRecommendation> items) {
    final topMatch = items.isNotEmpty ? items.first.matchScore : 0;
    final topRole = items.isNotEmpty ? items.first.roleTitle : 'Analysing...';

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF0F172A), Color(0xFF1E293B)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.08),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: _teal.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: _teal.withOpacity(0.4)),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.auto_awesome_rounded, size: 14, color: _teal),
                    SizedBox(width: 4),
                    Text(
                      'AI ML Engine Active',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: _teal,
                      ),
                    ),
                  ],
                ),
              ),
              const Spacer(),
              ElevatedButton.icon(
                onPressed: _isAnalyzing ? null : _runAnalysis,
                icon: _isAnalyzing
                    ? const SizedBox(
                        width: 14,
                        height: 14,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.refresh_rounded, size: 14, color: Colors.white),
                label: Text(
                  _isAnalyzing ? 'Running...' : 'Recalculate AI',
                  style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Colors.white),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: _teal,
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          const Text(
            'Personalized Career Guidance',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w800,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            topMatch > 0
                ? 'Highest Match: $topMatch% compatibility for $topRole.'
                : 'Analysing your current skills and projects against market demand...',
            style: const TextStyle(
              fontSize: 13,
              color: Color(0xFF94A3B8),
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }

  // ── SEARCH & FILTER CONTROL WIDGET ─────────────────────────────
  Widget _buildSearchAndFilters() {
    return Column(
      children: [
        TextField(
          controller: _targetRoleController,
          onChanged: (_) => setState(() {}),
          onSubmitted: (_) => _runAnalysis(),
          textInputAction: TextInputAction.search,
          style: const TextStyle(fontSize: 14, color: _ink),
          decoration: InputDecoration(
            hintText: 'Search target role or domain...',
            hintStyle: const TextStyle(color: _muted, fontSize: 13.5),
            prefixIcon: const Icon(Icons.search_rounded, color: _muted),
            suffixIcon: _targetRoleController.text.isNotEmpty
                ? IconButton(
                    icon: const Icon(Icons.clear_rounded, size: 18, color: _muted),
                    onPressed: () {
                      _targetRoleController.clear();
                      setState(() {});
                    },
                  )
                : null,
            filled: true,
            fillColor: Colors.white,
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(color: _teal, width: 1.5),
            ),
          ),
        ),
        const SizedBox(height: 12),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: _categories.map((cat) {
              final selected = _selectedCategory == cat;
              return Padding(
                padding: const EdgeInsets.only(right: 8),
                child: ChoiceChip(
                  label: Text(cat),
                  selected: selected,
                  onSelected: (val) {
                    if (val) {
                      setState(() => _selectedCategory = cat);
                      if (cat != 'All') {
                        _runAnalysis();
                      }
                    }
                  },
                  selectedColor: _ink,
                  backgroundColor: Colors.white,
                  side: BorderSide(
                    color: selected ? _ink : const Color(0xFFE2E8F0),
                  ),
                  labelStyle: TextStyle(
                    fontSize: 12.5,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                    color: selected ? Colors.white : _muted,
                  ),
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              );
            }).toList(),
          ),
        ),
      ],
    );
  }

  // ── RECOMMENDATION CARD WIDGET ──────────────────────────────────
  Widget _buildRecommendationCard(CareerRecommendation rec) {
    final matchColor = rec.matchScore >= 75
        ? _green
        : rec.matchScore >= 50
            ? _teal
            : _amber;

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.03),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          tilePadding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
          childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          leading: Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: matchColor.withOpacity(0.12),
              shape: BoxShape.circle,
            ),
            child: Center(
              child: Text(
                '${rec.matchScore}%',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  color: matchColor,
                ),
              ),
            ),
          ),
          title: Text(
            rec.roleTitle,
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: _ink,
            ),
          ),
          subtitle: Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF1F5F9),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    rec.category,
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: _muted,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  rec.demandGrowth,
                  style: const TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: _teal,
                  ),
                ),
              ],
            ),
          ),
          children: [
            const Divider(height: 1, color: Color(0xFFF1F5F9)),
            const SizedBox(height: 12),
            Text(
              rec.description,
              style: const TextStyle(
                fontSize: 13,
                color: Color(0xFF475569),
                height: 1.4,
              ),
            ),
            const SizedBox(height: 12),

            // Salary & Growth Info Row
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFF8FAFC),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFF1F5F9)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.attach_money_rounded, size: 18, color: _green),
                  const SizedBox(width: 4),
                  Text(
                    'Salary: ${rec.salaryRange}',
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: _ink,
                    ),
                  ),
                  const Spacer(),
                  const Icon(Icons.trending_up_rounded, size: 18, color: _indigo),
                  const SizedBox(width: 4),
                  Text(
                    rec.demandGrowth,
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: _indigo,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),

            // ── SKILL GAP BREAKDOWN ────────────────────────────────
            const Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'Skill Gap Analysis',
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                  color: _ink,
                ),
              ),
            ),
            const SizedBox(height: 8),

            // Matching skills
            if (rec.matchingSkills.isNotEmpty) ...[
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: rec.matchingSkills.map((s) {
                  return Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: _green.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: _green.withOpacity(0.3)),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.check_circle_rounded,
                            size: 13, color: _green),
                        const SizedBox(width: 4),
                        Text(
                          s,
                          style: const TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF15803D),
                          ),
                        ),
                      ],
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 8),
            ],

            // Missing skills to learn
            if (rec.missingSkills.isNotEmpty) ...[
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: rec.missingSkills.map((s) {
                  return Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: _amber.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: _amber.withOpacity(0.3)),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.add_circle_outline_rounded,
                            size: 13, color: _amber),
                        const SizedBox(width: 4),
                        Text(
                          s,
                          style: const TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFFB45309),
                          ),
                        ),
                      ],
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 14),
            ],

            // ── ACTION ROADMAP ────────────────────────────────────
            const Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'Personal Learning Roadmap',
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                  color: _ink,
                ),
              ),
            ),
            const SizedBox(height: 8),
            ...rec.roadmapSteps.asMap().entries.map((entry) {
              final idx = entry.key + 1;
              final stepText = entry.value;
              final key = '${rec.id}_$idx';
              final isDone = _completedSteps.contains(key);

              return Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: InkWell(
                  onTap: () {
                    setState(() {
                      if (isDone) {
                        _completedSteps.remove(key);
                      } else {
                        _completedSteps.add(key);
                      }
                    });
                  },
                  borderRadius: BorderRadius.circular(10),
                  child: Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: isDone
                          ? _teal.withOpacity(0.08)
                          : const Color(0xFFF8FAFC),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: isDone
                            ? _teal.withOpacity(0.3)
                            : const Color(0xFFE2E8F0),
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          isDone
                              ? Icons.check_box_rounded
                              : Icons.check_box_outline_blank_rounded,
                          size: 18,
                          color: isDone ? _teal : _muted,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'Step $idx: $stepText',
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight:
                                  isDone ? FontWeight.w600 : FontWeight.w500,
                              color: isDone ? _teal : _ink,
                              decoration: isDone
                                  ? TextDecoration.lineThrough
                                  : TextDecoration.none,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }),
          ],
        ),
      ),
    );
  }

  Widget _buildLoadingState() {
    return Container(
      height: 200,
      alignment: Alignment.center,
      child: const Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          CircularProgressIndicator(color: _teal),
          SizedBox(height: 16),
          Text(
            'Analyzing skills & computing ML recommendations...',
            style: TextStyle(fontSize: 13, color: _muted),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Container(
      padding: const EdgeInsets.all(24),
      alignment: Alignment.center,
      child: Column(
        children: [
          const Icon(Icons.search_off_rounded, size: 48, color: _muted),
          const SizedBox(height: 12),
          const Text(
            'No matching career recommendations found.',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: _ink,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Try adjusting your search query or run the ML analysis.',
            style: TextStyle(fontSize: 13, color: _muted),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 16),
          ElevatedButton.icon(
            onPressed: _runAnalysis,
            icon: const Icon(Icons.auto_awesome, size: 16, color: Colors.white),
            label: const Text('Run AI Analysis Now', style: TextStyle(color: Colors.white)),
            style: ElevatedButton.styleFrom(
              backgroundColor: _ink,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
