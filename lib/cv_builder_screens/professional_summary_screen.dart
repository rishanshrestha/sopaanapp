import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class ProfessionalSummaryScreen extends StatefulWidget {
  final String initialSummary;
  final String fullName;
  final String targetRole;
  final List<String> skills;
  final List<String> experienceItems;
  final List<String> projectItems;
  final List<String> educationItems;
  final ValueChanged<String>? onSave;

  const ProfessionalSummaryScreen({
    super.key,
    this.initialSummary = '',
    this.fullName = '',
    this.targetRole = '',
    this.skills = const [],
    this.experienceItems = const [],
    this.projectItems = const [],
    this.educationItems = const [],
    this.onSave,
  });

  @override
  State<ProfessionalSummaryScreen> createState() =>
      _ProfessionalSummaryScreenState();
}

class _ProfessionalSummaryScreenState extends State<ProfessionalSummaryScreen> {
  late final TextEditingController _summaryController;
  String _selectedTone = 'Professional';
  bool _isGenerating = false;
  bool _copied = false;

  final List<String> _tones = [
    'Professional',
    'Concise',
    'Executive',
    'Tech-Focused',
  ];

  String _fullName = '';
  String _targetRole = '';
  List<String> _skills = [];
  List<String> _experienceItems = [];
  List<String> _projectItems = [];

  @override
  void initState() {
    super.initState();
    _fullName = widget.fullName;
    _targetRole = widget.targetRole;
    _skills = List<String>.from(widget.skills);
    _experienceItems = List<String>.from(widget.experienceItems);
    _projectItems = List<String>.from(widget.projectItems);
    _summaryController = TextEditingController(text: widget.initialSummary);
    _loadCurrentUser().then((_) {
      if (_summaryController.text.isEmpty) {
        _generateAiSummary(initial: true);
      }
    });
  }

  Future<void> _loadCurrentUser() async {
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

    setState(() {
      if (_fullName.isEmpty) {
        _fullName = (data['displayName'] ?? data['fullName'] ?? data['name'] ?? '').toString();
      }
      if (_targetRole.isEmpty) {
        _targetRole = (data['targetRole'] ?? data['role'] ?? '').toString();
      }
      if (_skills.isEmpty) _skills = toList(data['skills']);
      if (_experienceItems.isEmpty) _experienceItems = toList(data['experience']);
      if (_projectItems.isEmpty) _projectItems = toList(data['projects']);
    });
  }

  @override
  void dispose() {
    _summaryController.dispose();
    super.dispose();
  }

  Future<void> _generateAiSummary({bool initial = false}) async {
    setState(() {
      _isGenerating = true;
    });

    // Simulate AI generation delay and synthesize profile information as input
    await Future.delayed(const Duration(milliseconds: 1100));

    final role = _targetRole;
    final skillsStr = _skills.take(5).join(', ');
    final projCount = _projectItems.length;

    String generated = '';

    switch (_selectedTone) {
      case 'Concise':
        if (initial) {
          generated =
          '$role with strong background in $skillsStr. Proven ability to build scalable applications and deliver high-impact results.';
        } else {
          generated =
          'Results-oriented $role skilled in $skillsStr. Committed to delivering efficient, high-quality software solutions.';
        }
        break;
      case 'Executive':
        generated =
        'Accomplished $role with extensive hands-on experience in $skillsStr. Demonstrated leadership in executing $projCount+ key projects and driving technical excellence across cross-functional teams.';
        break;
      case 'Tech-Focused':
        generated =
        'Detail-oriented $role specializing in $skillsStr. Adept at designing robust architectures, optimizing performance, and leveraging modern frameworks to solve complex engineering challenges.';
        break;
      case 'Professional':
      default:
        generated =
        'Dedicated and results-driven $role with expertise in $skillsStr. Backed by experience in delivering $projCount+ successful projects and robust technical workflows. Passionate about writing clean code, solving challenging problems, and contributing to high-performing teams.';
        break;
    }

    if (mounted) {
      setState(() {
        _summaryController.text = generated;
        _isGenerating = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('AI professional summary generated ($_selectedTone style)!'),
          backgroundColor: const Color(0xFF12B76A),
          duration: const Duration(seconds: 2),
        ),
      );
    }
  }

  void _copyToClipboard() {
    Clipboard.setData(ClipboardData(text: _summaryController.text));
    setState(() {
      _copied = true;
    });
    Future.delayed(const Duration(seconds: 2), () {
      if (mounted) {
        setState(() {
          _copied = false;
        });
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF7F9FC),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Color(0xFF111827)),
          onPressed: () => Navigator.maybePop(context),
        ),
        title: const Text(
          'AI Professional Summary',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: Color(0xFF0B1220),
          ),
        ),
        actions: [
          IconButton(
            icon: Icon(_copied ? Icons.check : Icons.copy, color: const Color(0xFFF79009)),
            tooltip: 'Copy summary',
            onPressed: _copyToClipboard,
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Profile Input Card
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xFFEAECF0)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.auto_awesome, color: Color(0xFFF79009), size: 20),
                      const SizedBox(width: 8),
                      const Text(
                        'Profile Data Used as AI Input',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF111827),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'Target Role: ${widget.targetRole.isNotEmpty ? widget.targetRole : 'Not specified'}',
                    style: const TextStyle(fontSize: 13, color: Color(0xFF344054)),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Skills: ${widget.skills.isNotEmpty ? widget.skills.join(', ') : 'None added yet'}',
                    style: const TextStyle(fontSize: 13, color: Color(0xFF344054)),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Projects & Experience: ${widget.projectItems.length} projects, ${widget.experienceItems.length} experience entries',
                    style: const TextStyle(fontSize: 13, color: Color(0xFF344054)),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // Tone Selector
            const Text(
              'Select AI Generation Tone',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: Color(0xFF111827),
              ),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              children: _tones.map((tone) {
                final isSelected = _selectedTone == tone;
                return ChoiceChip(
                  label: Text(tone),
                  selected: isSelected,
                  selectedColor: const Color(0xFFFFF7ED),
                  labelStyle: TextStyle(
                    color: isSelected ? const Color(0xFFF79009) : const Color(0xFF344054),
                    fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                  ),
                  side: BorderSide(
                    color: isSelected ? const Color(0xFFF79009) : const Color(0xFFD0D5DD),
                  ),
                  onSelected: (selected) {
                    if (selected) {
                      setState(() {
                        _selectedTone = tone;
                      });
                      _generateAiSummary();
                    }
                  },
                );
              }).toList(),
            ),
            const SizedBox(height: 24),

            // Generated Summary Editor
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Professional Summary (Editable)',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF111827),
                  ),
                ),
                TextButton.icon(
                  onPressed: _isGenerating ? null : () => _generateAiSummary(),
                  icon: _isGenerating
                      ? const SizedBox(
                    width: 14,
                    height: 14,
                    child: CircularProgressIndicator(strokeWidth: 2, color: Color(0xFFF79009)),
                  )
                      : const Icon(Icons.refresh, size: 16, color: Color(0xFFF79009)),
                  label: const Text(
                    'Regenerate AI',
                    style: TextStyle(color: Color(0xFFF79009), fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xFFD0D5DD)),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: TextField(
                controller: _summaryController,
                maxLines: 6,
                style: const TextStyle(fontSize: 14, color: Color(0xFF111827), height: 1.4),
                decoration: const InputDecoration(
                  border: InputBorder.none,
                  hintText: 'Write or generate your professional summary here...',
                  hintStyle: TextStyle(color: Color(0xFF98A2B3)),
                ),
              ),
            ),
            const SizedBox(height: 32),

            // Save / Include in CV Button
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFF79009),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                  elevation: 0,
                ),
                onPressed: () async {
                  final summary = _summaryController.text.trim();
                  final uid = FirebaseAuth.instance.currentUser?.uid;
                  if (uid != null && summary.isNotEmpty) {
                    await FirebaseFirestore.instance
                        .collection('users')
                        .doc(uid)
                        .set({
                      'professionalSummary': summary,
                    }, SetOptions(merge: true));
                  }
                  if (widget.onSave != null) {
                    widget.onSave!(summary);
                  }
                  if (!context.mounted) return;
                  Navigator.pop(context, summary);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Professional summary included in your CV!'),
                      backgroundColor: Color(0xFF12B76A),
                    ),
                  );
                },
                child: const Text(
                  'Include in CV',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
