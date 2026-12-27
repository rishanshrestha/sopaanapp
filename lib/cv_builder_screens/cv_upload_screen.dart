import 'dart:convert';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';

import '../model/cv_upload_model.dart';
import '../viewmodel/cv_upload_viewmodel.dart';
import 'analyse_cv_ai_screen.dart';

class CvUploadScreen extends StatefulWidget {
  const CvUploadScreen({super.key});

  @override
  State<CvUploadScreen> createState() => _CvUploadScreenState();
}

class _CvUploadScreenState extends State<CvUploadScreen> {
  final _formKey = GlobalKey<FormState>();

  final _viewModel = CvUploadViewModel();

  PlatformFile? _selectedFile;
  bool _uploading = false;

  @override
  void dispose() {
    _viewModel.dispose();
    super.dispose();
  }

  // Select CV PDF directly from device
  Future<void> _pickCv() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['pdf'],
        withData: true,
      );

      if (result == null) return;

      final file = result.files.single;

      if (file.size > 10 * 1024 * 1024) {
        _showMessage('PDF must be smaller than 10 MB.');
        return;
      }

      if (file.bytes == null) {
        _showMessage('Unable to read selected PDF.');
        return;
      }

      setState(() {
        _selectedFile = file;
      });
    } catch (e) {
      _showMessage('File selection failed: $e');
    }
  }

  // Upload PDF to Firebase Storage
  Future<String> _uploadToFirebase() async {
    final file = _selectedFile!;

    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      throw Exception('Please login before uploading your CV.');
    }

    final fileName = '${DateTime.now().millisecondsSinceEpoch}_${file.name}';

    final storageRef =
        FirebaseStorage.instance.ref().child('cvs/${user.uid}/$fileName');

    final metadata = SettableMetadata(
      contentType: 'application/pdf',
    );

    try {
      final snapshot = await storageRef.putData(
        file.bytes!,
        metadata,
      );
      return await snapshot.ref.getDownloadURL();
    } on FirebaseException catch (e) {
      if (e.code == 'object-not-found') {
        // Fallback when Firebase Storage bucket is not provisioned:
        // store a data URI so Firestore & admin panel still receive the PDF.
        return 'data:application/pdf;base64,${base64Encode(file.bytes!)}';
      }
      rethrow;
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    if (_selectedFile == null) {
      _showMessage('Please select your CV PDF first.');
      return;
    }

    setState(() => _uploading = true);

    try {
      // Upload selected PDF
      final downloadUrl = await _uploadToFirebase();

      // Save CV using existing ViewModel
      await _viewModel.uploadCv(
        CvUploadModel(
          fileName: _selectedFile!.name,
          url: downloadUrl,
          uploadedBy: FirebaseAuth.instance.currentUser?.email ?? '',
        ),
      );

      if (!mounted) return;

      _showMessage('CV uploaded and analyzed successfully!');
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => const AnalyseCvAiScreen(),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      _showMessage('CV upload failed: $e');
    } finally {
      if (mounted) {
        setState(() => _uploading = false);
      }
    }
  }

  void _showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  InputDecoration _dec(String label, String hint) {
    return InputDecoration(
      labelText: label,
      hintText: hint,
      filled: true,
      fillColor: Colors.white,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(
          color: Color(0xFFE5E7EB),
        ),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(
          color: Color(0xFFE5E7EB),
        ),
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
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Color(0xFF0B1220)),
          onPressed: () => Navigator.maybePop(context),
        ),
        title: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Upload CV',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: Color(0xFF0B1220),
              ),
            ),
            Text(
              'PDF up to 10 MB — analyzed with AI',
              style: TextStyle(fontSize: 12, color: Color(0xFF667085)),
            ),
          ],
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // File picker
              const Text(
                'Select Your CV',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 10),
              InkWell(
                onTap: _uploading ? null : _pickCv,
                borderRadius: BorderRadius.circular(18),
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 20),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF0FBF9),
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: const Color(0xFF99E6D8),
                      width: 1.5,
                    ),
                  ),
                  child: Column(
                    children: [
                      Container(
                        width: 52,
                        height: 52,
                        decoration: BoxDecoration(
                          color: const Color(0xFF16B8A6),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: const Icon(
                          Icons.cloud_upload_outlined,
                          size: 28,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        _selectedFile == null
                            ? 'Tap to Browse PDF'
                            : 'Change CV File',
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 15.5,
                          color: Color(0xFF0B1220),
                        ),
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'Supports PDF files up to 10 MB',
                        style: TextStyle(
                          fontSize: 12.5,
                          color: Color(0xFF667085),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              if (_selectedFile != null) ...[
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: const Color(0xFFE8F8F5),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.picture_as_pdf,
                        color: Colors.red,
                        size: 32,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _selectedFile!.name,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            Text(
                              '${(_selectedFile!.size / 1024 / 1024).toStringAsFixed(2)} MB',
                              style: const TextStyle(
                                fontSize: 12,
                                color: Colors.grey,
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        onPressed: _uploading
                            ? null
                            : () {
                                setState(() {
                                  _selectedFile = null;
                                });
                              },
                        icon: const Icon(
                          Icons.close,
                          color: Colors.red,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 18),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: const Color(0xFFF0F2F5)),
                ),
                child: const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'What we analyze',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF0B1220),
                      ),
                    ),
                    SizedBox(height: 10),
                    Row(
                      children: [
                        Icon(Icons.check_circle_outline,
                            size: 16, color: Color(0xFF16B8A6)),
                        SizedBox(width: 8),
                        Text('Skills & keyword match',
                            style: TextStyle(fontSize: 13, color: Color(0xFF475467))),
                      ],
                    ),
                    SizedBox(height: 6),
                    Row(
                      children: [
                        Icon(Icons.check_circle_outline,
                            size: 16, color: Color(0xFF16B8A6)),
                        SizedBox(width: 8),
                        Text('ATS compatibility & readiness score',
                            style: TextStyle(fontSize: 13, color: Color(0xFF475467))),
                      ],
                    ),
                    SizedBox(height: 6),
                    Row(
                      children: [
                        Icon(Icons.check_circle_outline,
                            size: 16, color: Color(0xFF16B8A6)),
                        SizedBox(width: 8),
                        Text('Actionable improvement tips',
                            style: TextStyle(fontSize: 13, color: Color(0xFF475467))),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 22),
              ListenableBuilder(
                listenable: _viewModel,
                builder: (context, _) {
                  final saving = _viewModel.isSaving;
                  final loading = _uploading || saving;

                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Container(
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [Color(0xFF16B8A6), Color(0xFF5B6CFF)],
                          ),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: ElevatedButton.icon(
                          onPressed: loading ? null : _submit,
                          icon: loading
                              ? const SizedBox(
                                  height: 18,
                                  width: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : const Icon(
                                  Icons.cloud_upload_outlined,
                                ),
                          label: Text(
                            loading
                                ? 'Uploading & Analyzing...'
                                : 'Upload & Analyze CV',
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.transparent,
                            shadowColor: Colors.transparent,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(
                              vertical: 15,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                        ),
                      ),
                      if (_viewModel.analysis != null) ...[
                        const SizedBox(height: 18),
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: const Color(0xFFE5E7EB),
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'ML Readiness Score: '
                                '${_viewModel.analysis!['readiness_score'] ?? _viewModel.analysis!['match_score'] ?? 0}%',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  color: Color(0xFF0D7A6A),
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                'Matched: ${((_viewModel.analysis!['matched_skills'] as List?) ?? []).join(', ')}',
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Missing: ${((_viewModel.analysis!['missing_skills'] as List?) ?? []).join(', ')}',
                                style: const TextStyle(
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
