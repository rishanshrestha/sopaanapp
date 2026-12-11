import 'dart:math' as math;

import 'package:flutter/material.dart';

class Job {
  final String title;
  final String company;
  final String location;
  final String posted;
  final String type;
  final String experience;
  final String salary;

  const Job({
    required this.title,
    required this.company,
    required this.location,
    required this.posted,
    required this.type,
    required this.experience,
    required this.salary,
  });
}

// Shown when no job is passed in.
const Job _sampleJob = Job(
  title: 'Backend Developer Intern',
  company: 'Company Name',
  location: 'Kathmandu',
  posted: '2 days ago',
  type: 'Internship',
  experience: 'Entry',
  salary: 'NPR 25,000/mo',
);

class JobDetailScreen extends StatelessWidget {
  final Job job;

  const JobDetailScreen({super.key, this.job = _sampleJob});

  static const List<String> _matches = [
    'Python',
    'Flask',
    'MySQL',
    'Git',
    'Relevant project experience',
  ];
  static const List<String> _gaps = ['REST API', 'Docker', 'Unit Testing'];
  static const double _score = 0.92;

  BoxDecoration _card({double radius = 16}) {
    return BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(color: const Color(0xFFF0F2F5)),
    );
  }

  Widget _pill(String text, Color bg, Color fg, {bool border = false}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(100),
        border: border ? Border.all(color: const Color(0xFFE5E7EB)) : null,
      ),
      child: Text(text,
          style: TextStyle(
              fontSize: 11, fontWeight: FontWeight.w600, color: fg)),
    );
  }

  Widget _iconText(IconData icon, String text) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: const Color(0xFF667085)),
        const SizedBox(width: 5),
        Text(text,
            style: const TextStyle(fontSize: 13, color: Color(0xFF667085))),
      ],
    );
  }

  Widget _aiLabel(String label, {bool dark = false}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: dark ? Colors.white.withOpacity(0.08) : const Color(0xFFE6F9F7),
        borderRadius: BorderRadius.circular(100),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.auto_awesome,
              size: 12,
              color: dark ? const Color(0xFF16B8A6) : const Color(0xFF0D7A6A)),
          const SizedBox(width: 6),
          Text(label,
              style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: dark ? Colors.white : const Color(0xFF0D7A6A))),
        ],
      ),
    );
  }

  Widget _chip(String text, Color bg, Color fg) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration:
      BoxDecoration(color: bg, borderRadius: BorderRadius.circular(100)),
      child: Text(text,
          style: TextStyle(
              fontSize: 12, fontWeight: FontWeight.w500, color: fg)),
    );
  }

  Widget _headerCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: _card(radius: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 52,
            height: 52,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFFEEF0FF), Color(0xFFE6F9F7)],
              ),
            ),
            child: const Text('💼', style: TextStyle(fontSize: 22)),
          ),
          const SizedBox(height: 12),
          Text(job.title,
              style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF0B1220))),
          const SizedBox(height: 4),
          Text(job.company,
              style: const TextStyle(fontSize: 14, color: Color(0xFF667085))),
          const SizedBox(height: 12),
          Wrap(
            spacing: 16,
            runSpacing: 6,
            children: [
              _iconText(Icons.location_on_outlined, job.location),
              _iconText(Icons.access_time, 'Posted ${job.posted}'),
            ],
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _pill(job.type, const Color(0xFFE6F9F7), const Color(0xFF0D7A6A)),
              _pill('${job.experience} Level', const Color(0xFFF7F9FC),
                  const Color(0xFF667085)),
              _pill(job.salary, const Color(0xFFF7F9FC),
                  const Color(0xFF667085),
                  border: true),
            ],
          ),
        ],
      ),
    );
  }

  Widget _matchCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF0B1220), Color(0xFF1A2640)],
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _aiLabel('AI Match Score', dark: true),
          const SizedBox(height: 12),
          Row(
            children: [
              SizedBox(
                width: 80,
                height: 80,
                child: CustomPaint(
                  painter: _RingPainter(_score),
                  child: Center(
                    child: Text('${(_score * 100).round()}%',
                        style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                            color: Colors.white)),
                  ),
                ),
              ),
              const SizedBox(width: 20),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Strong Match',
                        style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: Colors.white)),
                    const SizedBox(height: 4),
                    Text(
                        "Your skills closely align with this role's requirements.",
                        style: TextStyle(
                            fontSize: 12,
                            height: 1.5,
                            color: Colors.white.withOpacity(0.6))),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _whyCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: _card(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _aiLabel('Why This Matches You'),
          const SizedBox(height: 12),
          for (final item in _matches)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                children: [
                  const Icon(Icons.check_circle_outline,
                      size: 16, color: Color(0xFF12B76A)),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(item,
                        style: const TextStyle(
                            fontSize: 14, color: Color(0xFF111827))),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _skillsCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: _card(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Skills to Develop',
              style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF0B1220))),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final s in _gaps)
                _chip(s, const Color(0xFFFFF4E5), const Color(0xFFB54708)),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final s in ['Python', 'Flask', 'MySQL', 'Git'])
                _chip(s, const Color(0xFFEEF0FF), const Color(0xFF5B6CFF)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _insightCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFE6F9F7),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFF16B8A6).withOpacity(0.25)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _aiLabel('AI Insight'),
          const SizedBox(height: 10),
          const Text(
            'Your E-commerce Website project demonstrates backend and database '
                'experience. Consider learning REST API testing before applying to '
                'strengthen your application.',
            style: TextStyle(
                fontSize: 13, height: 1.5, color: Color(0xFF111827)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF7F9FC),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Color(0xFF111827)),
          onPressed: () => Navigator.maybePop(context),
        ),
        title: const Text('Job Details',
            style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: Color(0xFF0B1220))),
        actions: [
          IconButton(
            icon: const Icon(Icons.bookmark_border, color: Color(0xFF667085)),
            onPressed: () {},
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _headerCard(),
            const SizedBox(height: 16),
            _matchCard(),
            const SizedBox(height: 16),
            _whyCard(),
            const SizedBox(height: 12),
            _skillsCard(),
            const SizedBox(height: 12),
            _insightCard(),
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 10),
              child: Text(
                'AI Match % is a guidance score to help you prioritize, not a guarantee of interview or hiring outcomes.',
                textAlign: TextAlign.center,
                style: TextStyle(
                    fontSize: 11, height: 1.5, color: Color(0xFF9CA3AF)),
              ),
            ),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton(
                onPressed: () {},
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF0B1220),
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                ),
                child: const Text('Apply Now',
                    style: TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w600,
                        color: Colors.white)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  final double progress;

  _RingPainter(this.progress);

  @override
  void paint(Canvas canvas, Size size) {
    const stroke = 6.0;
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (size.width - stroke) / 2;
    final rect = Rect.fromCircle(center: center, radius: radius);

    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..color = Colors.white.withOpacity(0.1),
    );

    canvas.drawArc(
      rect,
      -math.pi / 2,
      2 * math.pi * progress,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..strokeCap = StrokeCap.round
        ..shader = const LinearGradient(
          colors: [Color(0xFF16B8A6), Color(0xFF5B6CFF)],
        ).createShader(rect),
    );
  }

  @override
  bool shouldRepaint(covariant _RingPainter old) => old.progress != progress;
}
