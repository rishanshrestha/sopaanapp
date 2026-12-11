import 'package:flutter/material.dart';
import '../view/model/job_filter_model.dart';
import '../view/model/job_model.dart';
import '../view/repo/job_repository.dart';

class AllJobsView extends StatelessWidget {
  final JobFilterModel filter;
  final JobRepository repo;

  const AllJobsView({
    super.key,
    required this.filter,
    required this.repo,
  });

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<JobModel>>(
      stream: repo.streamJobs(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting &&
            !snapshot.hasData) {
          return const Center(
            child: CircularProgressIndicator(color: Color(0xFF14B8A6)),
          );
        }

        final rawJobs = snapshot.data ?? [];
        final filteredJobs = repo.filterJobs(rawJobs, filter);

        if (filteredJobs.isEmpty) {
          return _buildEmptyState(context);
        }

        return ListView.builder(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
          itemCount: filteredJobs.length,
          itemBuilder: (context, index) {
            final job = filteredJobs[index];
            return _buildJobCard(context, job);
          },
        );
      },
    );
  }

  Widget _buildJobCard(BuildContext context, JobModel job) {
    const ink = Color(0xFF0B1220);
    const muted = Color(0xFF667085);
    const teal = Color(0xFF14B8A6);

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.03),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: InkWell(
        onTap: () => _showJobDetails(context, job),
        borderRadius: BorderRadius.circular(18),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ── ROW 1: TITLE & BOOKMARK ─────────────────────────
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: const Color(0xFFE6F9F7),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      Icons.business_center_rounded,
                      color: teal,
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          job.title,
                          style: const TextStyle(
                            fontSize: 15.5,
                            fontWeight: FontWeight.w700,
                            color: ink,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${job.company} • ${job.location}',
                          style: const TextStyle(fontSize: 12.5, color: muted),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: Icon(
                      job.isSaved
                          ? Icons.bookmark_rounded
                          : Icons.bookmark_border_rounded,
                      color: job.isSaved ? teal : muted,
                    ),
                    onPressed: () {
                      repo.toggleSaveJob(job.id, job.isSaved);
                    },
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // ── ROW 2: CHIPS (Type, Level, Salary) ──────────────
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  _chip(job.type, const Color(0xFFEFF6FF), const Color(0xFF2563EB)),
                  _chip(job.experienceLevel, const Color(0xFFF1F5F9), muted),
                  if (job.salaryText.isNotEmpty)
                    _chip(job.salaryText, const Color(0xFFECFDF5), const Color(0xFF059669)),
                ],
              ),
              const SizedBox(height: 12),

              // ── ROW 3: SKILLS ────────────────────────────────────
              if (job.requirements.isNotEmpty) ...[
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: job.requirements.take(4).map((skill) {
                    return Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF8FAFC),
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(color: const Color(0xFFE2E8F0)),
                      ),
                      child: Text(
                        skill,
                        style: const TextStyle(fontSize: 11.5, color: Color(0xFF475569)),
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 12),
              ],

              // ── ROW 4: MATCH SCORE & POSTED DATE ───────────────
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.auto_awesome, size: 14, color: teal),
                      const SizedBox(width: 4),
                      Text(
                        '${job.matchScore}% Match',
                        style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: teal,
                        ),
                      ),
                    ],
                  ),
                  Text(
                    job.postedDate,
                    style: const TextStyle(fontSize: 11.5, color: muted),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _chip(String label, Color bg, Color text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        label,
        style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: text),
      ),
    );
  }

  Widget _buildEmptyState(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.filter_alt_off_rounded, size: 48, color: Color(0xFF94A3B8)),
            const SizedBox(height: 12),
            const Text(
              'No jobs match your filter criteria',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: Color(0xFF0B1220),
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              'Try relaxing your location, job type, or salary range filters.',
              style: TextStyle(fontSize: 13, color: Color(0xFF667085)),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  void _showJobDetails(BuildContext context, JobModel job) {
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
            maxHeight: MediaQuery.of(ctx).size.height * 0.85,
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
                        job.title,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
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
                Text(
                  '${job.company} • ${job.location}',
                  style: const TextStyle(fontSize: 13, color: Color(0xFF667085)),
                ),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF8FAFC),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0xFFE2E8F0)),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.attach_money_rounded, size: 18, color: Color(0xFF14B8A6)),
                      const SizedBox(width: 4),
                      Text(
                        job.salaryText,
                        style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: Color(0xFF0B1220)),
                      ),
                      const Spacer(),
                      Text(
                        'Type: ${job.type}',
                        style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: Color(0xFF667085)),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                const Text(
                  'Job Description',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: Color(0xFF0B1220)),
                ),
                const SizedBox(height: 6),
                Text(
                  job.description,
                  style: const TextStyle(fontSize: 13, height: 1.45, color: Color(0xFF475569)),
                ),
                const SizedBox(height: 16),
                if (job.requirements.isNotEmpty) ...[
                  const Text(
                    'Required Skills & Qualifications',
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: Color(0xFF0B1220)),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: job.requirements.map((req) {
                      return Chip(
                        label: Text(req),
                        backgroundColor: const Color(0xFFE6F9F7),
                        side: BorderSide.none,
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 20),
                ],
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton(
                    onPressed: () {
                      Navigator.pop(ctx);
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('Application submitted for ${job.title}!'),
                          backgroundColor: const Color(0xFF14B8A6),
                        ),
                      );
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF0B1220),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: const Text(
                      'Apply Now',
                      style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700, color: Colors.white),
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
}
