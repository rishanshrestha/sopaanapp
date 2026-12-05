import 'dart:math' as math;

import 'package:flutter/material.dart';

/// One skill the user still needs to develop.
class SkillGapItem {
  final String name;
  final String priority; // 'High' or 'Medium'
  const SkillGapItem(this.name, this.priority);
}

/// Skill Gap Analysis: FRONTEND ONLY.
///
/// No Firebase, no network, no state management. Every value shown on the
/// screen comes in through the constructor, so later you can pass in data
/// from Firestore or from your ML model without changing the UI.
/// The defaults below are the sample values from the design.
///
/// Example:
///   Get.to(() => const SkillGapScreen());                       // sample data
///   Get.to(() => SkillGapScreen(targetRole: role, readiness: 0.5, ...));
class SkillGapScreen extends StatelessWidget {
  final String targetRole;
  final double readiness; // 0.0 to 1.0
  final List<String> haveSkills;
  final List<SkillGapItem> gapSkills;
  final String insightText;
  final VoidCallback? onBuildPlan;

  const SkillGapScreen({
    super.key,
    this.targetRole = 'Backend Developer',
    this.readiness = 0.74,
    this.haveSkills = const ['Python', 'Flask', 'Firebase', 'Git', 'HTML/CSS'],
    this.gapSkills = const [
      SkillGapItem('REST API', 'High'),
      SkillGapItem('Docker', 'High'),
      SkillGapItem('Unit Testing', 'Medium'),
      SkillGapItem('Cloud (AWS)', 'Medium'),
    ],
    this.insightText =
    'You already have strong programming and database fundamentals. '
        'Improving REST APIs, testing and Docker can meaningfully strengthen '
        'your preparation for backend developer opportunities.',
    this.onBuildPlan,
  });

  // ── Learning plan sheet (default action for the button) ──────────────────
  void _showPlan(BuildContext context) {
    if (onBuildPlan != null) {
      onBuildPlan!();
      return;
    }
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Your Learning Plan',
                    style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF0B1220))),
                IconButton(
                  icon: const Icon(Icons.close_rounded),
                  onPressed: () => Navigator.pop(ctx),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text('Learn these in order to become a stronger $targetRole candidate.',
                style: const TextStyle(fontSize: 13, color: Color(0xFF667085))),
            const SizedBox(height: 14),
            for (int i = 0; i < gapSkills.length; i++)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  children: [
                    Container(
                      width: 24,
                      height: 24,
                      alignment: Alignment.center,
                      decoration: const BoxDecoration(
                        shape: BoxShape.circle,
                        color: Color(0xFFE6F9F7),
                      ),
                      child: Text('${i + 1}',
                          style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF16B8A6))),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(gapSkills[i].name,
                          style: const TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w500,
                              color: Color(0xFF111827))),
                    ),
                    _priorityChip(gapSkills[i].priority),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  // ── Small widgets ─────────────────────────────────────────────────────────
  Widget _priorityChip(String p) {
    final high = p == 'High';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(100),
        color: high ? const Color(0xFFFEF3F2) : const Color(0xFFFFFBEB),
      ),
      child: Text(p,
          style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: high ? const Color(0xFFB91C1C) : const Color(0xFF92400E))),
    );
  }

  Widget _card({required Widget child}) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFF0F2F5)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: child,
    );
  }

  Widget _readinessCard() {
    final pct = (readiness * 100).round();
    final total = haveSkills.length + gapSkills.length;
    final status = readiness >= 0.75
        ? 'Strong Foundation'
        : readiness >= 0.5
        ? 'Good Progress'
        : 'Getting Started';

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF0B1220), Color(0xFF1A2640)],
        ),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.auto_awesome, size: 14, color: Color(0xFF16B8A6)),
              SizedBox(width: 6),
              Text('Career Readiness',
                  style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.6,
                      color: Color(0xFF16B8A6))),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              SizedBox(
                width: 88,
                height: 88,
                child: CustomPaint(
                  painter: _RingPainter(readiness),
                  child: Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text('$pct%',
                            style: const TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.w700,
                                color: Colors.white,
                                fontFamily: 'monospace')),
                        const Text('Ready',
                            style: TextStyle(
                                fontSize: 9, color: Color(0xFF9CA3AF))),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 20),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(status,
                        style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            color: Colors.white)),
                    const SizedBox(height: 4),
                    Text(
                      '${haveSkills.length} of $total core skills matched. '
                          '${gapSkills.length} skills need development.',
                      style: TextStyle(
                          fontSize: 12,
                          height: 1.5,
                          color: Colors.white.withValues(alpha: 0.6)),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _haveCard() {
    return _card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.check_circle_rounded,
                  size: 16, color: Color(0xFF12B76A)),
              SizedBox(width: 6),
              Text('Skills You Have',
                  style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF0B1220))),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: haveSkills
                .map((s) => Container(
              padding: const EdgeInsets.symmetric(
                  horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: const Color(0xFFECFDF5),
                borderRadius: BorderRadius.circular(100),
                border: Border.all(color: const Color(0xFFA7F3D0)),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.check_circle_rounded,
                      size: 12, color: Color(0xFF12B76A)),
                  const SizedBox(width: 5),
                  Text(s,
                      style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                          color: Color(0xFF065F46))),
                ],
              ),
            ))
                .toList(),
          ),
        ],
      ),
    );
  }

  Widget _gapCard() {
    return _card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.cancel_rounded, size: 16, color: Color(0xFFF79009)),
              SizedBox(width: 6),
              Text('Skills to Develop',
                  style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF0B1220))),
            ],
          ),
          const SizedBox(height: 12),
          for (final g in gapSkills)
            Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: const Color(0xFFF9FAFB),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: const Color(0xFFF0F2F5)),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(g.name,
                        style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                            color: Color(0xFF111827))),
                  ),
                  _priorityChip(g.priority),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _insightCard() {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFE6F9F7),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFA7F3E4)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.auto_awesome, size: 16, color: Color(0xFF16B8A6)),
          const SizedBox(width: 10),
          Expanded(
            child: Text(insightText,
                style: const TextStyle(
                    fontSize: 13, height: 1.45, color: Color(0xFF0B1220))),
          ),
        ],
      ),
    );
  }

  // ── Screen ────────────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF7F9FC),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Color(0xFF111827)),
          onPressed: () => Navigator.maybePop(context),
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Skill Gap Analysis',
                style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF0B1220))),
            Text('$targetRole target role',
                style: const TextStyle(fontSize: 12.5, color: Color(0xFF667085))),
          ],
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
        child: Column(
          children: [
            _readinessCard(),
            _haveCard(),
            _gapCard(),
            _insightCard(),
            Container(
              width: double.infinity,
              height: 52,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF16B8A6), Color(0xFF5B6CFF)],
                ),
                borderRadius: BorderRadius.circular(14),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF5B6CFF).withValues(alpha: 0.25),
                    blurRadius: 18,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: ElevatedButton(
                onPressed: () => _showPlan(context),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.transparent,
                  shadowColor: Colors.transparent,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14)),
                ),
                child: const Text('Build My Learning Plan',
                    style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: Colors.white)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Circular readiness gauge.
class _RingPainter extends CustomPainter {
  final double value;
  _RingPainter(this.value);

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (size.width - 14) / 2;
    final rect = Rect.fromCircle(center: center, radius: radius);

    final track = Paint()
      ..color = Colors.white.withValues(alpha: 0.08)
      ..strokeWidth = 7
      ..style = PaintingStyle.stroke;
    canvas.drawCircle(center, radius, track);

    final progress = Paint()
      ..shader = const LinearGradient(
        colors: [Color(0xFF16B8A6), Color(0xFF5B6CFF)],
      ).createShader(rect)
      ..strokeWidth = 7
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    final sweep = value.clamp(0.0, 1.0).toDouble() * 2 * math.pi;
    canvas.drawArc(rect, -math.pi / 2, sweep, false, progress);
  }

  @override
  bool shouldRepaint(covariant _RingPainter old) => old.value != value;
}