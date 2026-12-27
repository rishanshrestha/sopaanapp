import 'package:flutter/material.dart';
import 'interview_feedback_screen.dart';
import 'models/interview_feedback_model.dart';
import 'services/interview_feedback_service.dart';

class MockInterviewScreen extends StatefulWidget {
  final String targetRole;
  final String category;
  final InterviewQuestion? initialQuestion;
  final String? previousAnswer;
  final int? previousScore;
  final int attemptNumber;

  const MockInterviewScreen({
    super.key,
    required this.targetRole,
    required this.category,
    this.initialQuestion,
    this.previousAnswer,
    this.previousScore,
    this.attemptNumber = 1,
  });

  @override
  State<MockInterviewScreen> createState() => _MockInterviewScreenState();
}

class _MockInterviewScreenState extends State<MockInterviewScreen> {
  static const _bg = Color(0xFFF7F9FC);
  static const _ink = Color(0xFF0B1220);
  static const _muted = Color(0xFF667085);
  static const _teal = Color(0xFF14B8A6);

  final TextEditingController _answerController = TextEditingController();
  int _questionIndex = 0;
  bool _isEvaluating = false;

  late List<InterviewQuestion> _questions;

  @override
  void initState() {
    super.initState();
    if (widget.previousAnswer != null) {
      _answerController.text = widget.previousAnswer!;
    }

    if (widget.initialQuestion != null) {
      _questions = [widget.initialQuestion!];
    } else {
      _questions = InterviewFeedbackService.questionBank.where((q) {
        if (widget.category != 'All' && q.category != widget.category) {
          return false;
        }
        return true;
      }).toList();

      if (_questions.isEmpty) {
        _questions = InterviewFeedbackService.questionBank;
      }
    }
  }

  @override
  void dispose() {
    _answerController.dispose();
    super.dispose();
  }

  void _evaluateAnswer() {
    final text = _answerController.text.trim();
    if (text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please enter or speak your answer first.'),
          backgroundColor: Colors.amber,
        ),
      );
      return;
    }

    setState(() => _isEvaluating = true);

    final question = _questions[_questionIndex];
    final feedback = InterviewFeedbackService.evaluateAnswer(
      question: question,
      userAnswer: text,
      previousScore: widget.previousScore,
      attemptNumber: widget.attemptNumber,
    );

    setState(() => _isEvaluating = false);

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => InterviewFeedbackScreen(
          feedback: feedback,
          targetRole: widget.targetRole,
        ),
      ),
    );
  }

  void _nextQuestion() {
    setState(() {
      _questionIndex = (_questionIndex + 1) % _questions.length;
      _answerController.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    final currentQ = _questions[_questionIndex];
    final wordCount = _answerController.text.trim().isEmpty
        ? 0
        : _answerController.text.trim().split(RegExp(r'\s+')).length;

    final isRepeatMode = widget.attemptNumber > 1 || widget.previousScore != null;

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
        title: Text(
          isRepeatMode
              ? 'Repeat Practice (Attempt #${widget.attemptNumber})'
              : 'Mock Interview (${_questionIndex + 1}/${_questions.length})',
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: _ink,
          ),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── REPEAT PRACTICE BENCHMARK BANNER ─────────────────────
            if (isRepeatMode) ...[
              Container(
                margin: const EdgeInsets.only(bottom: 16),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: const Color(0xFFEEF2FF),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: const Color(0xFFC7D2FE)),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.replay_rounded, color: Color(0xFF4F46E5), size: 20),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Repeat Practice Mode • Previous Score: ${widget.previousScore ?? 70}%',
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF3730A3),
                            ),
                          ),
                          const SizedBox(height: 2),
                          const Text(
                            'Refine your answer applying the AI recommendations to boost your score.',
                            style: TextStyle(fontSize: 11.5, color: Color(0xFF4338CA)),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],

            // ── QUESTION PROMPT CARD ──────────────────────────────
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: const Color(0xFFE2E8F0)),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.03),
                    blurRadius: 10,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: const Color(0xFFEEF2FF),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          currentQ.category.toUpperCase(),
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF4F46E5),
                          ),
                        ),
                      ),
                      if (!isRepeatMode)
                        TextButton.icon(
                          onPressed: _nextQuestion,
                          icon: const Icon(Icons.skip_next_rounded, size: 16, color: _teal),
                          label: const Text('Next Question', style: TextStyle(fontSize: 12, color: _teal)),
                        ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    currentQ.questionText,
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                      color: _ink,
                      height: 1.35,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    children: [
                      const Text(
                        'Target Key Concepts:',
                        style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: _muted),
                      ),
                      ...currentQ.expectedKeyPoints.map(
                        (kp) => Text(
                          '• $kp',
                          style: const TextStyle(fontSize: 11.5, color: _teal, fontWeight: FontWeight.w600),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // ── ANSWER INPUT TEXT FIELD ────────────────────────────
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Your Refined Answer:',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: _ink,
                  ),
                ),
                Text(
                  '$wordCount words',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: wordCount >= 30 ? _teal : _muted,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _answerController,
              maxLines: 8,
              onChanged: (_) => setState(() {}),
              style: const TextStyle(fontSize: 14, color: _ink, height: 1.4),
              decoration: InputDecoration(
                hintText:
                    'Refine your answer here...\nTip: Structure with Situation, Task, Action, Result (STAR method).',
                hintStyle: const TextStyle(color: _muted, fontSize: 13),
                filled: true,
                fillColor: Colors.white,
                contentPadding: const EdgeInsets.all(16),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: const BorderSide(color: _teal, width: 1.5),
                ),
              ),
            ),
            const SizedBox(height: 20),

            // ── EVALUATE BUTTON ────────────────────────────────────
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton.icon(
                onPressed: _isEvaluating ? null : _evaluateAnswer,
                icon: _isEvaluating
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.auto_awesome, color: Colors.white, size: 20),
                label: Text(
                  _isEvaluating
                      ? 'Evaluating Retried Answer...'
                      : isRepeatMode
                          ? 'Evaluate Repeat Attempt'
                          : 'Evaluate Answer with AI',
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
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
          ],
        ),
      ),
    );
  }
}
