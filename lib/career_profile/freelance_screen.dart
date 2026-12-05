import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class FreelanceScreen extends StatelessWidget {
  const FreelanceScreen({super.key});

  // Live list of open freelance gigs (same query FirestoreService used).
  Stream<List<Map<String, dynamic>>> _freelanceStream() {
    return FirebaseFirestore.instance
        .collection('freelance_projects')
        .where('status', whereIn: ['Open', 'Published', 'Active'])
        .snapshots()
        .map((snap) =>
        snap.docs.map((d) => {'id': d.id, ...d.data()}).toList());
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF7F9FC),
      appBar: AppBar(
        title: const Text('Freelance Gigs'),
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Color(0xFF111827)),
          onPressed: () => Navigator.maybePop(context),
        ),
      ),
      body: StreamBuilder<List<Map<String, dynamic>>>(
        stream: _freelanceStream(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(color: Color(0xFF16B8A6)),
            );
          }

          final gigs = snapshot.data ?? [];

          if (gigs.isEmpty) {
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
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton(
                        onPressed: () {
                          Get.snackbar(
                            'Proposal Submitted!',
                            'Your application for "$title" has been submitted.',
                            snackPosition: SnackPosition.BOTTOM,
                            backgroundColor: const Color(0xFF16B8A6),
                            colorText: Colors.white,
                            margin: const EdgeInsets.all(16),
                            borderRadius: 12,
                          );
                        },
                        style: OutlinedButton.styleFrom(
                          side: const BorderSide(color: Color(0xFF16B8A6)),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                        ),
                        child: const Text('Apply for Project', style: TextStyle(color: Color(0xFF16B8A6))),
                      ),
                    ),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }
}