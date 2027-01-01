import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import 'interview_feedback_screen.dart';
import 'models/interview_feedback_model.dart';
import 'services/ai_interviewer_service.dart';
import 'services/camera_interview_service.dart';
import 'services/interview_feedback_service.dart';
import 'services/live_interview_service.dart';
import 'services/motion_detection_service.dart';
import 'widgets/interview_analytics_panel.dart';
import 'widgets/interview_question_card.dart';
import 'widgets/interview_timer.dart';
import 'widgets/live_camera_preview.dart';

class MockInterviewScreen extends StatefulWidget {
  final String targetRole;
  final String category;
  final InterviewQuestion? initialQuestion;
  final String? previousAnswer;
  final int? previousScore;
  final int attemptNumber;
  final String interviewMode;
  final int duration;
  final String difficulty;

  const MockInterviewScreen({
    super.key,
    required this.targetRole,
    required this.category,
    this.initialQuestion,
    this.previousAnswer,
    this.previousScore,
    this.attemptNumber = 1,
    this.interviewMode = 'Text Interview',
    this.duration = 15,
    this.difficulty = 'Intermediate',
  });

  @override
  State<MockInterviewScreen> createState() => _MockInterviewScreenState();
}

class _MockInterviewScreenState extends State<MockInterviewScreen> {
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
    if (widget.previousAnswer != null) {
      _answerController.text = widget.previousAnswer!;
    }
    _currentQuestion = widget.initialQuestion ??
        InterviewFeedbackService.questionBank.firstWhere(
          (q) => widget.category == 'All' || q.category == widget.category,
          orElse: () => InterviewFeedbackService.questionBank.first,
        );
    _askedQuestions.add(_currentQuestion.questionText);
    _initHardware();
  }

  bool get _isVideoMode =>
      widget.interviewMode.toLowerCase().contains('video');

  Future<void> _initHardware() async {
    if (!_isVideoMode) {
      await _liveService.initSpeech();
      if (mounted) setState(() {});
      return;
    }
    final granted = await _cameraService.requestPermissions();
    if (!granted) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Camera & microphone permissions are needed for live interview.'),
          ),
        );
      }
      return;
    }
    await _cameraService.initializeFrontCamera();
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
      _aiStatus = 'AI Interviewer Preparing...';
    });

    final uid = FirebaseAuth.instance.currentUser?.uid ?? 'guest';
    final started = await _aiService.startSession(
      userId: uid,
      targetRole: widget.targetRole,
      category: widget.category,
    );

    if (!mounted) return;
    setState(() {
      _sessionId = started['session_id']?.toString() ?? 'local';
      if (widget.initialQuestion == null && started['question'] is InterviewQuestion) {
        _currentQuestion = started['question'] as InterviewQuestion;
        _askedQuestions
          ..clear()
          ..add(_currentQuestion.questionText);
      }
      _aiStatus = 'AI Interviewer Active';
    });

    _startTimers();
  }

  void _startTimers() {
    _clockTimer?.cancel();
    _clockTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted && !_isPaused) {
        setState(() => _elapsedSeconds++);
      }
    });

    if (_isVideoMode) {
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
          setState(() {
            _answerController.text = words;
          });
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

  void _evaluateSingleAnswerLegacy() {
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

    final feedback = InterviewFeedbackService.evaluateAnswer(
      question: _currentQuestion,
      userAnswer: text,
      previousScore: widget.previousScore,
      attemptNumber: widget.attemptNumber,
    );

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

  Future<void> _endInterview() async {
    _clockTimer?.cancel();
    _cameraService.stopSampling();
    await _liveService.stopListening();

    final uid = FirebaseAuth.instance.currentUser?.uid ?? '';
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
          'session_id': _sessionId,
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
      sessionId: _sessionId.isEmpty
          ? DateTime.now().millisecondsSinceEpoch.toString()
          : _sessionId,
      targetRole: widget.targetRole,
      category: widget.category,
      questions: _askedQuestions,
      answers: _submittedAnswers,
      evaluations: _evaluations,
      durationSeconds: _elapsedSeconds,
      observation: _observation,
      finalReport: report,
    );

    if (!mounted) return;
    final lastAnswer = _submittedAnswers.isNotEmpty
        ? _submittedAnswers.last
        : _answerController.text.trim();
    final feedback = InterviewFeedbackService.evaluateAnswer(
      question: _currentQuestion,
      userAnswer: lastAnswer,
      previousScore: widget.previousScore,
      attemptNumber: widget.attemptNumber,
    );
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) => InterviewFeedbackScreen(
          feedback: feedback,
          targetRole: widget.targetRole,
        ),
      ),
    );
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
              Text(
                'Final AI Interview Report',
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  color: _ink,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                '${widget.targetRole} · Duration: ${_elapsedSeconds}s',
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
                      'Relevance: ${report['relevance_score'] ?? 0}%',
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
              'Live AI Video Interview',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: _ink,
              ),
            ),
            Text(
              widget.targetRole,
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
            if (_isVideoMode) ...[
              LiveCameraPreview(
                controller: _cameraService.controller,
                isInitialized: _cameraService.isInitialized,
                isPaused: _isPaused,
                isRecording: _isListening,
                cameraFacingLabel: _observation.cameraFacingLabel,
              ),
              const SizedBox(height: 12),
            ],

            // Controls bar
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

            // Spoken / typed answer box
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
                          color: _isListening ? const Color(0xFFEF4444) : _teal,
                        ),
                        tooltip: _isListening ? 'Stop Mic' : 'Start Voice Input',
                      ),
                    ],
                  ),
                  TextField(
                    controller: _answerController,
                    maxLines: 4,
                    decoration: const InputDecoration(
                      border: InputBorder.none,
                      hintText: 'Tap the mic to speak or type your answer here...',
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 14),

            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: _evaluateSingleAnswerLegacy,
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: const Text('Quick Feedback'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: ElevatedButton(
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
                              ? 'Finish & Report'
                              : 'Next Question'),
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
}
