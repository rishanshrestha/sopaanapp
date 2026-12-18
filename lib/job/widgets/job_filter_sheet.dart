import 'package:flutter/material.dart';
import '../../view/model/job_filter_model.dart';

class JobFilterSheet extends StatefulWidget {
  final JobFilterModel initialFilter;
  final ValueChanged<JobFilterModel> onApply;

  const JobFilterSheet({
    super.key,
    required this.initialFilter,
    required this.onApply,
  });

  @override
  State<JobFilterSheet> createState() => _JobFilterSheetState();
}

class _JobFilterSheetState extends State<JobFilterSheet> {
  static const _ink = Color(0xFF0B1220);
  static const _muted = Color(0xFF667085);
  static const _teal = Color(0xFF14B8A6);

  late String _location;
  late String _jobType;
  late String _experienceLevel;
  late double _minSalary;
  late List<String> _selectedSkills;
  late bool _savedOnly;

  final List<String> _locations = [
    'All',
    'Kathmandu',
    'Lalitpur',
    'Bhaktapur',
    'Pokhara',
    'Biratnagar',
    'Birgunj',
    'Bharatpur',
    'Butwal',
    'Dharan',
    'Hetauda',
    'Nepalgunj',
    'Dhangadhi',
    'Itahari',
    'Janakpur',
    'Damak',
    'Birtamode',
    'Tulsipur',
    'Ghorahi',
    'Siddharthanagar',
    'Remote',
    'Hybrid',
  ];

  final List<String> _jobTypes = [
    'All',
    'Full-time',
    'Part-time',
    'Contract',
    'Internship',
    'Freelance',
    'Remote',
  ];

  final List<String> _experienceLevels = [
    'All',
    'Entry level',
    'Mid level',
    'Senior level',
    'Lead',
  ];

  final List<String> _availableSkills = [
    'Flutter',
    'Dart',
    'React',
    'React Native',
    'Next.js',
    'TypeScript',
    'JavaScript',
    'Python',
    'Django',
    'FastAPI',
    'Node.js',
    'Java',
    'Spring Boot',
    'Kotlin',
    'Swift',
    'PHP',
    'Laravel',
    'Firebase',
    'SQL',
    'PostgreSQL',
    'MongoDB',
    'UI/UX',
    'Figma',
    'Graphic Design',
    'Docker',
    'Kubernetes',
    'AWS',
    'GCP',
    'Git',
    'DevOps',
    'Machine Learning',
    'Data Science',
    'Digital Marketing',
    'SEO',
    'Content Writing',
    'Project Management',
    'QA Testing',
  ];

  @override
  void initState() {
    super.initState();
    _location = widget.initialFilter.location;
    _jobType = widget.initialFilter.jobType;
    _experienceLevel = widget.initialFilter.experienceLevel;
    _minSalary = widget.initialFilter.minSalary;
    _selectedSkills = List.from(widget.initialFilter.selectedSkills);
    _savedOnly = widget.initialFilter.savedOnly;
  }

  void _reset() {
    setState(() {
      _location = 'All';
      _jobType = 'All';
      _experienceLevel = 'All';
      _minSalary = 0;
      _selectedSkills.clear();
      _savedOnly = false;
    });
  }

  int get _activeCount {
    int count = 0;
    if (_location != 'All') count++;
    if (_jobType != 'All') count++;
    if (_experienceLevel != 'All') count++;
    if (_minSalary > 0) count++;
    if (_selectedSkills.isNotEmpty) count += _selectedSkills.length;
    if (_savedOnly) count++;
    return count;
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.85,
        ),
        child: Column(
          children: [
            // ── HEADER ────────────────────────────────────────────────
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 16, 12),
              child: Row(
                children: [
                  const Text(
                    'Filter Opportunities',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: _ink,
                    ),
                  ),
                  const Spacer(),
                  TextButton(
                    onPressed: _reset,
                    child: const Text(
                      'Reset All',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: _teal,
                      ),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close_rounded, color: _ink),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
            ),
            const Divider(height: 1, color: Color(0xFFF1F5F9)),

            // ── SCROLLABLE FILTER CONTENT ─────────────────────────────
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // 1. LOCATION FILTER
                    _buildSectionHeader('Location'),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: _locations.map((loc) {
                        final selected = _location == loc;
                        return ChoiceChip(
                          label: Text(loc),
                          selected: selected,
                          onSelected: (val) {
                            if (val) setState(() => _location = loc);
                          },
                          selectedColor: _ink,
                          backgroundColor: const Color(0xFFF8FAFC),
                          side: BorderSide(
                            color: selected ? _ink : const Color(0xFFE2E8F0),
                          ),
                          labelStyle: TextStyle(
                            fontSize: 12.5,
                            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                            color: selected ? Colors.white : _muted,
                          ),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 20),

                    // 2. JOB TYPE FILTER
                    _buildSectionHeader('Job Type'),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: _jobTypes.map((type) {
                        final selected = _jobType == type;
                        return ChoiceChip(
                          label: Text(type),
                          selected: selected,
                          onSelected: (val) {
                            if (val) setState(() => _jobType = type);
                          },
                          selectedColor: _ink,
                          backgroundColor: const Color(0xFFF8FAFC),
                          side: BorderSide(
                            color: selected ? _ink : const Color(0xFFE2E8F0),
                          ),
                          labelStyle: TextStyle(
                            fontSize: 12.5,
                            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                            color: selected ? Colors.white : _muted,
                          ),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 20),

                    // 3. EXPERIENCE LEVEL FILTER
                    _buildSectionHeader('Experience Level'),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: _experienceLevels.map((exp) {
                        final selected = _experienceLevel == exp;
                        return ChoiceChip(
                          label: Text(exp),
                          selected: selected,
                          onSelected: (val) {
                            if (val) setState(() => _experienceLevel = exp);
                          },
                          selectedColor: _ink,
                          backgroundColor: const Color(0xFFF8FAFC),
                          side: BorderSide(
                            color: selected ? _ink : const Color(0xFFE2E8F0),
                          ),
                          labelStyle: TextStyle(
                            fontSize: 12.5,
                            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                            color: selected ? Colors.white : _muted,
                          ),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 20),

                    // 4. MINIMUM SALARY SLIDER
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        _buildSectionHeader('Minimum Salary'),
                        Text(
                          _minSalary > 0
                              ? 'NPR ${_minSalary.toStringAsFixed(0)} / mo'
                              : 'Any Salary',
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: _teal,
                          ),
                        ),
                      ],
                    ),
                    Slider(
                      value: _minSalary,
                      min: 0,
                      max: 150000,
                      divisions: 15,
                      activeColor: _teal,
                      inactiveColor: const Color(0xFFE2E8F0),
                      label: 'NPR ${_minSalary.toStringAsFixed(0)}',
                      onChanged: (val) => setState(() => _minSalary = val),
                    ),
                    const SizedBox(height: 16),

                    // 5. REQUIRED SKILLS FILTER
                    _buildSectionHeader('Required Skills'),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: _availableSkills.map((skill) {
                        final selected = _selectedSkills.contains(skill);
                        return FilterChip(
                          label: Text(skill),
                          selected: selected,
                          onSelected: (val) {
                            setState(() {
                              if (val) {
                                _selectedSkills.add(skill);
                              } else {
                                _selectedSkills.remove(skill);
                              }
                            });
                          },
                          selectedColor: _teal.withOpacity(0.2),
                          backgroundColor: const Color(0xFFF8FAFC),
                          checkmarkColor: _teal,
                          side: BorderSide(
                            color: selected ? _teal : const Color(0xFFE2E8F0),
                          ),
                          labelStyle: TextStyle(
                            fontSize: 12.5,
                            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                            color: selected ? const Color(0xFF0F766E) : _muted,
                          ),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 16),

                    // 6. SAVED JOBS TOGGLE
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      activeColor: _teal,
                      title: const Text(
                        'Saved Jobs Only',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: _ink,
                        ),
                      ),
                      subtitle: const Text(
                        'Show only bookmarked opportunities',
                        style: TextStyle(fontSize: 12, color: _muted),
                      ),
                      value: _savedOnly,
                      onChanged: (val) => setState(() => _savedOnly = val),
                    ),
                  ],
                ),
              ),
            ),

            // ── BOTTOM APPLY BUTTON ──────────────────────────────────
            Container(
              padding: const EdgeInsets.all(20),
              decoration: const BoxDecoration(
                color: Colors.white,
                border: Border(top: BorderSide(color: Color(0xFFF1F5F9))),
              ),
              child: SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton(
                  onPressed: () {
                    final updatedFilter = widget.initialFilter.copyWith(
                      location: _location,
                      jobType: _jobType,
                      experienceLevel: _experienceLevel,
                      minSalary: _minSalary,
                      selectedSkills: _selectedSkills,
                      savedOnly: _savedOnly,
                    );
                    widget.onApply(updatedFilter);
                    Navigator.pop(context);
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _ink,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: Text(
                    _activeCount > 0
                        ? 'Apply Filters ($_activeCount)'
                        : 'Apply Filters',
                    style: const TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Text(
        title,
        style: const TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w700,
          color: _ink,
        ),
      ),
    );
  }
}
