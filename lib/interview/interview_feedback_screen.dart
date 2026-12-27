import 'package:flutter/material.dart';
import 'mock_interview_screen.dart';
import 'models/interview_feedback_model.dart';
import 'services/interview_feedback_service.dart';

class InterviewFeedbackScreen extends StatelessWidget {
  final InterviewAnswerFeedback feedback;
  final String targetRole;

  const InterviewFeedbackScreen({
    super.key,
    required this.feedback,
    required this.targetRole,
  });

  static const _bg = Color(0xFFF7F9FC);
  static const _ink = Color(0xFF0B1220);
  static const _muted = Color(0xFF667085);
  static const _teal = Color(0xFF14B8A6);
  static const _indigo = Color(0xFF5B6CFF);
  static const _amber = Color(0xFFF59E0B);
  static const _green = Color(0xFF10B981);

  @override
  Widget build(BuildContext context) {
    final verdictColor = feedback.overallScore >= 80
        ? _green
        : feedback.overallScore >= 65
            ? _teal
            : _amber;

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
          'Interview Performance Feedback',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: _ink,
          ),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── OVERALL SCORE HERO CARD ──────────────────────────────
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(22),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF0F172A), Color(0xFF1E293B)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(22),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.08),
                    blurRadius: 16,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: verdictColor.withOpacity(0.2),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: verdictColor.withOpacity(0.4)),
                        ),
                        child: Text(
                          feedback.verdict.toUpperCase(),
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            color: verdictColor,
                          ),
                        ),
                      ),
                      Text(
                        'Target: $targetRole',
                        style: const TextStyle(
                          fontSize: 12,
                          color: Color(0xFF94A3B8),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // Score gauge
                  Container(
                    width: 90,
                    height: 90,
                    decoration: BoxDecoration(
                      color: verdictColor.withOpacity(0.12),
                      shape: BoxShape.circle,
                      border: Border.all(color: verdictColor, width: 3),
                    ),
                    child: Center(
                      child: Text(
                        '${feedback.overallScore}%',
                        style: TextStyle(
                          fontSize: 26,
                          fontWeight: FontWeight.w900,
                          color: verdictColor,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  const Text(
                    'AI Performance Rating',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Evaluated across Clarity, Relevance, and Technical/STAR quality.',
                    style: TextStyle(
                      fontSize: 12.5,
                      color: Colors.white.withOpacity(0.7),
                    ),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // ── SCORE COMPARISON CARD (REPEAT PRACTICE BOOST) ────────
            if (feedback.previousScore != null) ...[
              _buildProgressComparisonCard(),
              const SizedBox(height: 20),
            ],

            // ── QUESTION & USER ANSWER RECAP ────────────────────────
            _buildRecapCard(),
            const SizedBox(height: 20),

            // ── EVALUATION METRICS BREAKDOWN ────────────────────────
            const Text(
              'Performance Metrics',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: _ink,
              ),
            ),
            const SizedBox(height: 10),
            _buildMetricTile('Clarity & Structure', feedback.clarityScore, _teal,
                'Readability, sentence transitions, and conciseness.'),
            _buildMetricTile('Relevance to Question', feedback.relevanceScore, _indigo,
                'Alignment with key technical concepts and core question prompt.'),
            _buildMetricTile('Technical Depth & STAR Format', feedback.technicalScore, _green,
                'Inclusion of specific actions, metrics, and problem-solving impact.'),
            const SizedBox(height: 20),

            // ── STRENGTHS & AREAS TO IMPROVE ────────────────────────
            const Text(
              'Targeted AI Insights',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: _ink,
              ),
            ),
            const SizedBox(height: 10),
            _buildInsightsCard(),
            const SizedBox(height: 20),

            // ── AI MODEL STAR ANSWER ────────────────────────────────
            _buildModelAnswerCard(),
            const SizedBox(height: 24),

            // ── ACTION BUTTONS ──────────────────────────────────────
            Row(
              children: [
                Expanded(
                  child: SizedBox(
                    height: 48,
                    child: ElevatedButton.icon(
                      onPressed: () {
                        final question = InterviewQuestion(
                          id: feedback.questionId,
                          questionText: feedback.questionText,
                          category: feedback.category,
                          targetRole: targetRole,
                          expectedKeyPoints: const ['STAR', 'Metrics', 'Solution'],
                        );

                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => MockInterviewScreen(
                              targetRole: targetRole,
                              category: feedback.category,
                              initialQuestion: question,
                              previousAnswer: feedback.userAnswer,
                              previousScore: feedback.overallScore,
                              attemptNumber: feedback.attemptNumber + 1,
                            ),
                          ),
                        );
                      },
                      icon: const Icon(Icons.replay_rounded, color: Colors.white, size: 20),
                      label: const Text(
                        'Repeat Practice 🔄',
                        style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: Colors.white),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _teal,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                SizedBox(
                  height: 48,
                  child: ElevatedButton.icon(
                    onPressed: () async {
                      final session = InterviewSessionFeedback(
                        id: DateTime.now().millisecondsSinceEpoch.toString(),
                        targetRole: targetRole,
                        dateStr: 'Just now',
                        averageScore: feedback.overallScore,
                        answers: [feedback],
                      );
                      await InterviewFeedbackService.saveFeedbackSession(session);
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Interview feedback saved to profile history!'),
                            backgroundColor: _teal,
                          ),
                        );
                        Navigator.pop(context);
                      }
                    },
                    icon: const Icon(Icons.cloud_upload_rounded, color: Colors.white, size: 18),
                    label: const Text(
                      'Save & Finish',
                      style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: Colors.white),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _ink,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildProgressComparisonCard() {
    final delta = feedback.scoreDelta;
    final isImproved = delta >= 0;
    final accentColor = isImproved ? _green : _amber;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: accentColor.withOpacity(0.08),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: accentColor.withOpacity(0.3)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: accentColor.withOpacity(0.2),
              shape: BoxShape.circle,
            ),
            child: Icon(
              isImproved ? Icons.trending_up_rounded : Icons.trending_down_rounded,
              color: accentColor,
              size: 24,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isImproved
                      ? 'Repeat Attempt Progress: +$delta% Score Boost!'
                      : 'Repeat Attempt: Score $delta%',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: accentColor,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Attempt #${feedback.attemptNumber - 1} (${feedback.previousScore}%) ➔ Attempt #${feedback.attemptNumber} (${feedback.overallScore}%)',
                  style: const TextStyle(fontSize: 12, color: _ink, fontWeight: FontWeight.w500),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRecapCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: const Color(0xFFF1F5F9),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  feedback.category,
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: _muted,
                  ),
                ),
              ),
              if (feedback.attemptNumber > 1) ...[
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: const Color(0xFFEEF2FF),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    'Attempt #${feedback.attemptNumber}',
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: _indigo,
                    ),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 8),
          Text(
            feedback.questionText,
            style: const TextStyle(
              fontSize: 14.5,
              fontWeight: FontWeight.w700,
              color: _ink,
            ),
          ),
          const Divider(height: 20, color: Color(0xFFF1F5F9)),
          const Text(
            'Your Submitted Answer:',
            style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: _muted),
          ),
          const SizedBox(height: 4),
          Text(
            feedback.userAnswer,
            style: const TextStyle(
              fontSize: 13,
              color: Color(0xFF334155),
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMetricTile(String title, int score, Color color, String desc) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                  color: _ink,
                ),
              ),
              Text(
                '$score%',
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w800,
                  color: color,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(100),
            child: LinearProgressIndicator(
              value: score / 100.0,
              minHeight: 6,
              backgroundColor: const Color(0xFFF1F5F9),
              valueColor: AlwaysStoppedAnimation(color),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            desc,
            style: const TextStyle(fontSize: 11.5, color: _muted),
          ),
        ],
      ),
    );
  }

  Widget _buildInsightsCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (feedback.strengths.isNotEmpty) ...[
            const Row(
              children: [
                Icon(Icons.check_circle_rounded, size: 16, color: _green),
                SizedBox(width: 6),
                Text(
                  'Key Strengths',
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF15803D),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            ...feedback.strengths.map(
              (s) => Padding(
                padding: const EdgeInsets.only(bottom: 4, left: 22),
                child: Text('• $s', style: const TextStyle(fontSize: 12.5, color: _ink)),
              ),
            ),
            const SizedBox(height: 12),
          ],
          if (feedback.areasToImprove.isNotEmpty) ...[
            const Row(
              children: [
                Icon(Icons.lightbulb_rounded, size: 16, color: _amber),
                SizedBox(width: 6),
                Text(
                  'Actionable Areas for Improvement',
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFFB45309),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            ...feedback.areasToImprove.map(
              (a) => Padding(
                padding: const EdgeInsets.only(bottom: 4, left: 22),
                child: Text('• $a', style: const TextStyle(fontSize: 12.5, color: _ink)),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildModelAnswerCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFF0FDF4),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFBBF7D0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.auto_awesome_rounded, size: 16, color: _green),
              SizedBox(width: 6),
              Text(
                'AI Model STAR Answer',
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF14532D),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            feedback.improvedSampleAnswer,
            style: const TextStyle(
              fontSize: 12.5,
              height: 1.45,
              color: Color(0xFF166534),
            ),
          ),
        ],
      ),
    );
  }
}
