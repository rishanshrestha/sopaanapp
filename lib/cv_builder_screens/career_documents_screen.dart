import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../components/custom_bottom_nav_bar.dart';
import '../viewmodel/build_my_cv_viewmodel.dart';
import 'build_my_cv_screen.dart';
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