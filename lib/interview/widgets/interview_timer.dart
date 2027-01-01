import 'package:flutter/material.dart';

class InterviewTimerBadge extends StatelessWidget {
  final int elapsedSeconds;

  const InterviewTimerBadge({
    super.key,
    required this.elapsedSeconds,
  });

  @override
  Widget build(BuildContext context) {
    final mins = (elapsedSeconds ~/ 60).toString().padLeft(2, '0');
    final secs = (elapsedSeconds % 60).toString().padLeft(2, '0');
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: const Color(0xFF0B1220),
        borderRadius: BorderRadius.circular(100),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.timer_outlined, size: 14, color: Color(0xFF14B8A6)),
          const SizedBox(width: 5),
          Text(
            '$mins:$secs',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}
