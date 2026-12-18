import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../model/career_roadmap_model.dart';
import '../viewmodel/career_roadmap_viewmodel.dart';
import 'personalised_learning_screen.dart';

class CareerRoadmapScreen extends StatefulWidget {
  final List<String> skills;
  final List<String> projects;
  final String targetRole;
  final VoidCallback? onStartLearning;

  const CareerRoadmapScreen({
    super.key,
    required this.skills,
    required this.projects,
    required this.targetRole,
    this.onStartLearning,
  });

  @override
  State<CareerRoadmapScreen> createState() => _CareerRoadmapScreenState();
}

class _CareerRoadmapScreenState extends State<CareerRoadmapScreen> {
  static const Color _teal = Color(0xFF16B8A6);
  static const Color _green = Color(0xFF12B76A);
  static const Color _indigo = Color(0xFF5B6CFF);

  static const Color _bg = Color(0xFFF7F9FC);
  static const Color _ink = Color(0xFF0B1220);
  static const Color _muted = Color(0xFF667085);
  static const Color _line = Color(0xFFE5E7EB);

  late final CareerRoadmapViewModel _viewModel;

  @override
  void initState() {
    super.initState();

    _viewModel = CareerRoadmapViewModel(
      skills: widget.skills,
      projects: widget.projects,
      targetRole: widget.targetRole,
    )..loadRoadmap();
  }

  @override
  void dispose() {
    _viewModel.dispose();
    super.dispose();
  }

  CareerRoadmapModel? _roadmapFromDoc(Map<String, dynamic>? data) {
    if (data == null || data['careerRoadmap'] is! Map<String, dynamic>) {
      return null;
    }
    final map = data['careerRoadmap'] as Map<String, dynamic>;
    final rawSteps = List<Map<String, dynamic>>.from(
      (map['steps'] as List? ?? []).map(
        (e) => Map<String, dynamic>.from(e as Map),
      ),
    );
    return CareerRoadmapModel(
      targetRole: map['targetRole']?.toString() ?? widget.targetRole,
      readinessScore: (map['readinessScore'] as num?)?.toInt() ?? 0,
      readinessLevel: map['readinessLevel']?.toString() ?? 'Foundation',
      steps: rawSteps
          .map(
            (s) => RoadmapStep(
              title: s['title']?.toString() ?? '',
              description: s['description']?.toString() ?? '',
              timeframe: s['timeframe']?.toString() ?? '',
              isCompleted: s['isCompleted'] == true,
            ),
          )
          .toList(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser?.uid;

    return ListenableBuilder(
      listenable: _viewModel,
      builder: (context, _) {
        if (uid == null) {
          return _buildScaffold(_viewModel.roadmap, _viewModel.isLoading);
        }

        return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
          stream: FirebaseFirestore.instance
              .collection('users')
              .doc(uid)
              .snapshots(),
          builder: (context, snap) {
            final firebaseRoadmap = _roadmapFromDoc(snap.data?.data());
            final roadmap = firebaseRoadmap ?? _viewModel.roadmap;
            final isLoading =
                _viewModel.isLoading && firebaseRoadmap == null;
            return _buildScaffold(roadmap, isLoading);
          },
        );
      },
    );
  }

  Widget _buildScaffold(CareerRoadmapModel? roadmap, bool isLoading) {
    return Scaffold(
      backgroundColor: _bg,
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(),
            Expanded(
              child: isLoading || roadmap == null
                  ? const Center(
                      child: CircularProgressIndicator(color: _teal),
                    )
                  : _buildRoadmapContent(roadmap),
            ),
          ],
        ),
      ),
    );
  }

  // HEADER

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 20, 16),
      child: Row(
        children: [
          IconButton(
            onPressed: () {
              Navigator.maybePop(context);
            },
            icon: const Icon(
              Icons.arrow_back_rounded,
              color: _ink,
              size: 22,
            ),
          ),
          const SizedBox(width: 8),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Career Roadmap',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: _ink,
                  ),
                ),
                SizedBox(height: 3),
                Text(
                  'Your personalized career pathway',
                  style: TextStyle(
                    fontSize: 12,
                    color: _muted,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // MAIN CONTENT

  Widget _buildRoadmapContent(CareerRoadmapModel roadmap) {
    final steps = roadmap.steps;
    final currentIndex = steps.indexWhere((step) => !step.isCompleted);

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 30),
      children: [
        _buildAICard(),
        const SizedBox(height: 20),
        _buildReadinessCard(roadmap),
        const SizedBox(height: 24),
        Row(
          children: [
            const Expanded(
              child: Text(
                'Your Learning Journey',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  color: _ink,
                ),
              ),
            ),
            Text(
              '${steps.where((s) => s.isCompleted).length}/${steps.length} completed',
              style: const TextStyle(
                fontSize: 11,
                color: _muted,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        if (steps.isEmpty)
          _buildEmptyState()
        else
          ...List.generate(
            steps.length,
            (index) => _buildTimelineStep(
              steps[index],
              index,
              currentIndex,
              index == steps.length - 1,
            ),
          ),
      ],
    );
  }

  // AI INSIGHT CARD

  Widget _buildAICard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFE9FAF7),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: const Color(0xFFB8EEE5),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            height: 36,
            width: 36,
            decoration: BoxDecoration(
              color: _teal.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(11),
            ),
            child: const Icon(
              Icons.auto_awesome_rounded,
              color: _teal,
              size: 20,
            ),
          ),
          const SizedBox(width: 12),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'AI Career Insight',
                  style: TextStyle(
                    color: Color(0xFF087E72),
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                SizedBox(height: 5),
                Text(
                  'Your personalized roadmap is designed '
                  'to strengthen your skills and prepare you '
                  'for your target career. Stay consistent '
                  'and complete each learning milestone.',
                  style: TextStyle(
                    fontSize: 12,
                    height: 1.6,
                    color: Color(0xFF426B68),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // READINESS CARD

  Widget _buildReadinessCard(CareerRoadmapModel roadmap) {
    final score = roadmap.readinessScore.clamp(0, 100).toDouble();

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [
            Color(0xFF0B1220),
            Color(0xFF173B65),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0B1220).withValues(alpha: 0.12),
            blurRadius: 18,
            offset: const Offset(0, 7),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: _teal.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(30),
                ),
                child: Text(
                  roadmap.readinessLevel,
                  style: const TextStyle(
                    color: Color(0xFF5CE0D0),
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const Spacer(),
              Text(
                '${score.toStringAsFixed(0)}%',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 29,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
          const SizedBox(height: 15),
          Text(
            roadmap.targetRole,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 19,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 5),
          const Text(
            'Career Readiness Assessment',
            style: TextStyle(
              color: Color(0xFFB8C7DA),
              fontSize: 12,
            ),
          ),
          const SizedBox(height: 17),
          ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: LinearProgressIndicator(
              value: score / 100,
              minHeight: 8,
              backgroundColor: Colors.white.withValues(alpha: 0.15),
              valueColor: const AlwaysStoppedAnimation(_teal),
            ),
          ),
          const SizedBox(height: 10),
          const Text(
            'Keep learning to improve your career readiness.',
            style: TextStyle(
              color: Color(0xFFD1DBE8),
              fontSize: 11,
            ),
          ),
        ],
      ),
    );
  }

  // TIMELINE STEP

  Widget _buildTimelineStep(
    RoadmapStep step,
    int index,
    int currentIndex,
    bool isLast,
  ) {
    final isCompleted = step.isCompleted;
    final isCurrent = index == currentIndex;
    final isUpcoming = !isCompleted && !isCurrent;

    final Color cardColor =
        isCompleted ? const Color(0xFFECFDF5) : Colors.white;

    final Color borderColor = isCompleted
        ? const Color(0xFFA7F3D0)
        : isCurrent
            ? const Color(0xFF9CE9DC)
            : const Color(0xFFF0F2F5);

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // TIMELINE
          SizedBox(
            width: 40,
            child: Column(
              children: [
                GestureDetector(
                  onTap: () => _viewModel.toggleStep(index),
                  child: Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: isCompleted
                          ? const LinearGradient(
                              colors: [
                                Color(0xFF12B76A),
                                Color(0xFF059669),
                              ],
                            )
                          : isCurrent
                              ? const LinearGradient(
                                  colors: [
                                    _teal,
                                    _indigo,
                                  ],
                                )
                              : null,
                      color: isUpcoming ? Colors.white : null,
                      border: isUpcoming
                          ? Border.all(
                              color: _line,
                              width: 2,
                            )
                          : null,
                      boxShadow: isCurrent
                          ? [
                              BoxShadow(
                                color: _teal.withValues(alpha: 0.18),
                                blurRadius: 0,
                                spreadRadius: 5,
                              ),
                            ]
                          : null,
                    ),
                    child: Center(
                      child: isCompleted
                          ? const Icon(
                              Icons.check_rounded,
                              color: Colors.white,
                              size: 21,
                            )
                          : isCurrent
                              ? const Icon(
                                  Icons.play_arrow_rounded,
                                  color: Colors.white,
                                  size: 22,
                                )
                              : Text(
                                  '${index + 1}',
                                  style: const TextStyle(
                                    color: Color(0xFF9CA3AF),
                                    fontWeight: FontWeight.w800,
                                    fontSize: 13,
                                  ),
                                ),
                    ),
                  ),
                ),
                if (!isLast)
                  Expanded(
                    child: Container(
                      width: 2,
                      margin: const EdgeInsets.symmetric(vertical: 2),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: isCompleted
                              ? [
                                  _green,
                                  const Color(0xFFA7F3D0),
                                ]
                              : [
                                  _teal,
                                  _line,
                                ],
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),

          const SizedBox(width: 12),

          // STEP CARD
          Expanded(
            child: Container(
              margin: const EdgeInsets.only(bottom: 16),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: cardColor,
                borderRadius: BorderRadius.circular(15),
                border: Border.all(color: borderColor),
                boxShadow: [
                  if (isCurrent)
                    BoxShadow(
                      color: _teal.withValues(alpha: 0.10),
                      blurRadius: 15,
                      offset: const Offset(0, 4),
                    ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Text(
                          step.title,
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                            color: isCompleted
                                ? const Color(0xFF065F46)
                                : _ink,
                          ),
                        ),
                      ),
                      const SizedBox(width: 7),
                      _buildStatusBadge(
                        isCompleted,
                        isCurrent,
                        isUpcoming,
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    step.description,
                    style: const TextStyle(
                      color: _muted,
                      fontSize: 12,
                      height: 1.5,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      const Icon(
                        Icons.access_time_rounded,
                        color: Color(0xFF9CA3AF),
                        size: 14,
                      ),
                      const SizedBox(width: 5),
                      Text(
                        'Est. ${step.timeframe}',
                        style: const TextStyle(
                          color: Color(0xFF9CA3AF),
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                  if (isCurrent) ...[
                    const SizedBox(height: 13),
                    SizedBox(
                      width: double.infinity,
                      height: 39,
                      child: Material(
                        color: _teal,
                        borderRadius: BorderRadius.circular(12),
                        child: InkWell(
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) =>
                                    const PersonalisedLearningScreen(),
                              ),
                            );
                          },
                          borderRadius: BorderRadius.circular(12),
                          child: const Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                'Start Learning',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.white,
                                ),
                              ),
                              SizedBox(width: 7),
                              Icon(
                                Icons.arrow_forward_rounded,
                                size: 16,
                                color: Colors.white,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                  if (isUpcoming)
                    const Align(
                      alignment: Alignment.centerRight,
                      child: TextButton(
                        onPressed: null,
                        child: Text(
                          'Upcoming',
                          style: TextStyle(
                            color: Color(0xFF9CA3AF),
                            fontSize: 11,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // STATUS BADGE

  Widget _buildStatusBadge(
    bool isCompleted,
    bool isCurrent,
    bool isUpcoming,
  ) {
    final Color color = isCompleted
        ? _green
        : isCurrent
            ? _teal
            : const Color(0xFF9CA3AF);

    final Color background = isCompleted
        ? const Color(0xFFECFDF5)
        : isCurrent
            ? const Color(0xFFE6F9F7)
            : const Color(0xFFF3F4F6);

    final String label = isCompleted
        ? 'Done'
        : isCurrent
            ? 'Current'
            : 'Upcoming';

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 8,
        vertical: 4,
      ),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(30),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 10,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }

  // EMPTY STATE

  Widget _buildEmptyState() {
    return Container(
      padding: const EdgeInsets.all(25),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
      ),
      child: const Column(
        children: [
          Icon(
            Icons.route_rounded,
            color: _teal,
            size: 40,
          ),
          SizedBox(height: 12),
          Text(
            'No roadmap steps available',
            style: TextStyle(
              color: _ink,
              fontSize: 15,
              fontWeight: FontWeight.w700,
            ),
          ),
          SizedBox(height: 5),
          Text(
            'Generate your career roadmap to get started.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: _muted,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }
}
