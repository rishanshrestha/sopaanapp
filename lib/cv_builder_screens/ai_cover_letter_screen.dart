import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:open_filex/open_filex.dart';
import 'package:path_provider/path_provider.dart';

import '../viewmodel/cover_letter_viewmodel.dart';

class AiCoverLetterScreen extends StatefulWidget {
  const AiCoverLetterScreen({super.key});

  @override
  State<AiCoverLetterScreen> createState() => _AiCoverLetterScreenState();
}

class _AiCoverLetterScreenState extends State<AiCoverLetterScreen> {
  final _viewModel = CoverLetterViewModel();

  String _fullName = '';
  String _jobTitle = '';
  final String _company = '';
  String _location = '';
  List<String> _skills = const [];
  List<String> _projects = const [];

  @override
  void initState() {
    super.initState();
    _viewModel.loadSaved();
    _loadUserCvProfile();
  }

  Future<void> _loadUserCvProfile() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    final doc = await FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid)
        .get();
    final data = doc.data();
    if (data == null || !mounted) return;

    final cv = (data['lastCv'] is Map<String, dynamic>)
        ? data['lastCv'] as Map<String, dynamic>
        : (data['cv'] is Map<String, dynamic>
            ? data['cv'] as Map<String, dynamic>
            : <String, dynamic>{});

    List<String> toList(dynamic v) =>
        v is List ? v.map((e) => e.toString()).where((e) => e.isNotEmpty).toList() : [];

    setState(() {
      _fullName = (data['displayName'] ??
              data['fullName'] ??
              data['name'] ??
              user.displayName ??
              'Candidate')
          .toString();
      _jobTitle = (cv['targetRole'] ??
              data['targetRole'] ??
              data['role'] ??
              'Backend Developer Intern')
          .toString();
      _location = (cv['location'] ?? data['location'] ?? 'Kathmandu').toString();
      _skills = toList(cv['skills']).isNotEmpty
          ? toList(cv['skills'])
          : toList(data['skills']);
      _projects = toList(cv['projects']).isNotEmpty
          ? toList(cv['projects'])
          : toList(data['projects']);
    });
  }

  @override
  void dispose() {
    _viewModel.dispose();
    super.dispose();
  }

  Future<void> _generate() async {
    await _viewModel.generate(
      fullName: _fullName,
      jobTitle: _jobTitle,
      company: _company,
      tone: 'Professional',
      skills: _skills,
      projects: _projects,
    );
  }

  Future<void> _editLetter(String currentContent) async {
    final ctrl = TextEditingController(text: currentContent);
    final updated = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Edit Cover Letter'),
        content: TextField(
          controller: ctrl,
          maxLines: 12,
          decoration: const InputDecoration(
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, ctrl.text),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF16B8A6),
              foregroundColor: Colors.white,
            ),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    ctrl.dispose();

    if (updated == null || updated.trim().isEmpty) return;
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid != null) {
      await FirebaseFirestore.instance.collection('users').doc(uid).set({
        'coverLetter': {
          'jobTitle': _jobTitle,
          'company': _company,
          'tone': 'Professional',
          'content': updated.trim(),
        },
        'coverLetterUpdatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
      await _viewModel.loadSaved();
    }
  }

  Future<void> _exportLetter(String content) async {
    final dir = await getTemporaryDirectory();
    final file = File('${dir.path}/cover_letter.txt');
    await file.writeAsString(content, flush: true);
    await OpenFilex.open(file.path);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF7F9FC),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Color(0xFF0B1220)),
          onPressed: () => Navigator.maybePop(context),
        ),
        title: const Text(
          'Cover Letter',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: Color(0xFF0B1220),
          ),
        ),
      ),
      body: ListenableBuilder(
        listenable: _viewModel,
        builder: (context, _) {
          final letter = _viewModel.coverLetter;
          return SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // For Job card
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: const Color(0xFFF0F2F5)),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.03),
                        blurRadius: 10,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'For Job',
                        style: TextStyle(
                          fontSize: 12,
                          color: Color(0xFF667085),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        _jobTitle,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF0B1220),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '$_company · $_location',
                        style: const TextStyle(
                          fontSize: 13,
                          color: Color(0xFF667085),
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 14),

                // Sopaan AI info box
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: const Color(0xFFEEF0FF),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: const Color(0xFFD6DCFF)),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: const Color(0xFF4F5FEF),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(
                          Icons.auto_awesome,
                          color: Colors.white,
                          size: 18,
                        ),
                      ),
                      const SizedBox(width: 12),
                      const Expanded(
                        child: Text(
                          'Sopaan AI will create a tailored cover letter using your profile, skills, projects and the selected job requirements.',
                          style: TextStyle(
                            fontSize: 13,
                            height: 1.45,
                            color: Color(0xFF3B4FD6),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 16),

                // Gradient Generate Cover Letter button
                Container(
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFF4DB6AC), Color(0xFF5B6CFF)],
                    ),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: ElevatedButton.icon(
                    onPressed: _viewModel.isLoading ? null : _generate,
                    icon: _viewModel.isLoading
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Icon(Icons.auto_awesome, size: 18),
                    label: Text(
                      _viewModel.isLoading
                          ? 'Generating...'
                          : 'Generate Cover Letter',
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.transparent,
                      shadowColor: Colors.transparent,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 15),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                  ),
                ),

                if (_viewModel.error != null) ...[
                  const SizedBox(height: 12),
                  Text(
                    _viewModel.error!,
                    style: const TextStyle(color: Color(0xFFB91C1C)),
                  ),
                ],

                if (letter != null && letter.content.isNotEmpty) ...[
                  const SizedBox(height: 18),
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: const Color(0xFFE5E7EB)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text(
                              'Generated Cover Letter',
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFF0B1220),
                              ),
                            ),
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                IconButton(
                                  onPressed: () => _editLetter(letter.content),
                                  icon: const Icon(Icons.edit_outlined, size: 18),
                                  tooltip: 'Edit',
                                ),
                                IconButton(
                                  onPressed: () => _exportLetter(letter.content),
                                  icon: const Icon(Icons.download_outlined, size: 18),
                                  tooltip: 'Export',
                                ),
                                IconButton(
                                  onPressed: () async {
                                    await Clipboard.setData(
                                        ClipboardData(text: letter.content));
                                    if (!context.mounted) return;
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                          content: Text('Cover letter copied!')),
                                    );
                                  },
                                  icon: const Icon(Icons.copy, size: 18),
                                  tooltip: 'Copy',
                                ),
                              ],
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        SelectableText(
                          letter.content,
                          style: const TextStyle(
                            fontSize: 13.5,
                            height: 1.5,
                            color: Color(0xFF334155),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          );
        },
      ),
    );
  }
}
