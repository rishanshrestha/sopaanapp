import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

class AnalyseSkillsScreen extends StatefulWidget {
  final List<String> projects;
  final List<String> skills;
  final String targetRole;

  const AnalyseSkillsScreen({
    super.key,
    required this.projects,
    required this.skills,
    required this.targetRole,
  });

  @override
  State<AnalyseSkillsScreen> createState() => _AnalyseSkillsScreenState();
}

class _AnalyseSkillsScreenState extends State<AnalyseSkillsScreen> {
  static const _navy = Color(0xFF0A2E5C);
  static const _teal = Color(0xFF00B4A6);
  static const _bg = Color(0xFFF6F8FA);
  static const _ink = Color(0xFF1E293B);
  static const _muted = Color(0xFF64748B);

  bool _isAnalyzing = true;
  Map<String, dynamic>? _aiResult;
  String _aiSource = 'Sopaan AI Backend';

  @override
  void initState() {
    super.initState();
    _runAnalysis();
  }

  Future<void> _runAnalysis() async {
    setState(() => _isAnalyzing = true);

    Map<String, dynamic>? result;
    String source = 'Sopaan AI Backend';

    final payload = jsonEncode({
      'projects': widget.projects,
      'skills': widget.skills,
      'target_role': widget.targetRole,
    });

    for (final url in const [
      'http://10.0.2.2:8000/api/analyze-career',
      'http://127.0.0.1:8000/api/analyze-career',
    ]) {
      try {
        final res = await http
            .post(
              Uri.parse(url),
              headers: {'Content-Type': 'application/json'},
              body: payload,
            )
            .timeout(const Duration(seconds: 4));
        if (res.statusCode == 200) {
          final decoded = jsonDecode(res.body) as Map<String, dynamic>;
          if (decoded['analysis'] is Map<String, dynamic>) {
            result = decoded['analysis'] as Map<String, dynamic>;
            break;
          }
        }
      } catch (_) {}
    }

    if (result == null) {
      source = 'On-Device AI Analyzer';
      final combined =
          '${widget.projects.join(' ')} ${widget.skills.join(' ')} ${widget.targetRole}'
              .toLowerCase();
      final gaps = <String>[
        if (!combined.contains('docker')) 'Docker & Containerization',
        if (!combined.contains('ci/cd') && !combined.contains('test'))
          'Automated Testing & CI/CD',
        if (!combined.contains('cloud') && !combined.contains('aws'))
          'Cloud Deployment (AWS / GCP)',
      ];
      result = {
        'topRole':
            widget.targetRole.isNotEmpty ? widget.targetRole : 'Software Engineer',
        'readinessScore':
            (45 + widget.skills.length * 5 + widget.projects.length * 8)
                .clamp(30, 95),
        'skillGaps': gaps,
        'recommendations': [
          'Quantify impact in your project descriptions with measurable metrics.',
          'Add 1-2 more domain-aligned skills to boost your readiness score.',
        ],
      };
    }

    if (!mounted) return;
    setState(() {
      _isAnalyzing = false;
      _aiResult = result;
      _aiSource = source;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg,
      appBar: AppBar(
        backgroundColor: _bg,
        elevation: 0,
        iconTheme: const IconThemeData(color: _ink),
        title: const Text(
          'Analyse my skills',
          style: TextStyle(
            color: _ink,
            fontSize: 19,
            fontWeight: FontWeight.w800,
          ),
        ),
        actions: [
          IconButton(
            onPressed: _isAnalyzing ? null : _runAnalysis,
            icon: const Icon(Icons.refresh_rounded, color: _navy),
            tooltip: 'Re-analyse',
          ),
        ],
      ),
      body: _isAnalyzing
          ? Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: const [
                  CircularProgressIndicator(color: _teal),
                  SizedBox(height: 16),
                  Text(
                    'Analysing your skills with AI...',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: _ink,
                    ),
                  ),
                ],
              ),
            )
          : _aiResult == null
              ? const Center(child: Text('No analysis available.'))
              : ListView(
                  padding: const EdgeInsets.all(20),
                  children: [
                    _buildSummaryCard(_aiResult!),
                    const SizedBox(height: 20),
                    _buildSectionCard(
                      title: 'Skill Gaps',
                      icon: Icons.warning_amber_rounded,
                      iconColor: const Color(0xFFF59E0B),
                      items: List<String>.from(_aiResult!['skillGaps'] ?? []),
                      emptyText: 'No major skill gaps detected!',
                    ),
                    const SizedBox(height: 16),
                    _buildSectionCard(
                      title: 'AI Recommendations',
                      icon: Icons.lightbulb_outline_rounded,
                      iconColor: _teal,
                      items: List<String>.from(
                          _aiResult!['recommendations'] ?? []),
                      emptyText: 'Keep building projects to stay sharp.',
                    ),
                    const SizedBox(height: 24),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: _runAnalysis,
                        icon: const Icon(Icons.auto_awesome, size: 18),
                        label: const Text(
                          'Re-analyse my skills',
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 14.5,
                          ),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: _navy,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                          elevation: 0,
                        ),
                      ),
                    ),
                  ],
                ),
    );
  }

  Widget _buildSummaryCard(Map<String, dynamic> result) {
    final score = (result['readinessScore'] as num?)?.toInt() ?? 0;
    final topRole = result['topRole']?.toString() ?? 'Software Engineer';

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [_navy, Color(0xFF144272)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: _teal.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  _aiSource,
                  style: const TextStyle(
                    color: _teal,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const Spacer(),
              Text(
                '$score%',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 28,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            topRole,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 18,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            '${widget.skills.length} skills • ${widget.projects.length} projects analysed',
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.75),
              fontSize: 13,
            ),
          ),
          const SizedBox(height: 14),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: score / 100,
              minHeight: 8,
              backgroundColor: Colors.white.withValues(alpha: 0.15),
              valueColor: const AlwaysStoppedAnimation(_teal),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionCard({
    required String title,
    required IconData icon,
    required Color iconColor,
    required List<String> items,
    required String emptyText,
  }) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: iconColor, size: 20),
              const SizedBox(width: 8),
              Text(
                title,
                style: const TextStyle(
                  color: _ink,
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (items.isEmpty)
            Text(
              emptyText,
              style: const TextStyle(color: _muted, fontSize: 13.5),
            )
          else
            ...items.map(
              (item) => Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('• ',
                        style: TextStyle(
                            color: _teal,
                            fontWeight: FontWeight.w800,
                            fontSize: 15)),
                    Expanded(
                      child: Text(
                        item,
                        style: const TextStyle(
                          color: _ink,
                          fontSize: 13.5,
                          height: 1.4,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
