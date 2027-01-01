import 'package:flutter/material.dart';

import '../services/motion_detection_service.dart';

class InterviewAnalyticsPanel extends StatelessWidget {
  final MotionObservation observation;
  final int currentQuestion;
  final int totalQuestions;

  const InterviewAnalyticsPanel({
    super.key,
    required this.observation,
    required this.currentQuestion,
    required this.totalQuestions,
  });

  @override
  Widget build(BuildContext context) {
    final progress = totalQuestions > 0
        ? (currentQuestion / totalQuestions).clamp(0.0, 1.0)
        : 0.0;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFE5E7EB)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Live Observation & Progress',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: Color(0xFF0B1220),
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _chip(
                observation.faceDetected ? 'Face Detected' : 'No Face Detected',
                observation.faceDetected
                    ? const Color(0xFF10B981)
                    : const Color(0xFFF59E0B),
              ),
              _chip(
                observation.cameraFacingLabel,
                const Color(0xFF14B8A6),
              ),
              _chip(
                'Posture: ${observation.postureStability}',
                const Color(0xFF5B6CFF),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _statBox(
                  'Face Visible',
                  '${observation.faceVisiblePct}%',
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _statBox(
                  'Camera Facing',
                  '${observation.cameraFacingPct}%',
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _statBox(
                  'Head Moves',
                  '${observation.headMovementEvents}',
                ),
              ),
            ],
          ),
          if (observation.multipleFaces) ...[
            const SizedBox(height: 8),
            const Text(
              'Observation: Multiple faces detected in frame.',
              style: TextStyle(fontSize: 11.5, color: Color(0xFFB45309)),
            ),
          ],
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(100),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 6,
              backgroundColor: const Color(0xFFF1F5F9),
              valueColor: const AlwaysStoppedAnimation<Color>(Color(0xFF14B8A6)),
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Note: Camera & movement metrics are approximate observations only.',
            style: TextStyle(fontSize: 10.5, color: Color(0xFF94A3B8)),
          ),
        ],
      ),
    );
  }

  Widget _chip(String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(100),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: color,
        ),
      ),
    );
  }

  Widget _statBox(String label, String value) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 10),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(fontSize: 10.5, color: Color(0xFF64748B))),
          const SizedBox(height: 2),
          Text(
            value,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: Color(0xFF0B1220),
            ),
          ),
        ],
      ),
    );
  }
}
