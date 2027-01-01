import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../viewmodel/professional_summary_viewmodel.dart';

class AiSummaryScreen extends StatefulWidget {
  const AiSummaryScreen({super.key});

  @override
  State<AiSummaryScreen> createState() => _AiSummaryScreenState();
}

class _AiSummaryScreenState extends State<AiSummaryScreen> {
  final _viewModel = ProfessionalSummaryViewModel();

  String _fullName = '';
  String _targetRole = '';
  List<String> _skills = const [];
  List<String> _projects = const [];
  List<String> _experience = const [];

  @override
  void initState() {
    super.initState();
    _viewModel.loadSaved();
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;
    final doc = await FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid)
        .get();
    final data = doc.data();
    if (data == null || !mounted) return;

    List<String> toList(dynamic v) =>
        v is List ? v.map((e) => e.toString()).where((e) => e.isNotEmpty).toList() : [];

    final cv = (data['lastCv'] is Map<String, dynamic>)
        ? data['lastCv'] as Map<String, dynamic>
        : (data['cv'] is Map<String, dynamic>
            ? data['cv'] as Map<String, dynamic>
            : <String, dynamic>{});

    setState(() {
      _fullName = (data['displayName'] ?? data['name'] ?? 'Candidate').toString();
      _targetRole = (cv['targetRole'] ?? data['targetRole'] ?? data['role'] ?? 'Software Developer').toString();
      _skills = toList(cv['skills']).isNotEmpty ? toList(cv['skills']) : toList(data['skills']);
      _projects = toList(cv['projects']).isNotEmpty ? toList(cv['projects']) : toList(data['projects']);
      _experience = toList(cv['experience']).isNotEmpty ? toList(cv['experience']) : toList(data['experience']);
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
      targetRole: _targetRole,
      skills: _skills,
      projects: _projects,
      experience: _experience,
    );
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
        title: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'AI Professional Summary',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: Color(0xFF0B1220),
              ),
            ),
            Text(
              'Medium Priority · Tailored from your profile',
              style: TextStyle(fontSize: 12, color: Color(0xFF667085)),
            ),
          ],
        ),
      ),
      body: ListenableBuilder(
        listenable: _viewModel,
        builder: (context, _) {
          final summary = _viewModel.summary;
          return SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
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
                      Text(
                        _targetRole,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF0B1220),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Skills: ${_skills.isEmpty ? 'Add skills in profile' : _skills.join(', ')}',
                        style: const TextStyle(fontSize: 12.5, color: Color(0xFF667085)),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                Container(
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFF16B8A6), Color(0xFF5B6CFF)],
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
                          : 'Generate Professional Summary',
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.transparent,
                      shadowColor: Colors.transparent,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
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
                if (summary != null && summary.isNotEmpty) ...[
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
                              'Generated Summary',
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFF0B1220),
                              ),
                            ),
                            IconButton(
                              onPressed: () async {
                                await Clipboard.setData(
                                    ClipboardData(text: summary));
                                if (!context.mounted) return;
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                      content: Text('Summary copied!')),
                                );
                              },
                              icon: const Icon(Icons.copy, size: 18),
                              tooltip: 'Copy',
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        SelectableText(
                          summary,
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
