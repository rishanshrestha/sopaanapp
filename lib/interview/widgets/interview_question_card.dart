import 'package:flutter/material.dart';

class InterviewQuestionCard extends StatelessWidget {
  final int questionNumber;
  final int totalQuestions;
  final String category;
  final String questionText;
  final String aiStatus;

  const InterviewQuestionCard({
    super.key,
    required this.questionNumber,
    required this.totalQuestions,
    required this.category,
    required this.questionText,
    this.aiStatus = 'AI Interviewer Ready',
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFE5E7EB)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xFFE6FAF7),
                  borderRadius: BorderRadius.circular(100),
                ),
                child: Text(
                  'Question $questionNumber / $totalQuestions · $category',
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF0D9488),
                  ),
                ),
              ),
              const Spacer(),
              Text(
                aiStatus,
                style: const TextStyle(
                  fontSize: 11,
                  color: Color(0xFF667085),
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            questionText,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: Color(0xFF0B1220),
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }
}
