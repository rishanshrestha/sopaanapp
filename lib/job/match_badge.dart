import 'package:flutter/material.dart';

class MatchBadge extends StatelessWidget {
  const MatchBadge(this.score, {super.key});

  final int? score;

  @override
  Widget build(BuildContext context) {
    if (score == null) return const SizedBox.shrink();
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(100),
        gradient: const LinearGradient(
          colors: [Color(0xFF14B8A6), Color(0xFF3B82F6)],
        ),
      ),
      child: Text(
        '$score% Match',
        style: const TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: Colors.white,
        ),
      ),
    );
  }
}