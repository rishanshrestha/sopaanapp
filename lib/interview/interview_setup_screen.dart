import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';
import '../components/custom_bottom_nav_bar.dart';
import '../screens/live_video_interview_screen.dart';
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

  final TextEditingController _targetRoleController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadCurrentUserRole();
  }

  Future<void> _loadCurrentUserRole() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;
    final doc = await FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid)
        .get();
    final data = doc.data();
    if (data == null || !mounted) return;
    final cv = data['lastCv'] is Map<String, dynamic>
        ? data['lastCv'] as Map<String, dynamic>
        : (data['cv'] is Map<String, dynamic>
            ? data['cv'] as Map<String, dynamic>
            : <String, dynamic>{});
    final role = (data['targetRole'] ?? data['role'] ?? cv['targetRole'] ?? '')
        .toString()
        .trim();
    if (role.isNotEmpty) {
      setState(() => _targetRoleController.text = role);
    }
  }

  String _selectedCategory = 'All';
  String _selectedMode = 'Text Interview';
  int _selectedDuration = 15;
  String _selectedDifficulty = 'Intermediate';
  bool _useAiQuestions = true;
  bool _permissionsReady = false;

  final List<String> _categories = [
    'All',
    'Technical',
    'Behavioral',
    'System Design',
    'HR',
  ];

  final List<String> _modes = [
    'Text Interview',
    'Live Video Interview',
  ];

  final List<int> _durations = [10, 15, 20, 30];

  final List<String> _difficulties = [
    'Beginner',
    'Intermediate',
    'Advanced',
  ];

  @override
  void dispose() {
    _targetRoleController.dispose();
    super.dispose();
  }

  Future<void> _preparePermissions() async {
    final statuses = await [
      Permission.camera,
      Permission.microphone,
    ].request();
    final granted = (statuses[Permission.camera]?.isGranted ?? false) &&
        (statuses[Permission.microphone]?.isGranted ?? false);
    if (!mounted) return;
    setState(() => _permissionsReady = granted);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          granted
              ? 'Camera & microphone permissions ready!'
              : 'Please allow camera & microphone permissions for Live Video Interview.',
        ),
        backgroundColor: granted ? _teal : Colors.amber,
      ),
    );
  }

  void _startMockInterview() {
    final role = _targetRoleController.text.trim();
    if (role.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter a target role.')),
      );
      return;
    }

    if (_selectedMode == 'Live Video Interview') {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => LiveVideoInterviewScreen(
            targetRole: role,
            category: _selectedCategory,
            interviewMode: _selectedMode,
            duration: _selectedDuration,
            difficulty: _selectedDifficulty,
            attemptNumber: 1,
            useAiQuestions: _useAiQuestions,
          ),
        ),
      );
    } else {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => MockInterviewScreen(
            targetRole: role,
            category: _selectedCategory,
            interviewMode: _selectedMode,
            duration: _selectedDuration,
            difficulty: _selectedDifficulty,
          ),
        ),
      );
    }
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
            // ── HERO BANNER ─────────────────────────────────────────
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
                          color: _teal.withValues(alpha: 0.2),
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
                    'Practice & Live Video Interviews',
                    style: TextStyle(
                      fontSize: 19,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Evaluates clarity, technical depth, relevance, STAR structure, and live camera observations.',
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

                  // Interview Mode Selector
                  const Text(
                    'Interview Mode',
                    style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: _ink),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: _modes.map((mode) {
                      final selected = _selectedMode == mode;
                      return Expanded(
                        child: Padding(
                          padding: EdgeInsets.only(
                              right: mode == _modes.first ? 8 : 0),
                          child: ChoiceChip(
                            label: Center(child: Text(mode)),
                            selected: selected,
                            onSelected: (val) {
                              if (val) setState(() => _selectedMode = mode);
                            },
                            selectedColor: _teal,
                            backgroundColor: const Color(0xFFF8FAFC),
                            side: BorderSide(
                              color: selected ? _teal : const Color(0xFFE2E8F0),
                            ),
                            labelStyle: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: selected ? Colors.white : _muted,
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),

                  if (_selectedMode == 'Live Video Interview') ...[
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: const Color(0xFFE6FAF7),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: const Color(0xFF99E6D8)),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Live Video Interview Mode',
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF0D9488),
                            ),
                          ),
                          const SizedBox(height: 4),
                          const Text(
                            'Uses front camera, speech-to-text, and OpenCV frame sampling for approximate presence & posture observations.',
                            style: TextStyle(
                              fontSize: 11.5,
                              color: Color(0xFF334155),
                            ),
                          ),
                          const SizedBox(height: 8),
                          OutlinedButton.icon(
                            onPressed: _preparePermissions,
                            icon: Icon(
                              _permissionsReady
                                  ? Icons.check_circle
                                  : Icons.videocam_outlined,
                              size: 16,
                            ),
                            label: Text(
                              _permissionsReady
                                  ? 'Camera & Mic Ready'
                                  : 'Check Camera & Mic Permissions',
                            ),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: const Color(0xFF0D9488),
                              side: const BorderSide(color: Color(0xFF0D9488)),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],

                  const SizedBox(height: 14),

                  // Target Role Input
                  const Text(
                    'Target Job Role',
                    style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: _ink),
                  ),
                  const SizedBox(height: 6),
                  TextField(
                    controller: _targetRoleController,
                    style: const TextStyle(fontSize: 13.5, color: _ink),
                    decoration: InputDecoration(
                      hintText: 'e.g. Senior Flutter Developer',
                      filled: true,
                      fillColor: const Color(0xFFF8FAFC),
                      contentPadding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 12),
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
                    style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: _ink),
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
                          fontWeight:
                              selected ? FontWeight.w700 : FontWeight.w500,
                          color: selected ? Colors.white : _muted,
                        ),
                      );
                    }).toList(),
                  ),

                  const SizedBox(height: 14),

                  // Duration Selector
                  const Text(
                    'Interview Duration',
                    style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: _ink),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    children: _durations.map((mins) {
                      final selected = _selectedDuration == mins;
                      return ChoiceChip(
                        label: Text('$mins min'),
                        selected: selected,
                        onSelected: (val) {
                          if (val) setState(() => _selectedDuration = mins);
                        },
                        selectedColor: _ink,
                        backgroundColor: const Color(0xFFF8FAFC),
                        labelStyle: TextStyle(
                          fontSize: 12,
                          fontWeight:
                              selected ? FontWeight.w700 : FontWeight.w500,
                          color: selected ? Colors.white : _muted,
                        ),
                      );
                    }).toList(),
                  ),

                  const SizedBox(height: 14),

                  // Difficulty Selector
                  const Text(
                    'Interview Difficulty',
                    style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: _ink),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    children: _difficulties.map((diff) {
                      final selected = _selectedDifficulty == diff;
                      return ChoiceChip(
                        label: Text(diff),
                        selected: selected,
                        onSelected: (val) {
                          if (val) setState(() => _selectedDifficulty = diff);
                        },
                        selectedColor: _ink,
                        backgroundColor: const Color(0xFFF8FAFC),
                        labelStyle: TextStyle(
                          fontSize: 12,
                          fontWeight:
                              selected ? FontWeight.w700 : FontWeight.w500,
                          color: selected ? Colors.white : _muted,
                        ),
                      );
                    }).toList(),
                  ),

                  const SizedBox(height: 10),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text(
                      'AI-Generated Adaptive Questions',
                      style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: _ink),
                    ),
                    subtitle: const Text(
                      'Dynamically adapts follow-ups to your answers',
                      style: TextStyle(fontSize: 11.5, color: _muted),
                    ),
                    activeThumbColor: _teal,
                    value: _useAiQuestions,
                    onChanged: (v) => setState(() => _useAiQuestions = v),
                  ),

                  const SizedBox(height: 14),

                  // START BUTTON
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: ElevatedButton.icon(
                      onPressed: _startMockInterview,
                      icon: Icon(
                        _selectedMode == 'Live Video Interview'
                            ? Icons.videocam_rounded
                            : Icons.play_arrow_rounded,
                        color: Colors.white,
                        size: 22,
                      ),
                      label: Text(
                        _selectedMode == 'Live Video Interview'
                            ? 'Start Live Video Interview'
                            : 'Start Mock Interview',
                        style: const TextStyle(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w700,
                            color: Colors.white),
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
                  return const Center(
                      child: CircularProgressIndicator(color: _teal));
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
                        style:
                            TextStyle(fontSize: 13, color: _muted, height: 1.4),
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

                    final firstAns =
                        sess.answers.isNotEmpty ? sess.answers.first : null;
                    final isVideo =
                        sess.interviewMode.toLowerCase().contains('video');

                    return Container(
                      margin: const EdgeInsets.only(bottom: 10),
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: const Color(0xFFE2E8F0)),
                      ),
                      child: ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: Container(
                          width: 46,
                          height: 46,
                          decoration: BoxDecoration(
                            color: scoreColor.withValues(alpha: 0.12),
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
                        title: Row(
                          children: [
                            Expanded(
                              child: Text(
                                sess.targetRole,
                                style: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                  color: _ink,
                                ),
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 8, vertical: 2),
                              decoration: BoxDecoration(
                                color: isVideo
                                    ? const Color(0xFFEEF2FF)
                                    : const Color(0xFFE6FAF7),
                                borderRadius: BorderRadius.circular(100),
                              ),
                              child: Text(
                                sess.interviewMode,
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w700,
                                  color: isVideo
                                      ? const Color(0xFF4F46E5)
                                      : const Color(0xFF0D9488),
                                ),
                              ),
                            ),
                          ],
                        ),
                        subtitle: Text(
                          '${sess.category} • ${sess.answers.length} Q&A • ${sess.durationMinutes} min • ${sess.dateStr}',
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
