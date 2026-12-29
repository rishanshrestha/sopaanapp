import 'package:flutter/material.dart';

import '../components/custom_bottom_nav_bar.dart';
import '../view/model/job_filter_model.dart';
import '../view/repo/job_repository.dart';
import 'all_jobs_view.dart';
import 'freelance_page.dart';
import 'internship_page.dart';
import 'widgets/job_filter_sheet.dart';
import "employer_company_profile_screen.dart";

class JobsPage extends StatefulWidget {
  const JobsPage({super.key, this.initialTab = 0});

  final int initialTab;

  @override
  State<JobsPage> createState() => _JobsPageState();
}

class _JobsPageState extends State<JobsPage> {
  static const List<String> _tabs = ['All', 'Jobs', 'Internships', 'Freelance'];
  final ValueNotifier<String> _search = ValueNotifier<String>('');
  final JobRepository _jobRepo = JobRepository();
  JobFilterModel _filter = const JobFilterModel();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _openFilterModal() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => JobFilterSheet(
        initialFilter: _filter,
        onApply: (updatedFilter) {
          setState(() {
            _filter = updatedFilter;
          });
        },
      ),
    );
  }

  void _removeLocationFilter() {
    setState(() => _filter = _filter.copyWith(location: 'All'));
  }

  void _removeJobTypeFilter() {
    setState(() => _filter = _filter.copyWith(jobType: 'All'));
  }

  void _removeExpFilter() {
    setState(() => _filter = _filter.copyWith(experienceLevel: 'All'));
  }

  void _removeSalaryFilter() {
    setState(() => _filter = _filter.copyWith(minSalary: 0));
  }

  void _removeSkillFilter(String skill) {
    final list = List<String>.from(_filter.selectedSkills)..remove(skill);
    setState(() => _filter = _filter.copyWith(selectedSkills: list));
  }

  void _removeSavedOnlyFilter() {
    setState(() => _filter = _filter.copyWith(savedOnly: false));
  }

  void _resetAllFilters() {
    setState(() {
      _filter = const JobFilterModel();
      _search.value = '';
    });
  }

  @override
  Widget build(BuildContext context) {
    final activeCount = _filter.activeFilterCount;

    return DefaultTabController(
      length: _tabs.length,
      initialIndex: widget.initialTab.clamp(0, _tabs.length - 1),
      child: Scaffold(
        backgroundColor: const Color(0xFFF7F9FC),
        body: SafeArea(
          bottom: false,
          child: Column(
            children: [
              // ── APP BAR HEADER ─────────────────────────────────────
              Padding(
                padding: const EdgeInsets.fromLTRB(8, 12, 20, 0),
                child: Row(
                  children: [
                    IconButton(
                      icon: const Icon(Icons.arrow_back, color: Color(0xFF0B1220)),
                      onPressed: () => Navigator.maybePop(context),
                    ),
                    const Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Find Opportunities',
                          style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF0B1220),
                          ),
                        ),
                        SizedBox(height: 2),
                        Text(
                          'Matched to your skills and goals',
                          style: TextStyle(fontSize: 13, color: Color(0xFF667085)),
                        ),
                      ],
                    ),
                    const Spacer(),
                    TextButton.icon(
                      onPressed: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const EmployerCompanyProfileScreen(),
                        ),
                      ),
                      icon: const Icon(Icons.business_rounded, size: 18, color: Color(0xFF14B8A6)),
                      label: const Text(
                        'Employer',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF0B1220),
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              // ── SEARCH BAR & FILTER BUTTON ─────────────────────────
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 14, 20, 8),
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        onChanged: (v) {
                          _search.value = v;
                          setState(() {
                            _filter = _filter.copyWith(searchQuery: v);
                          });
                        },
                        decoration: InputDecoration(
                          hintText: 'Search roles, skills or companies...',
                          hintStyle:
                              const TextStyle(color: Color(0xFF9CA3AF), fontSize: 13.5),
                          prefixIcon: const Icon(Icons.search, color: Color(0xFF9CA3AF)),
                          filled: true,
                          fillColor: Colors.white,
                          contentPadding: const EdgeInsets.symmetric(vertical: 0),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: const BorderSide(color: Color(0xFFE5E7EB)),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: const BorderSide(color: Color(0xFF14B8A6)),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),

                    // ── FILTER BUTTON WITH ACTIVE BADGE ──────────────
                    Stack(
                      clipBehavior: Clip.none,
                      children: [
                        InkWell(
                          onTap: _openFilterModal,
                          borderRadius: BorderRadius.circular(14),
                          child: Container(
                            height: 48,
                            padding: const EdgeInsets.symmetric(horizontal: 14),
                            decoration: BoxDecoration(
                              color: activeCount > 0
                                  ? const Color(0xFF0B1220)
                                  : Colors.white,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: activeCount > 0
                                    ? const Color(0xFF0B1220)
                                    : const Color(0xFFE5E7EB),
                              ),
                            ),
                            child: Row(
                              children: [
                                Icon(
                                  Icons.filter_list_rounded,
                                  color: activeCount > 0
                                      ? Colors.white
                                      : const Color(0xFF0B1220),
                                  size: 20,
                                ),
                                if (activeCount > 0) ...[
                                  const SizedBox(width: 6),
                                  Text(
                                    '($activeCount)',
                                    style: const TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w700,
                                      color: Colors.white,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              // ── ACTIVE FILTER CHIPS BAR ─────────────────────────────
              if (activeCount > 0)
                Container(
                  height: 38,
                  margin: const EdgeInsets.only(bottom: 6),
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Row(
                      children: [
                        if (_filter.location != 'All')
                          _activeChip('Loc: ${_filter.location}', _removeLocationFilter),
                        if (_filter.jobType != 'All')
                          _activeChip('Type: ${_filter.jobType}', _removeJobTypeFilter),
                        if (_filter.experienceLevel != 'All')
                          _activeChip('Exp: ${_filter.experienceLevel}', _removeExpFilter),
                        if (_filter.minSalary > 0)
                          _activeChip(
                              'Min \$${_filter.minSalary.toStringAsFixed(0)}',
                              _removeSalaryFilter),
                        for (final s in _filter.selectedSkills)
                          _activeChip(s, () => _removeSkillFilter(s)),
                        if (_filter.savedOnly)
                          _activeChip('Saved Only', _removeSavedOnlyFilter),
                        GestureDetector(
                          onTap: _resetAllFilters,
                          child: const Padding(
                            padding: EdgeInsets.symmetric(horizontal: 8),
                            child: Text(
                              'Clear All',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFF14B8A6),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

              // ── TABS (All, Jobs, Internships, Freelance) ─────────────
              TabBar(
                labelColor: const Color(0xFF14B8A6),
                unselectedLabelColor: const Color(0xFF667085),
                indicatorColor: const Color(0xFF14B8A6),
                tabs: _tabs.map((t) => Tab(text: t)).toList(),
              ),

              // ── AI MATCH GUIDANCE BANNER ───────────────────────────
              Container(
                width: double.infinity,
                margin: const EdgeInsets.fromLTRB(20, 10, 20, 0),
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                decoration: BoxDecoration(
                  color: const Color(0xFFEEF0FF),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Row(
                  children: [
                    Icon(Icons.auto_awesome, size: 14, color: Color(0xFF5B6CFF)),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'AI Match % prioritizes opportunities matching your profile skills.',
                        style: TextStyle(fontSize: 12, color: Color(0xFF3B4BDB)),
                      ),
                    ),
                  ],
                ),
              ),

              // ── TAB VIEWS ──────────────────────────────────────────
              Expanded(
                child: TabBarView(
                  children: [
                    AllJobsView(filter: _filter, repo: _jobRepo, includeAll: true),
                    AllJobsView(filter: _filter, repo: _jobRepo),
                    InternshipsPage(search: _search),
                    FreelancePage(search: _search),
                  ],
                ),
              ),
            ],
          ),
        ),
        bottomNavigationBar: const CustomBottomNavBar(currentIndex: 1),
      ),
    );
  }

  Widget _activeChip(String label, VoidCallback onRemove) {
    return Container(
      margin: const EdgeInsets.only(right: 6),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: const Color(0xFFE6F9F7),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFA7F3D0)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              color: Color(0xFF0F766E),
            ),
          ),
          const SizedBox(width: 4),
          GestureDetector(
            onTap: onRemove,
            child: const Icon(
              Icons.close_rounded,
              size: 14,
              color: Color(0xFF0F766E),
            ),
          ),
        ],
      ),
    );
  }
}
