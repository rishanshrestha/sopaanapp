import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../components/custom_bottom_nav_bar.dart';
import '../interview/interview_setup_screen.dart';
import 'analyse_skills_screen.dart';
import 'career_recommendations_screen.dart';
import 'career_roadmap_screen.dart';
import 'personalised_learning_screen.dart';
import 'project_career_analysis_screen.dart';
import 'skill_gap_page.dart';

class CareerIntelligenceScreen extends StatefulWidget {
  const CareerIntelligenceScreen({super.key});

  @override
  State<CareerIntelligenceScreen> createState() =>
      _CareerIntelligenceScreenState();
}

class _CareerIntelligenceScreenState extends State<CareerIntelligenceScreen> {
  static const _bg = Color(0xFFF7F9FC);
  static const _ink = Color(0xFF0B1220);
  static const _muted = Color(0xFF667085);
  static const _teal = Color(0xFF16B8A6);
  static const _indigo = Color(0xFF5B6CFF);
  static const _white = Colors.white;

  final bool _isAnalyzing = false;
  Map<String, dynamic>? _aiResult;
  String? _aiSource;

  DocumentReference<Map<String, dynamic>>? get _doc {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return null;
    return FirebaseFirestore.instance.collection('users').doc(uid);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg,
      appBar: AppBar(
        backgroundColor: _bg,
        elevation: 0,
        title: const Text(
          'Career Intelligence',
          style: TextStyle(
            color: _ink,
            fontSize: 19,
            fontWeight: FontWeight.w800,
          ),
        ),
        centerTitle: false,
      ),
      bottomNavigationBar: const CustomBottomNavBar(currentIndex: 2),
      body: _doc == null
          ? const Center(child: Text('Please sign in to view Career Intelligence.'))
          : StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
              stream: _doc!.snapshots(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                final data = snapshot.data?.data() ?? {};
                final skills = List<String>.from(data['skills'] ?? []);
                final projects = List<String>.from(data['projects'] ?? []);
                final targetRole =
                    (data['targetRole'] ?? 'Software Engineer').toString();

                return SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Hero Card
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(22),
                          gradient: const LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [Color(0xFF0B1220), Color(0xFF1E293B)],
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(8),
                                  decoration: BoxDecoration(
                                    color: _teal.withValues(alpha: 0.15),
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: const Icon(
                                    Icons.psychology_rounded,
                                    color: _teal,
                                    size: 20,
                                  ),
                                ),
                                const SizedBox(width: 10),
                                const Text(
                                  'CAREER INTELLIGENCE',
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: 0.8,
                                    color: _teal,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 14),
                            Text(
                              'Target Role: $targetRole',
                              style: const TextStyle(
                                fontSize: 19,
                                fontWeight: FontWeight.w800,
                                color: Colors.white,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              '${skills.length} skills • ${projects.length} projects tracked',
                              style: TextStyle(
                                fontSize: 13,
                                color: Colors.white.withValues(alpha: 0.75),
                              ),
                            ),
                            const SizedBox(height: 16),
                            SizedBox(
                              width: double.infinity,
                              child: ElevatedButton.icon(
                                onPressed: () => Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => AnalyseSkillsScreen(
                                      projects: projects,
                                      skills: skills,
                                      targetRole: targetRole,
                                    ),
                                  ),
                                ),
                                icon: _isAnalyzing
                                    ? const SizedBox(
                                        width: 18,
                                        height: 18,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                          color: Colors.white,
                                        ),
                                      )
                                    : const Icon(Icons.auto_awesome, size: 18),
                                label: Text(
                                  _isAnalyzing
                                      ? 'Analysing my skills...'
                                      : 'Analyse my skills with AI',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                    fontSize: 14.5,
                                  ),
                                ),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: _teal,
                                  foregroundColor: Colors.white,
                                  padding: const EdgeInsets.symmetric(vertical: 14),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                  elevation: 0,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),

                      if (_aiResult != null) ...[
                        const SizedBox(height: 20),
                        _buildAiResultCard(_aiResult!),
                      ],

                      const SizedBox(height: 20),
                      // Link to full Project-to-Career Analysis
                      InkWell(
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const ProjectCareerAnalysisScreen(),
                          ),
                        ),
                        borderRadius: BorderRadius.circular(18),
                        child: Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: _white,
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(color: const Color(0xFFE2E8F0)),
                          ),
                          child: Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFEEF2FF),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: const Icon(
                                  Icons.analytics_outlined,
                                  color: _indigo,
                                ),
                              ),
                              const SizedBox(width: 14),
                              const Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Project-to-Career & STAR CV',
                                      style: TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.w700,
                                        color: _ink,
                                      ),
                                    ),
                                    SizedBox(height: 2),
                                    Text(
                                      'Convert your projects into CV evidence',
                                      style: TextStyle(
                                        fontSize: 12.5,
                                        color: _muted,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const Icon(
                                Icons.arrow_forward_ios_rounded,
                                size: 16,
                                color: _muted,
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),

                      // Link to AI Mock Interview & Performance Feedback Coach
                      InkWell(
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const InterviewSetupScreen(),
                          ),
                        ),
                        borderRadius: BorderRadius.circular(18),
                        child: Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF0FDF4),
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(color: const Color(0xFFBBF7D0)),
                          ),
                          child: Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFDCFCE7),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: const Icon(
                                  Icons.mic_external_on_rounded,
                                  color: Color(0xFF16A34A),
                                ),
                              ),
                              const SizedBox(width: 14),
                              const Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'AI Mock Interview & Feedback',
                                      style: TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.w700,
                                        color: Color(0xFF14532D),
                                      ),
                                    ),
                                    SizedBox(height: 2),
                                    Text(
                                      'Practice questions & get targeted AI performance evaluation',
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: Color(0xFF166534),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const Icon(
                                Icons.arrow_forward_ios_rounded,
                                size: 16,
                                color: Color(0xFF16A34A),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      IntrinsicHeight(
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Expanded(
                              child: _buildExploreCard(
                                emoji: '🗺️',
                                title: 'Career Roadmap',
                                subtitle: 'Step-by-step path to your goal',
                                bgColor: const Color(0xFFECFBF6),
                                borderColor: const Color(0xFFC8EDE2),
                                accentColor: const Color(0xFF2AA895),
                                onTap: () => Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => CareerRoadmapScreen(
                                      skills: skills,
                                      projects: projects,
                                      targetRole: targetRole,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: _buildExploreCard(
                                emoji: '📊',
                                title: 'Skill Gap Analysis',
                                subtitle: 'See what you need to develop',
                                bgColor: const Color(0xFFF4F3FF),
                                borderColor: const Color(0xFFDFDCFE),
                                accentColor: const Color(0xFF525AE3),
                                onTap: () => Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => const SkillGapPage(),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),
                      IntrinsicHeight(
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Expanded(
                              child: _buildExploreCard(
                                emoji: '📚',
                                title: 'Learning Plan',
                                subtitle: 'Personalized course recommendations',
                                bgColor: const Color(0xFFFFF9EE),
                                borderColor: const Color(0xFFFCE8C8),
                                accentColor: const Color(0xFFD9822B),
                                onTap: () => Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) =>
                                        const PersonalisedLearningScreen(),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: _buildExploreCard(
                                emoji: '🧭',
                                title: 'Career Paths',
                                subtitle: 'Explore roles that match your skills',
                                bgColor: const Color(0xFFFFF5F2),
                                borderColor: const Color(0xFFFBDCD3),
                                accentColor: const Color(0xFFD95338),
                                onTap: () => Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) =>
                                        const CareerRecommendationsScreen(),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 22),
                      _buildCareerStrengthsCard(skills, targetRole),
                      const SizedBox(height: 22),
                      _buildQuickAccessSection(
                        context,
                        skills: skills,
                        projects: projects,
                        targetRole: targetRole,
                      ),
                    ],
                  ),
                );
              },
            ),
    );
  }

  Widget _buildCareerStrengthsCard(List<String> skills, String targetRole) {
    final topSkills = skills;
    const colors = [
      Color(0xFF2AA895),
      Color(0xFF5B6CFF),
      Color(0xFF34B368),
    ];
    const baseScores = [82, 75, 88];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Career Strengths',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: _ink,
          ),
        ),
        const SizedBox(height: 12),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: const Color(0xFFE2E8F0)),
          ),
          child: topSkills.isEmpty
              ? const Text(
                  'Add skills to your profile to highlight your career strengths.',
                  style: TextStyle(fontSize: 13, color: _muted),
                )
              : Column(
                  children: [
                    for (var i = 0; i < topSkills.length; i++) ...[
                      if (i > 0) const SizedBox(height: 16),
                      _buildStrengthRow(
                        label: topSkills[i],
                        percent: baseScores[i % baseScores.length],
                        color: colors[i % colors.length],
                      ),
                    ],
                  ],
                ),
        ),
      ],
    );
  }

  Widget _buildStrengthRow({
    required String label,
    required int percent,
    required Color color,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Text(
                label,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: _ink,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
            Text(
              '$percent%',
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w700,
                color: color,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: LinearProgressIndicator(
            value: percent / 100.0,
            minHeight: 7,
            backgroundColor: const Color(0xFFF1F5F9),
            valueColor: AlwaysStoppedAnimation<Color>(color),
          ),
        ),
      ],
    );
  }

  Widget _buildQuickAccessSection(
    BuildContext context, {
    required List<String> skills,
    required List<String> projects,
    required String targetRole,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Quick Access',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: _ink,
          ),
        ),
        const SizedBox(height: 12),
        _buildQuickAccessTile(
          emoji: '🎓',
          title: 'Find Matching Internships',
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => const CareerRecommendationsScreen(),
            ),
          ),
        ),
        const SizedBox(height: 10),
        _buildQuickAccessTile(
          emoji: '🎤',
          title: 'Practice Mock Interview',
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => CareerRoadmapScreen(
                skills: skills,
                projects: projects,
                targetRole: targetRole,
              ),
            ),
          ),
        ),
        const SizedBox(height: 10),
        _buildQuickAccessTile(
          emoji: '💡',
          title: 'Project-to-Job Analyzer',
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => const ProjectCareerAnalysisScreen(),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildQuickAccessTile({
    required String emoji,
    required String title,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFFE2E8F0)),
          ),
          child: Row(
            children: [
              Text(emoji, style: const TextStyle(fontSize: 22)),
              const SizedBox(width: 14),
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w600,
                    color: _ink,
                  ),
                ),
              ),
              const Icon(Icons.chevron_right_rounded, color: _muted),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildExploreCard({
    required String emoji,
    required String title,
    required String subtitle,
    required Color bgColor,
    required Color borderColor,
    required Color accentColor,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: bgColor,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: borderColor,
              width: 1.2,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                emoji,
                style: const TextStyle(fontSize: 30),
              ),
              const SizedBox(height: 14),
              Text(
                title,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: _ink,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                subtitle,
                style: const TextStyle(
                  fontSize: 13,
                  color: _muted,
                  height: 1.35,
                ),
              ),
              const SizedBox(height: 12),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Explore',
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      color: accentColor,
                    ),
                  ),
                  const SizedBox(width: 2),
                  Icon(
                    Icons.chevron_right_rounded,
                    size: 18,
                    color: accentColor,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAiResultCard(Map<String, dynamic> result) {
    final topRole = (result['topRole'] ?? result['top_role'] ?? 'Software Engineer').toString();
    final score = result['readinessScore'] ?? result['readiness_score'] ?? 65;
    final gaps = (result['skillGaps'] ?? result['skill_gaps'] ?? <dynamic>[]) as List;
    final recs = (result['recommendations'] ?? <dynamic>[]) as List;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: _white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'AI Skills Analysis',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: _ink),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xFFECFDF5),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  '$score% Ready',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF047857),
                  ),
                ),
              ),
            ],
          ),
          if (_aiSource != null) ...[
            const SizedBox(height: 2),
            Text(_aiSource!, style: const TextStyle(fontSize: 12, color: _muted)),
          ],
          const SizedBox(height: 12),
          Text(
            'Best Match: $topRole',
            style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700, color: _ink),
          ),
          if (gaps.isNotEmpty) ...[
            const SizedBox(height: 12),
            const Text('Skills to Strengthen', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: _ink)),
            const SizedBox(height: 6),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: gaps
                  .map((g) => Chip(
                        label: Text(g.toString(), style: const TextStyle(fontSize: 12, color: Color(0xFFB45309))),
                        backgroundColor: const Color(0xFFFEF3C7),
                        side: BorderSide.none,
                      ))
                  .toList(),
            ),
          ],
          if (recs.isNotEmpty) ...[
            const SizedBox(height: 12),
            const Text('Recommendations', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: _ink)),
            const SizedBox(height: 6),
            for (final r in recs)
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('• ', style: TextStyle(color: _teal, fontWeight: FontWeight.bold)),
                    Expanded(child: Text(r.toString(), style: const TextStyle(fontSize: 13, color: _ink))),
                  ],
                ),
              ),
          ],
        ],
      ),
    );
  }
}
