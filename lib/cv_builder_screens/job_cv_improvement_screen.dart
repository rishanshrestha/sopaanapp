import 'package:flutter/material.dart';

import '../model/job_cv_improvement_model.dart';
import '../view/model/job_model.dart';
import '../viewmodel/job_cv_improvement_viewmodel.dart';

class JobCvImprovementScreen extends StatefulWidget {
  final JobModel job;

  const JobCvImprovementScreen({super.key, required this.job});

  @override
  State<JobCvImprovementScreen> createState() => _JobCvImprovementScreenState();
}

class _JobCvImprovementScreenState extends State<JobCvImprovementScreen> {
  late final JobCvImprovementViewModel _vm;

  @override
  void initState() {
    super.initState();
    _vm = JobCvImprovementViewModel(job: widget.job)..init();
  }

  @override
  void dispose() {
    _vm.dispose();
    super.dispose();
  }

  Future<void> _showManualAddDialog() async {
    CvImprovementSection selected = CvImprovementSection.skills;
    final controller = TextEditingController();

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('Add Manually to CV'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<CvImprovementSection>(
                initialValue: selected,
                decoration: const InputDecoration(labelText: 'Section'),
                items: const [
                  DropdownMenuItem(
                    value: CvImprovementSection.targetRole,
                    child: Text('Target Role'),
                  ),
                  DropdownMenuItem(
                    value: CvImprovementSection.skills,
                    child: Text('Skill'),
                  ),
                  DropdownMenuItem(
                    value: CvImprovementSection.projects,
                    child: Text('Project'),
                  ),
                  DropdownMenuItem(
                    value: CvImprovementSection.experience,
                    child: Text('Experience'),
                  ),
                  DropdownMenuItem(
                    value: CvImprovementSection.certifications,
                    child: Text('Certification'),
                  ),
                ],
                onChanged: (v) {
                  if (v != null) setDialogState(() => selected = v);
                },
              ),
              const SizedBox(height: 12),
              TextField(
                controller: controller,
                maxLines: 3,
                minLines: 1,
                decoration: const InputDecoration(
                  hintText: 'Enter text to add to your CV...',
                  border: OutlineInputBorder(),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                _vm.addManualEntry(
                  section: selected,
                  value: controller.text,
                );
                Navigator.pop(ctx);
              },
              child: const Text('Add'),
            ),
          ],
        ),
      ),
    );
    controller.dispose();
  }

  Future<void> _confirmAndSaveMainCv() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Update Main CV?'),
        content: Text(
          'Do you want to update your main CV with these changes for "${widget.job.title}"? This will also update your My CV screen.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF14B8A6),
              foregroundColor: Colors.white,
            ),
            child: const Text('Yes, Update Main CV'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;
    final ok = await _vm.updateMainCv();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          ok
              ? (_vm.successMessage ?? 'Main CV updated!')
              : (_vm.errorMessage ?? 'Could not update main CV'),
        ),
        backgroundColor:
        ok ? const Color(0xFF14B8A6) : const Color(0xFFEF4444),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _vm,
      builder: (context, _) {
        return Scaffold(
          backgroundColor: const Color(0xFFF7F9FC),
          appBar: AppBar(
            backgroundColor: Colors.white,
            elevation: 0,
            scrolledUnderElevation: 0,
            iconTheme: const IconThemeData(color: Color(0xFF0B1220)),
            title: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Improve CV for Job',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF0B1220),
                  ),
                ),
                Text(
                  '${widget.job.title} • ${widget.job.company}',
                  style: const TextStyle(
                    fontSize: 11.5,
                    color: Color(0xFF667085),
                  ),
                ),
              ],
            ),
            actions: [
              Padding(
                padding: const EdgeInsets.only(right: 12),
                child: Center(
                  child: Container(
                    padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: const Color(0xFFE8FAF7),
                      borderRadius: BorderRadius.circular(100),
                    ),
                    child: Text(
                      'Match ${_vm.matchScore}%',
                      style: const TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF0B5D56),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
          body: _vm.isLoading
              ? const Center(
            child: CircularProgressIndicator(color: Color(0xFF14B8A6)),
          )
              : SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _currentCvPane(),
                const SizedBox(height: 16),
                _aiRecommendationsPane(),
              ],
            ),
          ),
          bottomNavigationBar: SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
              child: Row(
                children: [
                  OutlinedButton.icon(
                    onPressed: _showManualAddDialog,
                    icon: const Icon(Icons.edit_outlined, size: 18),
                    label: const Text('Add Manual'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: const Color(0xFF0B1220),
                      side: const BorderSide(color: Color(0xFFD0D5DD)),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: _vm.isSaving ? null : _confirmAndSaveMainCv,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF0B1220),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: Text(
                        _vm.isSaving ? 'Updating...' : 'Update Main CV',
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _currentCvPane() {
    final cv = _vm.cv;
    final contact = [
      if (cv.email.isNotEmpty) cv.email,
      if (cv.phone.isNotEmpty) cv.phone,
      if (cv.location.isNotEmpty) cv.location,
    ].join(' • ');

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE5E7EB)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'CURRENT CV',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.8,
              color: Color(0xFF14B8A6),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            cv.fullName.isNotEmpty ? cv.fullName : 'Your Name',
            style: const TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w800,
              color: Color(0xFF0B1220),
            ),
          ),
          if (cv.targetRole.isNotEmpty) ...[
            const SizedBox(height: 2),
            Text(
              cv.targetRole,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: Color(0xFF14B8A6),
              ),
            ),
          ],
          if (contact.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              contact,
              style: const TextStyle(
                fontSize: 12,
                color: Color(0xFF667085),
              ),
            ),
          ],
          const Divider(height: 22),
          _cvSectionLabel('SKILLS'),
          const SizedBox(height: 8),
          if (cv.skills.isEmpty)
            const Text('No skills added yet.',
                style: TextStyle(fontSize: 12, color: Color(0xFF9CA3AF)))
          else
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: cv.skills
                  .map(
                    (s) => Chip(
                  label: Text(s, style: const TextStyle(fontSize: 11.5)),
                  materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  visualDensity: VisualDensity.compact,
                  deleteIcon: const Icon(Icons.close, size: 14),
                  onDeleted: () => _vm.removeEntry(
                    section: CvImprovementSection.skills,
                    value: s,
                  ),
                ),
              )
                  .toList(),
            ),
          const SizedBox(height: 14),
          _cvReadOnlyList('EDUCATION', cv.educationItems),
          _cvListSection(
            'EXPERIENCE',
            cv.experienceItems,
            CvImprovementSection.experience,
          ),
          _cvListSection(
            'PROJECTS',
            cv.projectItems,
            CvImprovementSection.projects,
          ),
          _cvListSection(
            'CERTIFICATIONS',
            cv.certificationItems,
            CvImprovementSection.certifications,
          ),
        ],
      ),
    );
  }

  Widget _cvSectionLabel(String text) => Text(
    text,
    style: const TextStyle(
      fontSize: 11,
      fontWeight: FontWeight.w700,
      color: Color(0xFF475467),
    ),
  );

  Widget _cvReadOnlyList(String title, List<String> items) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _cvSectionLabel(title),
          const SizedBox(height: 6),
          if (items.isEmpty)
            const Text('No education added yet.',
                style: TextStyle(fontSize: 12, color: Color(0xFF9CA3AF)))
          else
            for (final item in items)
              Container(
                width: double.infinity,
                margin: const EdgeInsets.only(bottom: 6),
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: const Color(0xFFEEF8F7),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  item,
                  style: const TextStyle(
                    fontSize: 12,
                    color: Color(0xFF0B1220),
                  ),
                ),
              ),
        ],
      ),
    );
  }

  Widget _cvListSection(
      String title,
      List<String> items,
      CvImprovementSection section,
      ) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _cvSectionLabel(title),
          const SizedBox(height: 6),
          if (items.isEmpty)
            const Text('None added yet.',
                style: TextStyle(fontSize: 12, color: Color(0xFF9CA3AF)))
          else
            for (final item in items)
              Container(
                margin: const EdgeInsets.only(bottom: 6),
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: const Color(0xFFF8FAFC),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Text(
                        item,
                        style: const TextStyle(
                          fontSize: 12,
                          color: Color(0xFF1E293B),
                        ),
                      ),
                    ),
                    GestureDetector(
                      onTap: () =>
                          _vm.removeEntry(section: section, value: item),
                      child: const Icon(Icons.close,
                          size: 16, color: Color(0xFF94A3B8)),
                    ),
                  ],
                ),
              ),
        ],
      ),
    );
  }

  Widget _aiRecommendationsPane() {
    final list = _vm.suggestions;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFF5F7FF),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFD6DCFF)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.auto_awesome, size: 18, color: Color(0xFF5B6CFF)),
              const SizedBox(width: 6),
              const Expanded(
                child: Text(
                  'AI RECOMMENDATIONS FOR THIS JOB',
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.6,
                    color: Color(0xFF3B4FD6),
                  ),
                ),
              ),
              if (_vm.pendingCount > 0)
                ElevatedButton.icon(
                  onPressed: _vm.applyAllSuggestions,
                  icon: const Icon(Icons.flash_on_rounded, size: 15),
                  label: const Text(
                    'Auto-Apply All',
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF5B6CFF),
                    foregroundColor: Colors.white,
                    padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          if (list.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 12),
              child: Text(
                'Your CV already covers all key job requirements!',
                style: TextStyle(fontSize: 12.5, color: Color(0xFF475467)),
              ),
            )
          else
            for (final s in list)
              Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: s.isApplied
                        ? const Color(0xFF14B8A6)
                        : const Color(0xFFE5E7EB),
                  ),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            s.sectionLabel.toUpperCase(),
                            style: const TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF5B6CFF),
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            s.title,
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF0B1220),
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            s.reason,
                            style: const TextStyle(
                              fontSize: 11.5,
                              color: Color(0xFF667085),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 10),
                    OutlinedButton(
                      onPressed:
                      s.isApplied ? null : () => _vm.applySuggestion(s.id),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: const Color(0xFF14B8A6),
                        side: BorderSide(
                          color: s.isApplied
                              ? const Color(0xFFCBD5E1)
                              : const Color(0xFF14B8A6),
                        ),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 8),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      child: Text(
                        s.isApplied ? 'Added' : '+ Add',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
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
}