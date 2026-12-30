import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../authentication/login.dart';
import '../authentication/wrapper.dart';
import '../job/employer_company_profile_screen.dart';
import '../onboarding/onboarding_screen.dart';

class RoleSelectionScreen extends StatelessWidget {
  const RoleSelectionScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF7F9FC),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 32, 24, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Welcome to Sopaan',
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF0B1220),
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Choose how you want to continue',
                style: TextStyle(
                  fontSize: 15,
                  color: Color(0xFF667085),
                ),
              ),
              const SizedBox(height: 32),
              _RoleCard(
                icon: Icons.person_search_rounded,
                title: 'I am looking for a job',
                subtitle:
                'Build your AI CV, analyze skill gaps, and apply to jobs, internships, and freelance gigs.',
                accent: const Color(0xFF14B8A6),
                bgTint: const Color(0xFFE8FAF7),
                onTap: () {
                  Wrapper.employerMode = false;
                  Get.off(() => const OnboardingScreen());
                },
              ),
              const SizedBox(height: 16),
              _RoleCard(
                icon: Icons.business_center_rounded,
                title: 'I am an employer looking to hire',
                subtitle:
                'Create your company profile, post jobs with deadlines, and review applicants.',
                accent: const Color(0xFF5B6CFF),
                bgTint: const Color(0xFFEEF0FF),
                onTap: () {
                  Wrapper.employerMode = true;
                  final user = FirebaseAuth.instance.currentUser;
                  if (user != null && user.emailVerified) {
                    Get.off(() => const EmployerCompanyProfileScreen());
                  } else {
                    Get.to(() => const LoginScreen());
                  }
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RoleCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final Color accent;
  final Color bgTint;
  final VoidCallback onTap;

  const _RoleCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.accent,
    required this.bgTint,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: const Color(0xFFE5E7EB), width: 1.5),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              width: 54,
              height: 54,
              decoration: BoxDecoration(
                color: bgTint,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(icon, size: 28, color: accent),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF0B1220),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      fontSize: 12.5,
                      height: 1.4,
                      color: Color(0xFF667085),
                    ),
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right_rounded, color: Color(0xFF94A3B8)),
          ],
        ),
      ),
    );
  }
}