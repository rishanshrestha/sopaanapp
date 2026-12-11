import 'package:flutter/material.dart';

// ---------------------------------------------------------------------------
// Model
// ---------------------------------------------------------------------------
class LearningCourse {
  final String id;
  final String title;
  final String tag;
  final String priority; // 'High' or 'Medium'
  final String reason;
  final String duration;
  final String difficulty; // Beginner, Intermediate, Advanced
  final String type;
  final int progress; // 0-100

  const LearningCourse({
    required this.id,
    required this.title,
    required this.tag,
    required this.priority,
    required this.reason,
    required this.duration,
    required this.difficulty,
    required this.type,
    this.progress = 0,
  });
}

// ---------------------------------------------------------------------------
// Sample data. Replace with Firestore or your AI service later.
// ---------------------------------------------------------------------------
const List<LearningCourse> _courses = [
  LearningCourse(
    id: '1',
    title: 'Docker Fundamentals',
    tag: 'Tools',
    priority: 'High',
    reason:
    'Docker is missing from your skills and appears in most Backend Developer job posts.',
    duration: '4 hrs',
    difficulty: 'Beginner',
    type: 'Course',
    progress: 35,
  ),
  LearningCourse(
    id: '2',
    title: 'System Design Basics',
    tag: 'Technical',
    priority: 'High',
    reason: 'Needed for mid-level backend interviews.',
    duration: '8 hrs',
    difficulty: 'Intermediate',
    type: 'Video series',
  ),
  LearningCourse(
    id: '3',
    title: 'Communicating in Interviews',
    tag: 'Soft Skills',
    priority: 'Medium',
    reason: 'Helps you explain projects clearly and confidently.',
    duration: '2 hrs',
    difficulty: 'Beginner',
    type: 'Workshop',
  ),
];

// ---------------------------------------------------------------------------
// Screen
// ---------------------------------------------------------------------------
class PersonalisedLearningScreen extends StatefulWidget {
  const PersonalisedLearningScreen({super.key});

  @override
  State<PersonalisedLearningScreen> createState() =>
      _PersonalisedLearningScreenState();
}

class _PersonalisedLearningScreenState
    extends State<PersonalisedLearningScreen> {
  static const List<String> _tags = [
    'All',
    'Technical',
    'Tools',
    'Soft Skills',
    'Career',
  ];

  String _selectedTag = 'All';

  Color _difficultyColor(String d) {
    switch (d) {
      case 'Beginner':
        return const Color(0xFF12B76A);
      case 'Intermediate':
        return const Color(0xFFF79009);
      default:
        return const Color(0xFFF04438);
    }
  }

  @override
  Widget build(BuildContext context) {
    final filtered = _selectedTag == 'All'
        ? _courses
        : _courses.where((c) => c.tag == _selectedTag).toList();

    return Scaffold(
      backgroundColor: const Color(0xFFF7F9FC),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        toolbarHeight: 64,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Color(0xFF111827)),
          onPressed: () => Navigator.maybePop(context),
        ),
        title: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Learning Plan',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w700,
                color: Color(0xFF0B1220),
              ),
            ),
            Text(
              'Personalized for your career goals',
              style: TextStyle(fontSize: 13, color: Color(0xFF667085)),
            ),
          ],
        ),
      ),
      body: Column(
        children: [
          // Tag filter chips
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
            child: Row(
              children: _tags.map((t) {
                final selected = t == _selectedTag;
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: GestureDetector(
                    onTap: () => setState(() => _selectedTag = t),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 7,
                      ),
                      decoration: BoxDecoration(
                        color:
                        selected ? const Color(0xFF0B1220) : Colors.white,
                        borderRadius: BorderRadius.circular(100),
                        border: Border.all(
                          color: selected
                              ? const Color(0xFF0B1220)
                              : const Color(0xFFE5E7EB),
                          width: 1.5,
                        ),
                      ),
                      child: Text(
                        t,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                          color: selected
                              ? Colors.white
                              : const Color(0xFF667085),
                        ),
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ),

          // Course list
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
              children: [
                const Padding(
                  padding: EdgeInsets.only(bottom: 16),
                  child: Text(
                    'Learn what moves your career forward.',
                    style: TextStyle(fontSize: 13, color: Color(0xFF667085)),
                  ),
                ),
                if (filtered.isEmpty)
                  const Padding(
                    padding: EdgeInsets.only(top: 40),
                    child: Center(
                      child: Text(
                        'No courses in this category yet.',
                        style: TextStyle(color: Color(0xFF667085)),
                      ),
                    ),
                  ),
                ...filtered.map(_buildCourseCard),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCourseCard(LearningCourse course) {
    final isHigh = course.priority == 'High';
    final started = course.progress > 0;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFF0F2F5)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Tag and priority badges
          Row(
            children: [
              _badge(course.tag, const Color(0xFFEEF0FF),
                  const Color(0xFF3B4FD6)),
              const SizedBox(width: 6),
              _badge(
                '${course.priority} Priority',
                isHigh ? const Color(0xFFFEF3F2) : const Color(0xFFFFFBEB),
                isHigh ? const Color(0xFFB91C1C) : const Color(0xFF92400E),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            course.title,
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: Color(0xFF0B1220),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            course.reason,
            style: const TextStyle(
              fontSize: 12,
              color: Color(0xFF667085),
              height: 1.5,
            ),
          ),
          const SizedBox(height: 10),

          // Duration, difficulty, type
          Row(
            children: [
              const Icon(Icons.access_time, size: 12, color: Color(0xFF667085)),
              const SizedBox(width: 4),
              Text(
                course.duration,
                style: const TextStyle(fontSize: 12, color: Color(0xFF667085)),
              ),
              const SizedBox(width: 12),
              Text(
                course.difficulty,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: _difficultyColor(course.difficulty),
                ),
              ),
              const SizedBox(width: 12),
              Text(
                course.type,
                style: const TextStyle(fontSize: 12, color: Color(0xFF9CA3AF)),
              ),
            ],
          ),

          // Progress bar
          if (started) ...[
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Progress',
                  style: TextStyle(fontSize: 11, color: Color(0xFF667085)),
                ),
                Text(
                  '${course.progress}%',
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF16B8A6),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            ClipRRect(
              borderRadius: BorderRadius.circular(100),
              child: LinearProgressIndicator(
                value: course.progress / 100,
                minHeight: 5,
                backgroundColor: const Color(0xFFF0F2F5),
                valueColor:
                const AlwaysStoppedAnimation<Color>(Color(0xFF16B8A6)),
              ),
            ),
          ],
          const SizedBox(height: 12),

          // Action button
          Material(
            color: Colors.transparent,
            child: Ink(
              decoration: BoxDecoration(
                color: started ? const Color(0xFF0B1220) : null,
                gradient: started
                    ? null
                    : const LinearGradient(
                  colors: [Color(0xFF16B8A6), Color(0xFF5B6CFF)],
                ),
                borderRadius: BorderRadius.circular(12),
              ),
              child: InkWell(
                borderRadius: BorderRadius.circular(12),
                onTap: () {
                  // TODO: open the course or update progress
                },
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  alignment: Alignment.center,
                  child: Text(
                    started ? 'Continue Learning' : 'Start Learning',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _badge(String text, Color bg, Color fg) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(100),
      ),
      child: Text(
        text,
        style: TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: fg),
      ),
    );
  }
}