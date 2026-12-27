import 'package:flutter/material.dart';
import '../components/custom_bottom_nav_bar.dart';
import 'interview_feedback_screen.dart';
import 'mock_interview_screen.dart';
import 'models/interview_feedback_model.dart';
import 'services/interview_feedback_service.dart';

class InterviewSetupScreen extends StatefulWidget {
  const InterviewSetupScreen({super.key});

  @override
  State<InterviewSetupScreen> createState() => _InterviewSetupScreenState();
}

class _InterviewSetupScreenState extends State<InterviewSetupScreen> {
  static const _bg = Color(0xFFF7F9FC);
  static const _ink = Color(0xFF0B1220);
  static const _muted = Color(0xFF667085);
  static const _teal = Color(0xFF14B8A6);

  final TextEditingController _targetRoleController =
      TextEditingController(text: 'Software Engineer');

  String _selectedCategory = 'All';

  final List<String> _categories = [
    'All',
    'Technical',
    'Behavioral',
    'System Design',
    'HR',
  ];

  @override
  void dispose() {
    _targetRoleController.dispose();
    super.dispose();
  }

  void _startMockInterview() {
    final role = _targetRoleController.text.trim();
    if (role.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter a target role.')),
      );
      return;
    }

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => MockInterviewScreen(
          targetRole: role,
          category: _selectedCategory,
        ),
      ),
    );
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
          'AI Interview Coach',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: _ink,
          ),
        ),
      ),
      bottomNavigationBar: const CustomBottomNavBar(currentIndex: 2),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── HERO HERO BANNER ───────────────────────────────────
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF0F172A), Color(0xFF1E293B)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: _teal.withOpacity(0.2),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(
                          Icons.mic_external_on_rounded,
                          color: _teal,
                          size: 20,
                        ),
                      ),
                      const SizedBox(width: 10),
                      const Text(
                        'AI PERFORMANCE EVALUATOR',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.8,
                          color: _teal,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  const Text(
                    'Practice & Repeat Interviews',
                    style: TextStyle(
                      fontSize: 19,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Evaluates clarity, technical depth, relevance, and STAR format formatting.',
                    style: TextStyle(
                      fontSize: 12.5,
                      color: Color(0xFF94A3B8),
                      height: 1.4,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // ── SETUP OPTIONS ──────────────────────────────────────
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: const Color(0xFFE2E8F0)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Configure Practice Session',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: _ink,
                    ),
                  ),
                  const SizedBox(height: 14),

                  // Target Role Input
                  const Text(
                    'Target Job Role',
                    style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: _ink),
                  ),
                  const SizedBox(height: 6),
                  TextField(
                    controller: _targetRoleController,
                    style: const TextStyle(fontSize: 13.5, color: _ink),
                    decoration: InputDecoration(
                      hintText: 'e.g. Senior Flutter Developer',
                      filled: true,
                      fillColor: const Color(0xFFF8FAFC),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(color: _teal, width: 1.5),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),

                  // Question Category Selector
                  const Text(
                    'Question Category',
                    style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: _ink),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: _categories.map((cat) {
                      final selected = _selectedCategory == cat;
                      return ChoiceChip(
                        label: Text(cat),
                        selected: selected,
                        onSelected: (val) {
                          if (val) setState(() => _selectedCategory = cat);
                        },
                        selectedColor: _ink,
                        backgroundColor: const Color(0xFFF8FAFC),
                        side: BorderSide(
                          color: selected ? _ink : const Color(0xFFE2E8F0),
                        ),
                        labelStyle: TextStyle(
                          fontSize: 12,
                          fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                          color: selected ? Colors.white : _muted,
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 20),

                  // START BUTTON
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: ElevatedButton.icon(
                      onPressed: _startMockInterview,
                      icon: const Icon(Icons.play_arrow_rounded, color: Colors.white, size: 22),
                      label: const Text(
                        'Start Mock Interview',
                        style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700, color: Colors.white),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _teal,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // ── HISTORY & REPEAT PRACTICE SECTION ──────────────────
            const Text(
              'Past Practice & Repeat Retries',
              style: TextStyle(
                fontSize: 15.5,
                fontWeight: FontWeight.w700,
                color: _ink,
              ),
            ),
            const SizedBox(height: 10),

            StreamBuilder<List<InterviewSessionFeedback>>(
              stream: InterviewFeedbackService.streamInterviewHistory(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator(color: _teal));
                }

                final sessions = snapshot.data ?? [];
                if (sessions.isEmpty) {
                  return Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: const Color(0xFFE2E8F0)),
                    ),
                    child: const Center(
                      child: Text(
                        'No mock interview sessions completed yet.\nStart a practice session above to get instant AI feedback.',
                        style: TextStyle(fontSize: 13, color: _muted, height: 1.4),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  );
                }

                return Column(
                  children: sessions.map((sess) {
                    final scoreColor = sess.averageScore >= 80
                        ? const Color(0xFF10B981)
                        : sess.averageScore >= 65
                            ? _teal
                            : const Color(0xFFF59E0B);

                    final firstAns = sess.answers.isNotEmpty ? sess.answers.first : null;

                    return Container(
                      margin: const EdgeInsets.only(bottom: 10),
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: const Color(0xFFE2E8F0)),
                      ),
                      child: Column(
                        children: [
                          ListTile(
                            contentPadding: EdgeInsets.zero,
                            leading: Container(
                              width: 46,
                              height: 46,
                              decoration: BoxDecoration(
                                color: scoreColor.withOpacity(0.12),
                                shape: BoxShape.circle,
                              ),
                              child: Center(
                                child: Text(
                                  '${sess.averageScore}%',
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w800,
                                    color: scoreColor,
                                  ),
                                ),
                              ),
                            ),
                            title: Text(
                              sess.targetRole,
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                                color: _ink,
                              ),
                            ),
                            subtitle: Text(
                              '${sess.answers.length} Q&A • ${sess.dateStr}',
                              style: const TextStyle(fontSize: 12, color: _muted),
                            ),
                            trailing: IconButton(
                              icon: const Icon(Icons.replay_rounded, color: _teal),
                              tooltip: 'Repeat Practice',
                              onPressed: () {
                                if (firstAns != null) {
                                  final question = InterviewQuestion(
                                    id: firstAns.questionId,
                                    questionText: firstAns.questionText,
                                    category: firstAns.category,
                                    targetRole: sess.targetRole,
                                    expectedKeyPoints: const ['STAR', 'Metrics'],
                                  );

                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) => MockInterviewScreen(
                                        targetRole: sess.targetRole,
                                        category: firstAns.category,
                                        initialQuestion: question,
                                        previousAnswer: firstAns.userAnswer,
                                        previousScore: firstAns.overallScore,
                                        attemptNumber: firstAns.attemptNumber + 1,
                                      ),
                                    ),
                                  );
                                }
                              },
                            ),
                            onTap: () {
                              if (firstAns != null) {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => InterviewFeedbackScreen(
                                      feedback: firstAns,
                                      targetRole: sess.targetRole,
                                    ),
                                  ),
                                );
                              }
                            },
                          ),
                        ],
                      ),
                    );
                  }).toList(),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
