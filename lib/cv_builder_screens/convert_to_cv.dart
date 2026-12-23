import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../components/custom_bottom_nav_bar.dart';
import '../services/cv_pdf_service.dart';
import '../view/model/cv_model.dart';

/// Standalone screen: pulls everything the user has added to their profile
/// (skills, projects, education, experience, certifications) from Firestore
/// (users/{uid}) and builds it into a CV, live. "Save CV" stores the CV in
/// the same `user_cvs` collection the existing CV builder uses.
class CVFromProfileScreen extends StatefulWidget {
  const CVFromProfileScreen({super.key});

  @override
  State<CVFromProfileScreen> createState() => _CVFromProfileScreenState();
}

class _CVFromProfileScreenState extends State<CVFromProfileScreen> {
  bool _saving = false;
  Map<String, dynamic>? _latestCv;

  DocumentReference<Map<String, dynamic>>? get _doc {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return null;
    return FirebaseFirestore.instance.collection('users').doc(uid);
  }

  // ── Reading helpers ────────────────────────────────────────────────────────
  List<String> _list(Map<String, dynamic> d, String key,
      {Pattern sep = ','}) {
    final raw = d[key];
    if (raw is List) {
      return raw
          .map((e) => e.toString().trim())
          .where((s) => s.isNotEmpty)
          .toList();
    }
    if (raw is String && raw.trim().isNotEmpty) {
      return raw
          .split(sep)
          .map((s) => s.trim())
          .where((s) => s.isNotEmpty)
          .toList();
    }
    return [];
  }

  String _str(Map<String, dynamic> d, List<String> keys) {
    for (final k in keys) {
      final v = d[k];
      if (v != null && v.toString().trim().isNotEmpty) {
        return v.toString().trim();
      }
    }
    return '';
  }

  String _name(Map<String, dynamic> d) {
    final saved = _str(d, ['displayName', 'fullName', 'name']);
    if (saved.isNotEmpty) return saved;
    final user = FirebaseAuth.instance.currentUser;
    final fb = user?.displayName?.trim() ?? '';
    if (fb.isNotEmpty) return fb;
    final email = user?.email ?? '';
    if (email.contains('@')) {
      final p = email.split('@').first;
      return p.isEmpty ? 'Your Name' : p[0].toUpperCase() + p.substring(1);
    }
    return 'Your Name';
  }

  /// Collects everything from the profile into one CV map.
  Map<String, dynamic> _buildCv(Map<String, dynamic> d) {
    var education = _list(d, 'educationItems', sep: '\n');
    if (education.isEmpty) {
      final single = _str(d, ['education', 'degree']);
      if (single.isNotEmpty) education = [single];
    }
    return {
      'fullName': _name(d),
      'email': FirebaseAuth.instance.currentUser?.email ?? _str(d, ['email']),
      'phone': _str(d, ['phone']),
      'location': _str(d, ['location', 'city']),
      'linkedin': _str(d, ['linkedin']),
      'github': _str(d, ['github']),
      'targetRole': _str(d, ['targetRole', 'careerRole', 'role']),
      'skillList': _list(d, 'skills'),
      'educationItems': education,
      'projectItems': _list(d, 'projects', sep: '\n'),
      'experienceItems': _list(d, 'experience', sep: '\n'),
      'certificationItems': _list(d, 'certifications', sep: '\n'),
    };
  }

  // ── Saving ────────────────────────────────────────────────────────────────
  Future<void> _save(Map<String, dynamic> cv) async {
    final doc = _doc;
    if (doc == null) {
      _snack('Please log in first.');
      return;
    }
    setState(() => _saving = true);
    try {
      final now = DateTime.now().toIso8601String();
      final uid = FirebaseAuth.instance.currentUser!.uid;
      String first(String key) {
        final l = cv[key] as List;
        return l.isEmpty ? '' : l.first.toString();
      }

      final data = {
        ...cv,
        'userId': uid,
        'userEmail': cv['email'],
        'userName': cv['fullName'],
        'skills': (cv['skillList'] as List).join(', '),
        'degree': first('educationItems'),
        'projectTitle': first('projectItems'),
        'experienceRole': first('experienceItems'),
        'certName': first('certificationItems'),
        'status': 'Active',
        'createdAt': now,
        'updatedAt': now,
      };

      await FirebaseFirestore.instance.collection('user_cvs').add(data);
      await doc.set({'lastCv': data, 'cvUpdatedAt': now},
          SetOptions(merge: true));
      if (mounted) _snack('CV saved!');
    } catch (e) {
      if (mounted) _snack('Could not save CV: $e');
    }
    if (mounted) setState(() => _saving = false);
  }

  void _snack(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  Widget _cvCard(Map<String, dynamic> cv) {
    final fullName = (cv['fullName'] ?? '').toString();
    final targetRole = (cv['targetRole'] ?? '').toString();
    final email = (cv['email'] ?? '').toString();
    final phone = (cv['phone'] ?? '').toString();
    final location = (cv['location'] ?? '').toString();
    final skillList = List<String>.from(cv['skillList'] ?? []);
    final educationItems = List<String>.from(cv['educationItems'] ?? []);
    final experienceItems = List<String>.from(cv['experienceItems'] ?? []);
    final projectItems = List<String>.from(cv['projectItems'] ?? []);
    final certificationItems =
        List<String>.from(cv['certificationItems'] ?? []);

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFE5EDF5)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Top gradient header
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(18),
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  Color(0xFF8BECE2),
                  Color(0xFFCFF7F3),
                  Color(0xFFF0FDFC),
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Container(
                      width: 68,
                      height: 68,
                      decoration: BoxDecoration(
                        color: const Color(0xFF14B8A6),
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 3),
                      ),
                      child: const Icon(
                        Icons.person_rounded,
                        size: 38,
                        color: Colors.white,
                      ),
                    ),
                    Positioned(
                      right: -2,
                      bottom: -2,
                      child: Container(
                        padding: const EdgeInsets.all(2),
                        decoration: const BoxDecoration(
                          color: Color(0xFF0F172A),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.verified_rounded,
                          size: 14,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        fullName.isNotEmpty ? fullName : 'Your Name',
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF0B1220),
                        ),
                      ),
                      if (targetRole.isNotEmpty) ...[
                        const SizedBox(height: 3),
                        Row(
                          children: [
                            const Icon(Icons.person_outline_rounded,
                                size: 14, color: Color(0xFF14B8A6)),
                            const SizedBox(width: 4),
                            Flexible(
                              child: Text(
                                targetRole,
                                style: const TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w700,
                                  color: Color(0xFF14B8A6),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                      if (email.isNotEmpty || phone.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Wrap(
                          spacing: 10,
                          runSpacing: 2,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            if (email.isNotEmpty)
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(Icons.email_outlined,
                                      size: 13, color: Color(0xFF1E293B)),
                                  const SizedBox(width: 4),
                                  Text(
                                    email,
                                    style: const TextStyle(
                                      fontSize: 11.5,
                                      color: Color(0xFF1E293B),
                                    ),
                                  ),
                                ],
                              ),
                            if (phone.isNotEmpty)
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(Icons.phone_outlined,
                                      size: 13, color: Color(0xFF14B8A6)),
                                  const SizedBox(width: 4),
                                  Text(
                                    phone,
                                    style: const TextStyle(
                                      fontSize: 11.5,
                                      color: Color(0xFF1E293B),
                                    ),
                                  ),
                                ],
                              ),
                          ],
                        ),
                      ],
                      if (location.isNotEmpty) ...[
                        const SizedBox(height: 3),
                        Row(
                          children: [
                            const Icon(Icons.location_on_outlined,
                                size: 13, color: Color(0xFF14B8A6)),
                            const SizedBox(width: 4),
                            Flexible(
                              child: Text(
                                location,
                                style: const TextStyle(
                                  fontSize: 11.5,
                                  color: Color(0xFF1E293B),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),

          // Body sections
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 16, 18, 18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _styledSectionHeader(Icons.star_rounded, 'SKILLS'),
                const SizedBox(height: 10),
                if (skillList.isEmpty)
                  const Text('No skills added yet.',
                      style: TextStyle(fontSize: 12, color: Color(0xFF667085)))
                else
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: skillList
                        .map(
                          (s) => Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 6),
                            decoration: BoxDecoration(
                              color: const Color(0xFFF1F5F9),
                              borderRadius: BorderRadius.circular(18),
                            ),
                            child: Text(
                              s,
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                                color: Color(0xFF1E293B),
                              ),
                            ),
                          ),
                        )
                        .toList(),
                  ),

                const SizedBox(height: 18),
                _styledSectionHeader(Icons.school_rounded, 'EDUCATION'),
                const SizedBox(height: 8),
                _styledItemList(
                  educationItems,
                  Icons.account_balance_rounded,
                  'No education added yet.',
                ),

                const SizedBox(height: 16),
                _styledSectionHeader(Icons.work_rounded, 'EXPERIENCE'),
                const SizedBox(height: 8),
                _styledItemList(
                  experienceItems,
                  Icons.calendar_today_rounded,
                  'No experience added yet.',
                ),

                const SizedBox(height: 16),
                _styledSectionHeader(Icons.rocket_launch_rounded, 'PROJECTS'),
                const SizedBox(height: 8),
                if (projectItems.isEmpty)
                  const Center(
                    child: Padding(
                      padding: EdgeInsets.symmetric(vertical: 10),
                      child: Column(
                        children: [
                          Icon(Icons.laptop_mac_rounded,
                              size: 36, color: Color(0xFFCBD5E1)),
                          SizedBox(height: 6),
                          Text(
                            'No projects added yet.',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF0B1220),
                            ),
                          ),
                          SizedBox(height: 2),
                          Text(
                            'Add your projects to showcase your work',
                            style: TextStyle(
                              fontSize: 11.5,
                              color: Color(0xFF667085),
                            ),
                          ),
                        ],
                      ),
                    ),
                  )
                else
                  _styledItemList(
                    projectItems,
                    Icons.code_rounded,
                    'No projects added yet.',
                  ),

                const SizedBox(height: 16),
                _styledSectionHeader(
                    Icons.workspace_premium_rounded, 'CERTIFICATIONS'),
                const SizedBox(height: 8),
                _styledItemList(
                  certificationItems,
                  Icons.emoji_events_rounded,
                  'No certifications added yet.',
                ),

                const SizedBox(height: 18),
                // ── EXPORT & SHARE CV ACTION BUTTONS ─────────────────
                Row(
                  children: [
                    Expanded(
                      child: SizedBox(
                        height: 48,
                        child: ElevatedButton.icon(
                          onPressed: () {
                            final cvModel = CVModel.fromMap(cv);
                            CvPdfService.exportAndShareCvPdf(context, cvModel);
                          },
                          icon: const Icon(Icons.share_rounded, size: 18, color: Colors.white),
                          label: const Text(
                            'Export & Share',
                            style: TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                            ),
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF14B8A6),
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    SizedBox(
                      height: 48,
                      child: ElevatedButton.icon(
                        onPressed: () {
                          final cvModel = CVModel.fromMap(cv);
                          CvPdfService.previewAndPrintCvPdf(context, cvModel);
                        },
                        icon: const Icon(Icons.print_rounded, size: 18, color: Color(0xFF0F172A)),
                        label: const Text(
                          'Preview',
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF0F172A),
                          ),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFFF1F5F9),
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  height: 42,
                  child: TextButton.icon(
                    onPressed: _saving ? null : () => _save(cv),
                    icon: _saving
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Color(0xFF14B8A6),
                            ),
                          )
                        : const Icon(Icons.cloud_upload_outlined, size: 18, color: Color(0xFF14B8A6)),
                    label: Text(
                      _saving ? 'Saving...' : 'Save CV to Cloud',
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF14B8A6),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _styledSectionHeader(IconData icon, String title) {
    return Row(
      children: [
        Icon(icon, size: 18, color: const Color(0xFF14B8A6)),
        const SizedBox(width: 8),
        Text(
          title,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w800,
            letterSpacing: 0.6,
            color: Color(0xFF0B1220),
          ),
        ),
      ],
    );
  }

  Widget _styledItemList(
      List<String> items, IconData icon, String emptyText) {
    if (items.isEmpty) {
      return Text(emptyText,
          style: const TextStyle(fontSize: 12, color: Color(0xFF667085)));
    }
    return Column(
      children: items
          .map(
            (item) => Container(
              width: double.infinity,
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: const Color(0xFFEEF8F7),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  Icon(icon, size: 17, color: const Color(0xFF14B8A6)),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      item,
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w500,
                        color: Color(0xFF0B1220),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          )
          .toList(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final doc = _doc;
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
        title: const Text(
          'My CV',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: Color(0xFF0B1220),
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.close_rounded, color: Color(0xFF111827)),
            tooltip: 'Back to Career Documents',
            onPressed: () => Navigator.maybePop(context),
          ),
        ],
      ),
      bottomNavigationBar: const CustomBottomNavBar(currentIndex: 3),
      body: doc == null
          ? const Center(child: Text('Please log in first.'))
          : StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
              stream: doc.snapshots(),
              builder: (context, snap) {
                if (snap.connectionState == ConnectionState.waiting &&
                    _latestCv == null) {
                  return const Center(
                    child: CircularProgressIndicator(color: Color(0xFF14B8A6)),
                  );
                }

                final profile = snap.data?.data() ?? {};
                final cv = _buildCv(profile);
                _latestCv = cv;

                return SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
                  child: Column(
                    children: [
                      _cvCard(cv),
                    ],
                  ),
                );
              },
            ),
    );
  }
}
