import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../components/custom_bottom_nav_bar.dart';
import '../viewmodel/build_my_cv_viewmodel.dart';
import 'build_my_cv_screen.dart';
import 'ai_cover_letter_screen.dart';
import 'ai_summary_screen.dart';
import 'analyse_cv_ai_screen.dart';
import 'convert_to_cv.dart';
import 'cv_upload_screen.dart';


class CareerDocumentsScreen extends StatelessWidget {
  const CareerDocumentsScreen({super.key});

  Future<void> _openBuildMyCv(BuildContext context) async {
    final vm = CvBuilderViewModel();
    await vm.loadInitialCv();
    if (!context.mounted) return;

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => BuildMyCvScreen(
          fullName: vm.cv.fullName == 'Your Name' ? '' : vm.cv.fullName,
          email: vm.cv.email,
          phone: vm.cv.phone,
          location: vm.cv.location,
          linkedin: vm.cv.linkedin,
          github: vm.cv.github,
          professionalSummary: vm.cv.professionalSummary,
          skills: vm.cv.skills,
          educationItems: vm.cv.educationItems,
          projectItems: vm.cv.projectItems,
          experienceItems: vm.cv.experienceItems,
          certificationItems: vm.cv.certificationItems,
          onSave: (data) async {
            final ok = await vm.saveCv(data);
            if (!context.mounted) return;
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(
                  ok
                      ? (vm.successMessage ?? 'CV saved!')
                      : (vm.errorMessage ?? 'Could not save CV'),
                ),
              ),
            );
          },
          onAiSuggestions: (section) => vm.fetchAiSuggestions(section),
          onDownload: () async {
            final exported = await vm.downloadCv();
            if (!context.mounted || exported == null) return;
            await Clipboard.setData(ClipboardData(text: exported));
            if (!context.mounted) return;
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('CV saved & copied to clipboard!')),
            );
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF7F9FC),
      bottomNavigationBar: const CustomBottomNavBar(currentIndex: 3),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Career Documents',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF0B1220),
                ),
              ),
              const SizedBox(height: 4),
              const Text(
                'Build and improve your career materials',
                style: TextStyle(
                  fontSize: 13.5,
                  color: Color(0xFF667085),
                ),
              ),
              const SizedBox(height: 16),
              InkWell(
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const CvUploadScreen(),
                  ),
                ),
                borderRadius: BorderRadius.circular(16),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(vertical: 22),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF0FBF9),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: const Color(0xFF99E6D8),
                      width: 1.5,
                    ),
                  ),
                  child: Column(
                    children: [
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: const Color(0xFF42B39E),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(
                          Icons.upload_outlined,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 10),
                      const Text(
                        'Upload Your CV',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF0B1220),
                        ),
                      ),
                      const SizedBox(height: 2),
                      const Text(
                        'PDF or DOCX — we\'ll analyze it with AI',
                        style: TextStyle(
                          fontSize: 12,
                          color: Color(0xFF667085),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(
                    child: _MyCvCard(
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const CVFromProfileScreen(),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: BuildMyCvCard(
                      onTap: () => _openBuildMyCv(context),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
                stream: FirebaseAuth.instance.currentUser == null
                    ? null
                    : FirebaseFirestore.instance
                        .collection('users')
                        .doc(FirebaseAuth.instance.currentUser!.uid)
                        .snapshots(),
                builder: (context, snapshot) {
                  final data = snapshot.data?.data();
                  final analysis = data?['cvAnalysis'] is Map<String, dynamic>
                      ? data!['cvAnalysis'] as Map<String, dynamic>
                      : null;
                  final int score = (analysis?['readiness_score'] ??
                          analysis?['match_score'] ??
                          0) is int
                      ? (analysis?['readiness_score'] ??
                          analysis?['match_score'] ??
                          0) as int
                      : int.tryParse(
                              (analysis?['readiness_score'] ??
                                      analysis?['match_score'] ??
                                      '0')
                                  .toString()) ??
                          0;
                  final recs = analysis?['recommendations'] as List?;
                  final String summary = (recs != null && recs.isNotEmpty)
                      ? recs.first.toString()
                      : (score >= 75
                          ? 'Strong profile — a few improvements will boost it'
                          : 'Upload or analyze your CV to see your score');

                  return Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: const Color(0xFF0E172A),
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [Color(0xFF38B2AC), Color(0xFF6366F1)],
                            ),
                            borderRadius: BorderRadius.circular(100),
                          ),
                          child: const Text(
                            'Last Analysis',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                            ),
                          ),
                        ),
                        const SizedBox(height: 14),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '$score',
                                  style: const TextStyle(
                                    fontSize: 34,
                                    fontWeight: FontWeight.w800,
                                    color: Colors.white,
                                    height: 1,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                const Text(
                                  '/ 100',
                                  style: TextStyle(
                                    fontSize: 13,
                                    color: Color(0xFF94A3B8),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'CV Strength Score',
                                    style: TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w700,
                                      color: Colors.white,
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  ClipRRect(
                                    borderRadius: BorderRadius.circular(100),
                                    child: LinearProgressIndicator(
                                      value: (score / 100).clamp(0.0, 1.0),
                                      minHeight: 6,
                                      backgroundColor: const Color(0xFF1E293B),
                                      valueColor:
                                          const AlwaysStoppedAnimation<Color>(
                                        Color(0xFF38B2AC),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    summary,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: Color(0xFF94A3B8),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        SizedBox(
                          width: double.infinity,
                          child: OutlinedButton(
                            onPressed: () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => const AnalyseCvAiScreen(),
                              ),
                            ),
                            style: OutlinedButton.styleFrom(
                              backgroundColor: const Color(0xFF132A33),
                              foregroundColor: const Color(0xFF2DD4BF),
                              side: const BorderSide(color: Color(0xFF1F4E56)),
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            child: const Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(
                                  'View Full Analysis',
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                SizedBox(width: 6),
                                Icon(Icons.chevron_right, size: 18),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
              const SizedBox(height: 14),
              InkWell(
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const AnalyseCvAiScreen(),
                  ),
                ),
                borderRadius: BorderRadius.circular(18),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF2F4FF),
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: const Color(0xFFDDE2FF),
                      width: 1.5,
                    ),
                  ),
                  child: const Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        Icons.auto_awesome,
                        color: Color(0xFF0B1220),
                        size: 24,
                      ),
                      SizedBox(height: 14),
                      Text(
                        'AI Analyze CV',
                        style: TextStyle(
                          fontSize: 15.5,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF0B1220),
                        ),
                      ),
                      SizedBox(height: 4),
                      Text(
                        'Get your CV strength score',
                        style: TextStyle(
                          fontSize: 13,
                          color: Color(0xFF667085),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 14),
              InkWell(
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const AiCoverLetterScreen(),
                  ),
                ),
                borderRadius: BorderRadius.circular(18),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFF5F2),
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: const Color(0xFFFBDCD3),
                      width: 1.5,
                    ),
                  ),
                  child: const Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('✉️', style: TextStyle(fontSize: 22)),
                      SizedBox(height: 14),
                      Text(
                        'Cover Letter',
                        style: TextStyle(
                          fontSize: 15.5,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF0B1220),
                        ),
                      ),
                      SizedBox(height: 4),
                      Text(
                        'Tailored to a specific job',
                        style: TextStyle(
                          fontSize: 13,
                          color: Color(0xFF667085),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 14),
              InkWell(
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const AiSummaryScreen(),
                  ),
                ),
                borderRadius: BorderRadius.circular(18),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: const Color(0xFFECFBF6),
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: const Color(0xFFC8EDE2),
                      width: 1.5,
                    ),
                  ),
                  child: const Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        Icons.summarize_outlined,
                        color: Color(0xFF0D7A6A),
                        size: 24,
                      ),
                      SizedBox(height: 14),
                      Text(
                        'AI Professional Summary',
                        style: TextStyle(
                          fontSize: 15.5,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF0B1220),
                        ),
                      ),
                      SizedBox(height: 4),
                      Text(
                        'Generate a tailored summary for your CV',
                        style: TextStyle(
                          fontSize: 13,
                          color: Color(0xFF667085),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MyCvCard extends StatelessWidget {
  final VoidCallback onTap;

  const _MyCvCard({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(14),
        height: 136,
        decoration: BoxDecoration(
          color: const Color(0xFFE8FAF7),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: const Color(0xFF14B8A6).withValues(alpha: 0.25),
            width: 1.5,
          ),
        ),
        child: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              Icons.description_rounded,
              size: 26,
              color: Color(0xFF14B8A6),
            ),
            Spacer(),
            Text(
              'My CV',
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                color: Color(0xFF111827),
              ),
            ),
            SizedBox(height: 3),
            Text(
              'View & download your profile CV',
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 10.5,
                color: Color(0xFF667085),
                height: 1.25,
              ),
            ),
          ],
        ),
      ),
    );
  }
}