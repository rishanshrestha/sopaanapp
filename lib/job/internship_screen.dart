import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import '../cv_builder_screens/job_cv_improvement_screen.dart';
import '../view/model/job_model.dart';

import 'match_badge.dart';

class InternshipsScreen extends StatelessWidget {
  const InternshipsScreen({super.key, required this.stream, this.search});

  final Stream<List<Map<String, dynamic>>> stream;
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

  // ── Details sheet (replaces JobDetailScreen until that screen is merged) ──
  void _showDetails(
      BuildContext context, {
        required String title,
        required String org,
        required String location,
        required String duration,
        required String stipend,
        required String description,
        required String requirements,
        required List<String> skills,
      }) {
    Widget section(String label, String text) => Padding(
      padding: const EdgeInsets.only(top: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: Color(0xFF0B1220),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            text,
            style: const TextStyle(
              fontSize: 13,
              height: 1.45,
              color: Color(0xFF667085),
            ),
          ),
        ],
      ),
    );

    final cleanSkills =
    skills.map((s) => s.trim()).where((s) => s.isNotEmpty).toList();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => SafeArea(
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(ctx).size.height * 0.8,
          ),
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        title,
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF0B1220),
                        ),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close_rounded),
                      onPressed: () => Navigator.pop(ctx),
                    ),
                  ],
                ),
                if (org.isNotEmpty)
                  Text(
                    '$org • $location',
                    style: const TextStyle(
                      fontSize: 12.5,
                      color: Color(0xFF667085),
                    ),
                  )
                else
                  Text(
                    location,
                    style: const TextStyle(
                      fontSize: 12.5,
                      color: Color(0xFF667085),
                    ),
                  ),
                const SizedBox(height: 10),
                Text(
                  '$duration  ·  $stipend',
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF16B8A6),
                  ),
                ),
                if (description.isNotEmpty) section('About the role', description),
                if (requirements.isNotEmpty)
                  section('Requirements', requirements),
                if (cleanSkills.isNotEmpty) ...[
                  const SizedBox(height: 14),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: cleanSkills.map((s) {
                      return Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF7F9FC),
                          borderRadius: BorderRadius.circular(100),
                          border: Border.all(color: const Color(0xFFE5E7EB)),
                        ),
                        child: Text(
                          s,
                          style: const TextStyle(
                            fontSize: 12,
                            color: Color(0xFF374151),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ],
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  height: 46,
                  child: OutlinedButton.icon(
                    onPressed: () {
                      Navigator.pop(ctx);
                      final job = JobModel(
                        id: title.toLowerCase().replaceAll(' ', '_'),
                        title: title,
                        company: org,
                        location: location,
                        type: 'Internship',
                        salaryText: stipend,
                        requirements: cleanSkills,
                        description: description.isNotEmpty
                            ? description
                            : requirements,
                      );
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => JobCvImprovementScreen(job: job),
                        ),
                      );
                    },
                    icon: const Icon(Icons.auto_awesome,
                        size: 18, color: Color(0xFF16B8A6)),
                    label: const Text(
                      'Improve CV for Internship',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF16B8A6),
                      ),
                    ),
                    style: OutlinedButton.styleFrom(
                      side: const BorderSide(color: Color(0xFF16B8A6)),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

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
                    const Text('🎓', style: TextStyle(fontSize: 44)),
                    const SizedBox(height: 12),
                    const Text(
                      'No Internships Listed Yet',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF111827),
                      ),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Opportunities published by the admin will appear here in real time.',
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
              final internships = _filter(all, q);
              if (internships.isEmpty) return _noMatch();
              return ListView.separated(
                padding: const EdgeInsets.all(16),
                itemCount: internships.length,
                separatorBuilder: (_, _) => const SizedBox(height: 12),
                itemBuilder: (context, index) {
                  final item = internships[index];
                  final title = item['title'] ?? 'Internship Opportunity';
                  final org = item['organization'] ?? item['company'] ?? '';
                  final duration = item['duration'] ?? 'Flexible';
                  final stipend = item['stipend'] ?? 'Competitive';
                  final location = item['location'] ?? 'Nepal';
                  final matchScore = item['matchScore'] as int?;
                  final rawSkills = item['skills'];
                  final skills = rawSkills is List
                      ? rawSkills.cast<String>()
                      : (rawSkills?.toString().split(',') ?? <String>[]);

                  return InkWell(
                    onTap: () => _showDetails(
                      context,
                      title: title.toString(),
                      org: org.toString(),
                      location: location.toString(),
                      duration: duration.toString(),
                      stipend: stipend.toString(),
                      description: (item['description'] ?? '').toString(),
                      requirements: (item['requirements'] ?? '').toString(),
                      skills: skills,
                    ),
                    borderRadius: BorderRadius.circular(16),
                    child: Container(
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
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFFFF7ED),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  duration,
                                  style: const TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.bold,
                                    color: Color(0xFF92400E),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          if (org.isNotEmpty) ...[
                            const SizedBox(height: 4),
                            Text(
                              '$org • $location',
                              style: const TextStyle(
                                fontSize: 12.5,
                                color: Color(0xFF667085),
                              ),
                            ),
                          ],
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              Text(
                                stipend,
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 12.5,
                                  color: Color(0xFF16B8A6),
                                ),
                              ),
                              const Spacer(),
                              MatchBadge(matchScore),
                              const SizedBox(width: 6),
                              const Icon(Icons.chevron_right, size: 18, color: Color(0xFF9CA3AF)),
                            ],
                          ),
                          if (skills.isNotEmpty) ...[
                            const SizedBox(height: 10),
                            Wrap(
                              spacing: 6,
                              runSpacing: 6,
                              children: skills.take(3).map((s) {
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
                        ],
                      ),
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