import 'package:flutter/material.dart';

import '../model/employer_model.dart';
import '../view/model/job_model.dart';
import '../viewmodel/employer_viewmodel.dart';

class EmployerCompanyProfileScreen extends StatefulWidget {
  const EmployerCompanyProfileScreen({super.key});

  @override
  State<EmployerCompanyProfileScreen> createState() =>
      _EmployerCompanyProfileScreenState();
}

class _EmployerCompanyProfileScreenState
    extends State<EmployerCompanyProfileScreen> {
  late final EmployerViewModel _vm;

  // Company profile controllers
  final _companyName = TextEditingController();
  final _industry = TextEditingController();
  final _companyLocation = TextEditingController();
  final _website = TextEditingController();
  final _companyEmail = TextEditingController();
  final _about = TextEditingController();

  // Post job controllers
  final _jobTitle = TextEditingController();
  final _jobLocation = TextEditingController();
  final _salary = TextEditingController();
  final _skills = TextEditingController();
  final _description = TextEditingController();
  String _jobType = 'Full-time';
  String _expLevel = 'Mid level';
  bool _controllersSynced = false;

  @override
  void initState() {
    super.initState();
    _vm = EmployerViewModel()..init();
  }

  @override
  void dispose() {
    for (final c in [
      _companyName,
      _industry,
      _companyLocation,
      _website,
      _companyEmail,
      _about,
      _jobTitle,
      _jobLocation,
      _salary,
      _skills,
      _description,
    ]) {
      c.dispose();
    }
    _vm.dispose();
    super.dispose();
  }

  void _syncCompanyControllers() {
    if (_controllersSynced) return;
    final c = _vm.company;
    _companyName.text = c.companyName;
    _industry.text = c.industry;
    _companyLocation.text = c.location;
    _website.text = c.website;
    _companyEmail.text = c.email;
    _about.text = c.description;
    _controllersSynced = true;
  }

  void _snack(String msg, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor:
        isError ? const Color(0xFFEF4444) : const Color(0xFF14B8A6),
      ),
    );
  }

  Future<void> _saveProfile() async {
    final updated = EmployerCompanyModel(
      employerId: _vm.company.employerId,
      companyName: _companyName.text.trim(),
      industry: _industry.text.trim(),
      location: _companyLocation.text.trim(),
      website: _website.text.trim(),
      email: _companyEmail.text.trim(),
      description: _about.text.trim(),
    );
    final ok = await _vm.saveCompanyProfile(updated);
    if (!mounted) return;
    _snack(
      ok
          ? (_vm.successMessage ?? 'Saved!')
          : (_vm.errorMessage ?? 'Could not save'),
      isError: !ok,
    );
  }

  Future<void> _submitJob() async {
    final ok = await _vm.postJob(
      title: _jobTitle.text,
      location: _jobLocation.text,
      type: _jobType,
      experienceLevel: _expLevel,
      salaryText: _salary.text,
      skillsCsv: _skills.text,
      description: _description.text,
    );
    if (!mounted) return;
    if (ok) {
      _jobTitle.clear();
      _jobLocation.clear();
      _salary.clear();
      _skills.clear();
      _description.clear();
    }
    _snack(
      ok
          ? (_vm.successMessage ?? 'Job posted!')
          : (_vm.errorMessage ?? 'Could not post job'),
      isError: !ok,
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _vm,
      builder: (context, _) {
        if (!_vm.isLoading) {
          _syncCompanyControllers();
        }

        return DefaultTabController(
          length: 3,
          child: Scaffold(
            backgroundColor: const Color(0xFFF7F9FC),
            appBar: AppBar(
              backgroundColor: Colors.white,
              elevation: 0,
              scrolledUnderElevation: 0,
              iconTheme: const IconThemeData(color: Color(0xFF0B1220)),
              title: const Text(
                'Employer Company Profile',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF0B1220),
                ),
              ),
              bottom: const TabBar(
                labelColor: Color(0xFF0B1220),
                unselectedLabelColor: Color(0xFF667085),
                indicatorColor: Color(0xFF14B8A6),
                tabs: [
                  Tab(text: 'Company'),
                  Tab(text: 'Post Job'),
                  Tab(text: 'Applicants'),
                ],
              ),
            ),
            body: _vm.isLoading
                ? const Center(
              child: CircularProgressIndicator(color: Color(0xFF14B8A6)),
            )
                : TabBarView(
              children: [
                _companyProfileTab(),
                _postJobTab(),
                _applicantsTab(),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _companyProfileTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Container(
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
              'Company Details',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: Color(0xFF0B1220),
              ),
            ),
            const SizedBox(height: 14),
            _field('Company Name *', _companyName),
            _field('Industry (e.g. Software, FinTech)', _industry),
            _field('Location (e.g. Kathmandu, Remote)', _companyLocation),
            _field('Website', _website),
            _field('Contact Email', _companyEmail),
            _field('About Company', _about, lines: 3),
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton(
                onPressed: _vm.isSaving ? null : _saveProfile,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF0B1220),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: Text(
                  _vm.isSaving ? 'Saving...' : 'Save Company Profile',
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _postJobTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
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
                const Text(
                  'Post a New Job',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF0B1220),
                  ),
                ),
                const SizedBox(height: 14),
                _field('Job Title * (e.g. Flutter Developer)', _jobTitle),
                _field('Location (e.g. Kathmandu / Remote)', _jobLocation),
                Row(
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        initialValue: _jobType,
                        decoration: _inputDecoration('Job Type'),
                        items: const [
                          'Full-time',
                          'Part-time',
                          'Remote',
                          'Contract',
                          'Internship',
                          'Freelance',
                        ]
                            .map((e) => DropdownMenuItem(value: e, child: Text(e)))
                            .toList(),
                        onChanged: (v) {
                          if (v != null) setState(() => _jobType = v);
                        },
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        initialValue: _expLevel,
                        decoration: _inputDecoration('Experience'),
                        items: const ['Entry level', 'Mid level', 'Senior']
                            .map((e) => DropdownMenuItem(value: e, child: Text(e)))
                            .toList(),
                        onChanged: (v) {
                          if (v != null) setState(() => _expLevel = v);
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                _field('Salary (e.g. 60000 - 90000)', _salary),
                _field('Required Skills (comma separated)', _skills),
                _field('Job Description *', _description, lines: 4),
                const SizedBox(height: 8),
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton(
                    onPressed: _vm.isPosting ? null : _submitJob,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF14B8A6),
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: Text(
                      _vm.isPosting ? 'Posting...' : 'Post Job',
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          const Text(
            'Your Posted Jobs',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: Color(0xFF0B1220),
            ),
          ),
          const SizedBox(height: 10),
          StreamBuilder<List<JobModel>>(
            stream: _vm.postedJobsStream,
            builder: (context, snap) {
              final jobs = snap.data ?? [];
              if (jobs.isEmpty) {
                return const Text(
                  'No jobs posted yet.',
                  style: TextStyle(fontSize: 13, color: Color(0xFF667085)),
                );
              }
              return Column(
                children: jobs
                    .map(
                      (j) => Container(
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: const Color(0xFFE5E7EB)),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                j.title,
                                style: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              Text(
                                '${j.location} • ${j.type}',
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: Color(0xFF667085),
                                ),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.delete_outline,
                              color: Color(0xFFEF4444)),
                          onPressed: () => _vm.deleteJob(j.id),
                        ),
                      ],
                    ),
                  ),
                )
                    .toList(),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _applicantsTab() {
    return StreamBuilder<List<JobApplicantModel>>(
      stream: _vm.applicantsStream,
      builder: (context, snap) {
        if (snap.connectionState == ConnectionState.waiting && !snap.hasData) {
          return const Center(
            child: CircularProgressIndicator(color: Color(0xFF14B8A6)),
          );
        }

        final applicants = snap.data ?? [];
        if (applicants.isEmpty) {
          return const Center(
            child: Padding(
              padding: EdgeInsets.all(32),
              child: Text(
                'No applicants yet. Candidates who apply from the Jobs screen will appear here.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 13.5, color: Color(0xFF667085)),
              ),
            ),
          );
        }

        return ListView.separated(
          padding: const EdgeInsets.all(20),
          itemCount: applicants.length,
          separatorBuilder: (_, __) => const SizedBox(height: 12),
          itemBuilder: (context, index) {
            final a = applicants[index];
            return Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: const Color(0xFFE5E7EB)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          a.applicantName,
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF0B1220),
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: const Color(0xFFE8FAF7),
                          borderRadius: BorderRadius.circular(100),
                        ),
                        child: Text(
                          a.jobTitle,
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF0B5D56),
                          ),
                        ),
                      ),
                    ],
                  ),
                  if (a.applicantEmail.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      a.applicantEmail,
                      style: const TextStyle(
                          fontSize: 12.5, color: Color(0xFF667085)),
                    ),
                  ],
                  if (a.applicantSkills.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: a.applicantSkills
                          .map(
                            (s) => Chip(
                          label: Text(s, style: const TextStyle(fontSize: 11)),
                          materialTapTargetSize:
                          MaterialTapTargetSize.shrinkWrap,
                          visualDensity: VisualDensity.compact,
                        ),
                      )
                          .toList(),
                    ),
                  ],
                ],
              ),
            );
          },
        );
      },
    );
  }

  InputDecoration _inputDecoration(String label) => InputDecoration(
    labelText: label,
    filled: true,
    fillColor: const Color(0xFFF9FAFB),
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: const BorderSide(color: Color(0xFFE5E7EB)),
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: const BorderSide(color: Color(0xFFE5E7EB)),
    ),
  );

  Widget _field(String label, TextEditingController controller,
      {int lines = 1}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextField(
        controller: controller,
        minLines: lines,
        maxLines: lines,
        decoration: _inputDecoration(label),
      ),
    );
  }
}