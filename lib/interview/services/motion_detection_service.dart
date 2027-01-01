import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

class MotionObservation {
  final bool faceDetected;
  final int faceCount;
  final bool outOfFrame;
  final bool multipleFaces;
  final String cameraFacingLabel;
  final String postureStability;
  final int faceVisiblePct;
  final int cameraFacingPct;
  final int headMovementEvents;
  final int outOfFrameEvents;
  final int multipleFaceEvents;

  const MotionObservation({
    this.faceDetected = false,
    this.faceCount = 0,
    this.outOfFrame = false,
    this.multipleFaces = false,
    this.cameraFacingLabel = 'Waiting for camera...',
    this.postureStability = 'Steady',
    this.faceVisiblePct = 100,
    this.cameraFacingPct = 100,
    this.headMovementEvents = 0,
    this.outOfFrameEvents = 0,
    this.multipleFaceEvents = 0,
  });

  factory MotionObservation.fromMap(Map<String, dynamic> map) {
    return MotionObservation(
      faceDetected: map['face_detected'] == true,
      faceCount: (map['face_count'] as num?)?.toInt() ?? 0,
      outOfFrame: map['out_of_frame'] == true,
      multipleFaces: map['multiple_faces'] == true,
      cameraFacingLabel:
          map['camera_facing_label']?.toString() ?? 'Observing...',
      postureStability: map['posture_stability']?.toString() ?? 'Steady',
      faceVisiblePct: (map['face_visible_pct'] as num?)?.toInt() ?? 0,
      cameraFacingPct: (map['camera_facing_pct'] as num?)?.toInt() ?? 0,
      headMovementEvents:
          (map['head_movement_events'] as num?)?.toInt() ?? 0,
      outOfFrameEvents: (map['out_of_frame_events'] as num?)?.toInt() ?? 0,
      multipleFaceEvents:
          (map['multiple_face_events'] as num?)?.toInt() ?? 0,
    );
  }

  Map<String, dynamic> toMap() => {
        'face_detected': faceDetected,
        'face_count': faceCount,
        'out_of_frame': outOfFrame,
        'multiple_faces': multipleFaces,
        'camera_facing_label': cameraFacingLabel,
        'posture_stability': postureStability,
        'face_visible_pct': faceVisiblePct,
        'camera_facing_pct': cameraFacingPct,
        'head_movement_events': headMovementEvents,
        'out_of_frame_events': outOfFrameEvents,
        'multiple_face_events': multipleFaceEvents,
      };
}

class MotionDetectionService {
  final String baseUrl;

  MotionDetectionService({this.baseUrl = 'http://10.0.2.2:8000'});

  Future<MotionObservation?> analyzeFrame({
    required String sessionId,
    required Uint8List jpegBytes,
  }) async {
    try {
      final response = await http
          .post(
            Uri.parse('$baseUrl/api/interview/analyze-frame'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({
              'session_id': sessionId,
              'image_base64': base64Encode(jpegBytes),
            }),
          )
          .timeout(const Duration(seconds: 4));

      if (response.statusCode == 200) {
        final decoded = jsonDecode(response.body);
        if (decoded is Map<String, dynamic>) {
          return MotionObservation.fromMap(decoded);
        }
      }
    } catch (_) {
      // Non-blocking fallback when backend is unreachable
    }
    return null;
  }
}
