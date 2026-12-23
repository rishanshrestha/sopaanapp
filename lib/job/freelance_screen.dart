import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import '../cv_builder_screens/job_cv_improvement_screen.dart';
import '../view/model/job_model.dart';

import 'match_badge.dart';

class FreelanceScreen extends StatelessWidget {
  const FreelanceScreen({
    super.key,
    required this.stream,
    required this.onApply,
    this.search,
  });

  final Stream<List<Map<String, dynamic>>> stream;
  final Future<void> Function(Map<String, dynamic> gig) onApply;
  final ValueListenable<String>? search;

  static final ValueNotifier<String> _noSearch = ValueNotifier<String>('');

  static List<Map<String, dynamic>> _filter(
      List<Map<String, dynamic>> items, String q) {
    final s = q.trim().toLowerCase();
    if (s.isEmpty) return items;
    return items.where((m) {
      final skills = m['skills'] is List ? (m['skills'] as List).join(' ') : m['skills'];
      final text = [m['title'], m['organization'], m['location'], m['description'], skills]
          .map((e) => (e ?? '').toString().toLowerCase())
          .join(' ');
      return text.contains(s);
    }).toList();
  }

  Widget _noMatch() => const Center(
    child: Text(
      'No results match your search.',
      style: TextStyle(fontSize: 13, color: Color(0xFF667085)),
    ),
  );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF7F9FC),
      body: StreamBuilder<List<Map<String, dynamic>>>(
        stream: stream,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(color: Color(0xFF16B8A6)),
            );
          }

          final all = snapshot.data ?? [];

          if (all.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 32),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text('💻', style: TextStyle(fontSize: 44)),
                    const SizedBox(height: 12),
                    const Text(
                      'No Freelance Gigs Yet',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF111827),
                      ),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Freelance projects published by the admin will appear here in real time.',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 13, color: Color(0xFF667085)),
                    ),
                  ],
                ),
              ),
            );
          }

          return ValueListenableBuilder<String>(
            valueListenable: search ?? _noSearch,
            builder: (context, q, _) {
              final gigs = _filter(all, q);
              if (gigs.isEmpty) return _noMatch();
              return ListView.separated(
                padding: const EdgeInsets.all(16),
                itemCount: gigs.length,
                separatorBuilder: (_, _) => const SizedBox(height: 12),
                itemBuilder: (context, index) {
                  final gig = gigs[index];
                  final title = (gig['title'] ?? 'Freelance Project').toString();
                  final budget = (gig['budget'] ?? 'Negotiable').toString();
                  final rawSkills = gig['skills'];
                  final skills = rawSkills is List
                      ? rawSkills.map((e) => e.toString()).toList()
                      : (rawSkills?.toString().split(',') ?? <String>[]);
                  final duration = (gig['duration'] ?? '').toString();
                  final desc = (gig['description'] ?? '').toString();

                  return Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: const Color(0xFFF0F2F5)),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.04),
                          blurRadius: 8,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Text(
                                title,
                                style: const TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFF0B1220),
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              budget,
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF16B8A6),
                              ),
                            ),
                          ],
                        ),
                        if (duration.isNotEmpty) ...[
                          const SizedBox(height: 4),
                          Text(
                            'Duration: $duration',
                            style: const TextStyle(color: Color(0xFF667085), fontSize: 12),
                          ),
                        ],
                        if (desc.isNotEmpty) ...[
                          const SizedBox(height: 6),
                          Text(
                            desc,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(color: Color(0xFF374151), fontSize: 13),
                          ),
                        ],
                        if (skills.isNotEmpty) ...[
                          const SizedBox(height: 10),
                          Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            children: skills.map((s) {
                              return Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFF7F9FC),
                                  borderRadius: BorderRadius.circular(100),
                                  border: Border.all(color: const Color(0xFFE5E7EB)),
                                ),
                                child: Text(
                                  s.trim(),
                                  style: const TextStyle(
                                    fontSize: 11,
                                    color: Color(0xFF374151),
                                  ),
                                ),
                              );
                            }).toList(),
                          ),
                        ],
                        if (gig['matchScore'] != null) ...[
                          const SizedBox(height: 10),
                          MatchBadge(gig['matchScore'] as int?),
                        ],
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: OutlinedButton.icon(
                                onPressed: () {
                                  final job = JobModel.fromMap({
                                    ...gig,
                                    'company': gig['client'] ?? 'Freelance Client',
                                    'type': 'Freelance',
                                    'requirements': skills,
                                  });
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) =>
                                          JobCvImprovementScreen(job: job),
                                    ),
                                  );
                                },
                                icon: const Icon(Icons.auto_awesome,
                                    size: 16, color: Color(0xFF5B6CFF)),
                                label: const Text(
                                  'Improve CV',
                                  style: TextStyle(color: Color(0xFF5B6CFF)),
                                ),
                                style: OutlinedButton.styleFrom(
                                  side: const BorderSide(
                                      color: Color(0xFF5B6CFF)),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: OutlinedButton(
                                onPressed: gig['applied'] == true
                                    ? null
                                    : () => onApply(gig),
                                style: OutlinedButton.styleFrom(
                                  side: const BorderSide(
                                      color: Color(0xFF16B8A6)),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                ),
                                child: Text(
                                  gig['applied'] == true
                                      ? 'Applied'
                                      : 'Apply for Project',
                                  style: const TextStyle(
                                      color: Color(0xFF16B8A6)),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  );
                },
              );
            },
          );
        },
      ),
    );
  }
}