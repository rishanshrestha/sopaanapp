import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../interview/models/interview_feedback_model.dart';
import '../interview/services/ai_interviewer_service.dart';
import '../interview/services/camera_interview_service.dart';
import '../interview/services/interview_feedback_service.dart';
import '../interview/services/live_interview_service.dart';
import '../interview/services/motion_detection_service.dart';
import '../interview/widgets/interview_analytics_panel.dart';
import '../interview/widgets/interview_question_card.dart';
import '../interview/widgets/interview_timer.dart';
import '../interview/widgets/live_camera_preview.dart';

class LiveVideoInterviewScreen extends StatefulWidget {
  final String targetRole;
  final String category;
  final String interviewMode;
  final int duration;
  final String difficulty;
  final int attemptNumber;
  final bool useAiQuestions;

  const LiveVideoInterviewScreen({
    super.key,
    required this.targetRole,
    required this.category,
    this.interviewMode = 'Live Video Interview',
    this.duration = 15,
    this.difficulty = 'Intermediate',
    this.attemptNumber = 1,
    this.useAiQuestions = true,
  });

  @override
  State<LiveVideoInterviewScreen> createState() =>
      _LiveVideoInterviewScreenState();
}

class _LiveVideoInterviewScreenState extends State<LiveVideoInterviewScreen> {
  static const _bg = Color(0xFFF7F9FC);
  static const _ink = Color(0xFF0B1220);
  static const _teal = Color(0xFF14B8A6);
  static const int _totalQuestions = 5;

  final TextEditingController _answerController = TextEditingController();
  final CameraInterviewService _cameraService = CameraInterviewService();
  final MotionDetectionService _motionService = MotionDetectionService();
  final AiInterviewerService _aiService = AiInterviewerService();
  final LiveInterviewService _liveService = LiveInterviewService();

  String _sessionId = '';
  bool _isStarted = false;
  bool _isPaused = false;
  bool _isEvaluating = false;
  bool _isListening = false;
  String _aiStatus = 'Ready to start';
  String? _statusWarning;

  int _elapsedSeconds = 0;
  Timer? _clockTimer;

  int _questionNumber = 1;
  late InterviewQuestion _currentQuestion;
  final List<String> _askedQuestions = [];
  final List<String> _submittedAnswers = [];
  final List<Map<String, dynamic>> _evaluations = [];

  MotionObservation _observation = const MotionObservation();

  @override
  void initState() {
    super.initState();
    _currentQuestion = InterviewFeedbackService.questionBank.firstWhere(
      (q) => widget.category == 'All' || q.category == widget.category,
      orElse: () => InterviewFeedbackService.questionBank.first,
    );
    _askedQuestions.add(_currentQuestion.questionText);
    _initHardware();
  }

  Future<void> _initHardware() async {
    final granted = await _cameraService.requestPermissions();
    if (!granted) {
      if (mounted) {
        setState(() {
          _statusWarning =
              'Camera or microphone permission denied. Please enable them in settings.';
        });
      }
      return;
    }

    final camOk = await _cameraService.initializeFrontCamera();
    if (!camOk && mounted) {
      setState(() {
        _statusWarning =
            'Front camera unavailable on this device. You can still continue with voice/text.';
      });
    }
    await _liveService.initSpeech();
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _clockTimer?.cancel();
    _liveService.stopListening();
    _cameraService.dispose();
    _answerController.dispose();
    super.dispose();
  }

  Future<void> _startInterview() async {
    setState(() {
      _isStarted = true;
      _isPaused = false;
      _statusWarning = null;
      _aiStatus = 'Connecting to AI Interviewer...';
    });

    final uid = FirebaseAuth.instance.currentUser?.uid ?? 'guest';
    final started = await _aiService.startSession(
      userId: uid,
      targetRole: widget.targetRole,
      category: widget.category,
    );

    if (!mounted) return;
    setState(() {
      _sessionId = started['session_id']?.toString() ?? '';
      if (widget.useAiQuestions && started['question'] is InterviewQuestion) {
        _currentQuestion = started['question'] as InterviewQuestion;
        _askedQuestions
          ..clear()
          ..add(_currentQuestion.questionText);
      }
      _aiStatus = 'AI Interviewer Active (${widget.difficulty})';
    });

    _startTimers();
  }

  void _startTimers() {
    _clockTimer?.cancel();
    _clockTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted || _isPaused) return;
      setState(() => _elapsedSeconds++);
      if (_elapsedSeconds >= widget.duration * 60) {
        _endInterview();
      }
    });

    _cameraService.startSampling(
      interval: const Duration(seconds: 2),
      onFrame: (jpegBytes) async {
        if (_isPaused || _sessionId.isEmpty) return;
        final obs = await _motionService.analyzeFrame(
          sessionId: _sessionId,
          jpegBytes: jpegBytes,
        );
        if (obs != null && mounted) {
          setState(() => _observation = obs);
        }
      },
    );
  }

  void _togglePause() {
    setState(() {
      _isPaused = !_isPaused;
      _aiStatus = _isPaused ? 'Interview Paused' : 'AI Interviewer Active';
    });
    if (_isPaused) {
      _cameraService.stopSampling();
      _liveService.stopListening();
      setState(() => _isListening = false);
    } else {
      _startTimers();
    }
  }

  Future<void> _toggleMic() async {
    if (_isListening) {
      await _liveService.stopListening();
      if (mounted) setState(() => _isListening = false);
    } else {
      setState(() => _isListening = true);
      await _liveService.startListening(
        onResult: (words) {
          if (!mounted) return;
          setState(() => _answerController.text = words);
        },
      );
    }
  }

  Future<void> _submitAndNext() async {
    final text = _answerController.text.trim();
    if (text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please speak or type your answer first.'),
          backgroundColor: Colors.amber,
        ),
      );
      return;
    }

    if (_isListening) {
      await _liveService.stopListening();
      _isListening = false;
    }

    setState(() {
      _isEvaluating = true;
      _aiStatus = 'Analyzing your answer...';
    });

    final eval = await _aiService.analyzeAnswer(
      sessionId: _sessionId,
      question: _currentQuestion,
      answerText: text,
    );

    _submittedAnswers.add(text);
    _evaluations.add(eval);

    if (_questionNumber >= _totalQuestions) {
      if (mounted) setState(() => _isEvaluating = false);
      await _endInterview();
      return;
    }

    final nextQ = await _aiService.nextQuestion(
      sessionId: _sessionId,
      targetRole: widget.targetRole,
      category: widget.category,
      askedQuestions: _askedQuestions,
      lastAnswer: text,
      lastScore: (eval['overall_score'] as num?)?.toInt(),
    );

    if (!mounted) return;
    setState(() {
      _questionNumber++;
      _currentQuestion = nextQ;
      _askedQuestions.add(nextQ.questionText);
      _answerController.clear();
      _isEvaluating = false;
      _aiStatus = 'AI Interviewer Active';
    });
  }

  Future<void> _endInterview() async {
    _clockTimer?.cancel();
    _cameraService.stopSampling();
    await _liveService.stopListening();

    final uid = FirebaseAuth.instance.currentUser?.uid ?? '';
    final sid = _sessionId.isEmpty
        ? DateTime.now().millisecondsSinceEpoch.toString()
        : _sessionId;

    final backendReport = _sessionId.isNotEmpty
        ? await _aiService.endSession(sessionId: _sessionId, userId: uid)
        : null;

    final int avgScore = _evaluations.isEmpty
        ? 0
        : (_evaluations
                    .map((e) => (e['overall_score'] as num?)?.toInt() ?? 0)
                    .reduce((a, b) => a + b) /
                _evaluations.length)
            .round();

    final report = backendReport ??
        {
          'session_id': sid,
          'target_role': widget.targetRole,
          'category': widget.category,
          'duration_seconds': _elapsedSeconds,
          'overall_score': avgScore,
          'technical_score': avgScore,
          'communication_score': avgScore,
          'relevance_score': avgScore,
          'problem_solving_score': avgScore,
          'video_observations': _observation.toMap(),
        };

    await _liveService.saveSessionToFirestore(
      sessionId: sid,
      targetRole: widget.targetRole,
      category: widget.category,
      questions: _askedQuestions,
      answers: _submittedAnswers,
      evaluations: _evaluations,
      durationSeconds: _elapsedSeconds,
      observation: _observation,
      finalReport: report,
    );

    // Also save into interview_feedbacks so it appears in Interview History
    final answerFeedbacks = <InterviewAnswerFeedback>[];
    for (int i = 0; i < _evaluations.length; i++) {
      final ev = _evaluations[i];
      answerFeedbacks.add(InterviewAnswerFeedback(
        questionId: ev['question_id']?.toString() ?? 'q_$i',
        questionText: ev['question_text']?.toString() ?? '',
        category: ev['category']?.toString() ?? widget.category,
        userAnswer: ev['answer_text']?.toString() ?? '',
        clarityScore: (ev['clarity_score'] as num?)?.toInt() ?? avgScore,
        relevanceScore: (ev['relevance_score'] as num?)?.toInt() ?? avgScore,
        technicalScore: (ev['technical_score'] as num?)?.toInt() ?? avgScore,
        overallScore: (ev['overall_score'] as num?)?.toInt() ?? avgScore,
        verdict: avgScore >= 80
            ? 'Excellent'
            : (avgScore >= 65 ? 'Good' : 'Needs Improvement'),
        strengths: (ev['strengths'] as List?)?.map((e) => e.toString()).toList() ?? [],
        areasToImprove:
            (ev['improvements'] as List?)?.map((e) => e.toString()).toList() ?? [],
        improvedSampleAnswer: ev['explanation']?.toString() ?? '',
        attemptNumber: widget.attemptNumber,
      ));
    }

    if (answerFeedbacks.isNotEmpty) {
      final now = DateTime.now();
      await InterviewFeedbackService.saveFeedbackSession(
        InterviewSessionFeedback(
          id: sid,
          targetRole: widget.targetRole,
          dateStr: '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}',
          averageScore: avgScore,
          answers: answerFeedbacks,
          interviewMode: widget.interviewMode,
          category: widget.category,
          durationMinutes: widget.duration,
        ),
      );
    }

    if (!mounted) return;
    _showFinalReportSheet(report);
  }

  void _showFinalReportSheet(Map<String, dynamic> report) {
    final videoObs =
        (report['video_observations'] as Map?) ?? _observation.toMap();
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 30),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Final AI Interview Report',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  color: _ink,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                '${widget.targetRole} · ${widget.interviewMode} · ${_elapsedSeconds}s',
                style: const TextStyle(fontSize: 13, color: Color(0xFF667085)),
              ),
              const SizedBox(height: 16),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: const Color(0xFF0E172A),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Overall Score: ${report['overall_score'] ?? 0} / 100',
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                        color: _teal,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Technical: ${report['technical_score'] ?? 0}% · '
                      'Communication: ${report['communication_score'] ?? 0}% · '
                      'Relevance: ${report['relevance_score'] ?? 0}% · '
                      'Problem-Solving: ${report['problem_solving_score'] ?? 0}%',
                      style: const TextStyle(fontSize: 12.5, color: Colors.white70),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              const Text(
                'Camera & Posture Observations (Approximate)',
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 6),
              Text(
                'Face Visible: ${videoObs['face_visible_pct'] ?? 0}% · '
                'Camera Facing: ${videoObs['camera_facing_pct'] ?? 0}% · '
                'Head Movements: ${videoObs['head_movement_events'] ?? 0}',
                style: const TextStyle(fontSize: 13, color: Color(0xFF475467)),
              ),
              const SizedBox(height: 18),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () {
                    Navigator.pop(ctx);
                    Navigator.pop(context);
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _teal,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: const Text('Done & Save to Profile'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded, color: _ink),
          onPressed: () => Navigator.maybePop(context),
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Live Video Interview',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: _ink,
              ),
            ),
            Text(
              '${widget.targetRole} · ${widget.difficulty}',
              style: const TextStyle(fontSize: 12, color: Color(0xFF667085)),
            ),
          ],
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: Center(
              child: InterviewTimerBadge(elapsedSeconds: _elapsedSeconds),
            ),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (_statusWarning != null)
              Container(
                margin: const EdgeInsets.only(bottom: 12),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFFFEF3C7),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  _statusWarning!,
                  style: const TextStyle(fontSize: 12.5, color: Color(0xFF92400E)),
                ),
              ),
            LiveCameraPreview(
              controller: _cameraService.controller,
              isInitialized: _cameraService.isInitialized,
              isPaused: _isPaused,
              isRecording: _isListening,
              cameraFacingLabel: _observation.cameraFacingLabel,
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                if (!_isStarted)
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: _startInterview,
                      icon: const Icon(Icons.play_arrow_rounded),
                      label: const Text('Start Interview'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _teal,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  )
                else ...[
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _togglePause,
                      icon: Icon(_isPaused ? Icons.play_arrow : Icons.pause),
                      label: Text(_isPaused ? 'Resume' : 'Pause'),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: _endInterview,
                      icon: const Icon(Icons.stop_rounded),
                      label: const Text('End Interview'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFFEF4444),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 14),
            InterviewQuestionCard(
              questionNumber: _questionNumber,
              totalQuestions: _totalQuestions,
              category: _currentQuestion.category,
              questionText: _currentQuestion.questionText,
              aiStatus: _aiStatus,
            ),
            const SizedBox(height: 14),
            InterviewAnalyticsPanel(
              observation: _observation,
              currentQuestion: _questionNumber,
              totalQuestions: _totalQuestions,
            ),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xFFE5E7EB)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Your Answer (Voice or Text)',
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                          color: _ink,
                        ),
                      ),
                      IconButton(
                        onPressed: _toggleMic,
                        icon: Icon(
                          _isListening ? Icons.mic : Icons.mic_none,
                          color:
                              _isListening ? const Color(0xFFEF4444) : _teal,
                        ),
                        tooltip:
                            _isListening ? 'Stop Mic' : 'Start Voice Input',
                      ),
                    ],
                  ),
                  TextField(
                    controller: _answerController,
                    maxLines: 4,
                    decoration: const InputDecoration(
                      border: InputBorder.none,
                      hintText:
                          'Tap the mic to speak or type your answer here...',
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            ElevatedButton(
              onPressed: _isEvaluating ? null : _submitAndNext,
              style: ElevatedButton.styleFrom(
                backgroundColor: _teal,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: Text(
                _isEvaluating
                    ? 'Analyzing...'
                    : (_questionNumber >= _totalQuestions
                        ? 'Finish & Generate Report'
                        : 'Submit & Next Question'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
