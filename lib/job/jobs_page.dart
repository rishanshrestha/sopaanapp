import 'package:flutter/material.dart';

import '../components/custom_bottom_nav_bar.dart';
import 'freelance_page.dart';
import 'internship_page.dart';

class JobsPage extends StatefulWidget {
  const JobsPage({super.key, this.initialTab = 0});

  final int initialTab;

  @override
  State<JobsPage> createState() => _JobsPageState();
}

class _JobsPageState extends State<JobsPage> {
  final ValueNotifier<String> _search = ValueNotifier<String>('');

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      initialIndex: widget.initialTab,
      child: Scaffold(
        backgroundColor: const Color(0xFFF7F9FC),
        body: SafeArea(
          bottom: false,
          child: Column(
            children: [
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
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 14, 20, 8),
                child: TextField(
                  onChanged: (v) => _search.value = v,
                  decoration: InputDecoration(
                    hintText: 'Search roles, skills or companies',
                    hintStyle: const TextStyle(color: Color(0xFF9CA3AF), fontSize: 14),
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
              const TabBar(
                labelColor: Color(0xFF14B8A6),
                unselectedLabelColor: Color(0xFF667085),
                indicatorColor: Color(0xFF14B8A6),
                tabs: [
                  Tab(text: 'Internships'),
                  Tab(text: 'Freelance'),
                ],
              ),
              Container(
                width: double.infinity,
                margin: const EdgeInsets.fromLTRB(20, 12, 20, 0),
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
                        'AI Match % is guidance to help you prioritize, not a hiring guarantee. Add skills to your profile for better matches.',
                        style: TextStyle(fontSize: 12, color: Color(0xFF3B4BDB)),
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: TabBarView(
                  children: [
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
}