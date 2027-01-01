import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:speech_to_text/speech_to_text.dart';

import 'motion_detection_service.dart';

class LiveInterviewService {
  final SpeechToText _speech = SpeechToText();
  bool _speechAvailable = false;

  bool get isListening => _speech.isListening;

  Future<bool> initSpeech() async {
    _speechAvailable = await _speech.initialize();
    return _speechAvailable;
  }

  Future<void> startListening({
    required void Function(String recognizedWords) onResult,
  }) async {
    if (!_speechAvailable) {
      await initSpeech();
    }
    if (!_speechAvailable) return;
    await _speech.listen(
      onResult: (result) => onResult(result.recognizedWords),
      listenOptions: SpeechListenOptions(
        partialResults: true,
        listenMode: ListenMode.dictation,
      ),
    );
  }

  Future<void> stopListening() async {
    if (_speech.isListening) {
      await _speech.stop();
    }
  }

  Future<void> saveSessionToFirestore({
    required String sessionId,
    required String targetRole,
    required String category,
    required List<String> questions,
    required List<String> answers,
    required List<Map<String, dynamic>> evaluations,
    required int durationSeconds,
    required MotionObservation observation,
    required Map<String, dynamic> finalReport,
  }) async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;

    await FirebaseFirestore.instance
        .collection('users')
        .doc(uid)
        .collection('interview_sessions')
        .doc(sessionId)
        .set({
      'targetRole': targetRole,
      'category': category,
      'questions': questions,
      'answers': answers,
      'evaluations': evaluations,
      'durationSeconds': durationSeconds,
      'observations': observation.toMap(),
      'finalReport': finalReport,
      'createdAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }
}
