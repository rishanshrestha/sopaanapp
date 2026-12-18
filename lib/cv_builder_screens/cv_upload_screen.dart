import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../model/cv_upload_model.dart';
import '../viewmodel/cv_upload_viewmodel.dart';

class CvUploadScreen extends StatefulWidget {
  const CvUploadScreen({super.key});

  @override
  State<CvUploadScreen> createState() => _CvUploadScreenState();
}

class _CvUploadScreenState extends State<CvUploadScreen> {
  final _formKey = GlobalKey<FormState>();
  final _fileNameCtrl = TextEditingController();
  final _urlCtrl = TextEditingController();
  final _targetRoleCtrl = TextEditingController();
  final _skillsCtrl = TextEditingController();
  final _projectsCtrl = TextEditingController();
  final _viewModel = CvUploadViewModel();

  @override
  void dispose() {
    _fileNameCtrl.dispose();
    _urlCtrl.dispose();
    _targetRoleCtrl.dispose();
    _skillsCtrl.dispose();
    _projectsCtrl.dispose();
    _viewModel.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    try {
      final skills = _skillsCtrl.text
          .split(',')
          .map((e) => e.trim())
          .where((e) => e.isNotEmpty)
          .toList();
      final projects = _projectsCtrl.text
          .split(',')
          .map((e) => e.trim())
          .where((e) => e.isNotEmpty)
          .toList();

      await _viewModel.uploadCv(
        CvUploadModel(
          fileName: _fileNameCtrl.text.trim(),
          url: _urlCtrl.text.trim(),
          targetRole: _targetRoleCtrl.text.trim(),
          skills: skills,
          projects: projects,
          uploadedBy: FirebaseAuth.instance.currentUser?.email ?? '',
        ),
      );

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('CV uploaded & analyzed!')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to save CV: $e')),
      );
    }
  }

  InputDecoration _dec(String label, String hint) {
    return InputDecoration(
      labelText: label,
      hintText: hint,
      filled: true,
      fillColor: Colors.white,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Color(0xFFE5E7EB)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Color(0xFFE5E7EB)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF7F9FC),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        title: const Text(
          'Upload CV',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: Color(0xFF0B1220),
          ),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextFormField(
                controller: _fileNameCtrl,
                decoration: _dec('CV Title / File Name', 'e.g. Resume_2026.pdf'),
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? 'Required' : null,
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _urlCtrl,
                keyboardType: TextInputType.url,
                decoration: _dec(
                  'CV PDF / Google Drive Link',
                  'https://drive.google.com/...',
                ),
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? 'Required' : null,
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _targetRoleCtrl,
                decoration: _dec('Target Role', 'e.g. Backend Developer'),
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _skillsCtrl,
                decoration:
                    _dec('Skills (comma-separated)', 'Python, Flutter, Docker'),
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _projectsCtrl,
                maxLines: 2,
                decoration: _dec(
                  'Projects (comma-separated)',
                  'Sopaan App, ML Career Analyzer',
                ),
              ),
              const SizedBox(height: 22),
              ListenableBuilder(
                listenable: _viewModel,
                builder: (context, _) {
                  final saving = _viewModel.isSaving;
                  final analysis = _viewModel.analysis;
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      ElevatedButton.icon(
                        onPressed: saving ? null : _submit,
                        icon: saving
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : const Icon(Icons.cloud_upload_outlined),
                        label: Text(
                            saving ? 'Uploading...' : 'Upload & Analyze CV'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF16B8A6),
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      ),
                      if (analysis != null) ...[
                        const SizedBox(height: 18),
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: const Color(0xFFE5E7EB)),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'ML Readiness Score: ${analysis['readiness_score'] ?? analysis['match_score'] ?? 0}%',
                                style: const TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w700,
                                  color: Color(0xFF0D7A6A),
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                'Matched: ${((analysis['matched_skills'] as List?) ?? []).join(', ')}',
                                style: const TextStyle(fontSize: 12),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Missing: ${((analysis['missing_skills'] as List?) ?? []).join(', ')}',
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: Color(0xFFB91C1C),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ],
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}
