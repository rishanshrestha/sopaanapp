import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../model/learning_course_model.dart';
import '../viewmodel/learning_viewmodel.dart';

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
  final LearningViewModel _viewModel = LearningViewModel();

  @override
  void dispose() {
    _viewModel.dispose();
    super.dispose();
  }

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
    return ListenableBuilder(
      listenable: _viewModel,
      builder: (context, _) {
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
              children: LearningViewModel.tags.map((t) {
                final selected = t == _viewModel.selectedTag;
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: GestureDetector(
                    onTap: () => _viewModel.selectTag(t),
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

          // Course list (live from Firebase learning_plans, fallback to sample)
          Expanded(
            child: StreamBuilder<List<LearningCourse>>(
              stream: _viewModel.watchCourses(),
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Text(
                        'Error loading learning plans: ${snapshot.error}',
                        style: const TextStyle(color: Color(0xFFB91C1C)),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  );
                }
                if (snapshot.connectionState == ConnectionState.waiting &&
                    !snapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }
                final list = _viewModel.filterCourses(
                  snapshot.data ?? const <LearningCourse>[],
                );

                return ListView(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
                  children: [
                    const Padding(
                      padding: EdgeInsets.only(bottom: 16),
                      child: Text(
                        'Learn what moves your career forward.',
                        style:
                            TextStyle(fontSize: 13, color: Color(0xFF667085)),
                      ),
                    ),
                    if (list.isEmpty)
                      const Padding(
                        padding: EdgeInsets.only(top: 40),
                        child: Center(
                          child: Text(
                            'No courses in this category yet.',
                            style: TextStyle(color: Color(0xFF667085)),
                          ),
                        ),
                      ),
                    ...list.map(_buildCourseCard),
                  ],
                );
              },
            ),
          ),
        ],
      ),
        );
      },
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
          if (course.pdfUrl.isNotEmpty || course.quizQuestions.isNotEmpty) ...[
            Row(
              children: [
                if (course.pdfUrl.isNotEmpty)
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => _showPdfDialog(course),
                      icon: const Icon(Icons.picture_as_pdf_outlined, size: 16),
                      label: const Text('View PDF'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: const Color(0xFF0B1220),
                        side: const BorderSide(color: Color(0xFFE5E7EB)),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                    ),
                  ),
                if (course.pdfUrl.isNotEmpty && course.quizQuestions.isNotEmpty)
                  const SizedBox(width: 8),
                if (course.quizQuestions.isNotEmpty)
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: () => _showQuizDialog(course),
                      icon: const Icon(Icons.quiz_outlined, size: 16),
                      label: Text('Quiz (${course.quizQuestions.length})'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF16B8A6),
                        foregroundColor: Colors.white,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 10),
          ],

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
                  if (course.pdfUrl.isNotEmpty) {
                    _showPdfDialog(course);
                  } else if (course.quizQuestions.isNotEmpty) {
                    _showQuizDialog(course);
                  }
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

  void _showPdfDialog(LearningCourse course) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => _PdfResourcePage(
          course: course,
          onTakeQuiz: course.quizQuestions.isNotEmpty
              ? () => _showQuizDialog(course)
              : null,
        ),
      ),
    );
  }

  void _showPdfDialogLegacy(LearningCourse course) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('${course.title} — PDF'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'PDF Resource Link:',
              style: TextStyle(fontSize: 12, color: Color(0xFF667085)),
            ),
            const SizedBox(height: 6),
            SelectableText(
              course.pdfUrl,
              style: const TextStyle(
                fontSize: 13,
                color: Color(0xFF3B4FD6),
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
        actions: [
          ElevatedButton(
            onPressed: () async {
              final uri = Uri.tryParse(course.pdfUrl);
              if (uri != null &&
                  await launchUrl(uri, mode: LaunchMode.externalApplication)) {
                if (ctx.mounted) Navigator.pop(ctx);
              } else if (ctx.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Could not open PDF link')),
                );
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF16B8A6),
              foregroundColor: Colors.white,
            ),
            child: const Text('Open'),
          ),
          TextButton(
            onPressed: () async {
              await Clipboard.setData(ClipboardData(text: course.pdfUrl));
              if (!ctx.mounted) return;
              Navigator.pop(ctx);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('PDF link copied to clipboard')),
              );
            },
            child: const Text('Copy Link'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  void _showQuizDialog(LearningCourse course) {
    final answers = <int, int>{};
    bool submitted = false;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) {
          int score = 0;
          if (submitted) {
            for (int i = 0; i < course.quizQuestions.length; i++) {
              final correct =
                  (course.quizQuestions[i]['correct_index'] as int?) ?? 0;
              if (answers[i] == correct) score++;
            }
          }
          return AlertDialog(
            title: Text('${course.title} — Quiz'),
            content: SizedBox(
              width: double.maxFinite,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (submitted)
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(10),
                        margin: const EdgeInsets.only(bottom: 12),
                        decoration: BoxDecoration(
                          color: const Color(0xFFE6F9F7),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          'Score: $score / ${course.quizQuestions.length}',
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF0D7A6A),
                          ),
                        ),
                      ),
                    for (int i = 0; i < course.quizQuestions.length; i++) ...[
                      Text(
                        '${i + 1}. ${course.quizQuestions[i]['question'] ?? ''}',
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      const SizedBox(height: 4),
                      ...List.generate(
                        ((course.quizQuestions[i]['options'] as List?) ?? [])
                            .length,
                        (optIdx) {
                          final optText = (course.quizQuestions[i]['options']
                                  as List)[optIdx]
                              .toString();
                          final selected = answers[i] == optIdx;
                          return RadioListTile<int>(
                            dense: true,
                            contentPadding: EdgeInsets.zero,
                            value: optIdx,
                            groupValue: answers[i],
                            title: Text(optText,
                                style: const TextStyle(fontSize: 13)),
                            onChanged: submitted
                                ? null
                                : (val) => setDialogState(() {
                                      if (val != null) answers[i] = val;
                                    }),
                            selected: selected,
                          );
                        },
                      ),
                      const SizedBox(height: 8),
                    ],
                  ],
                ),
              ),
            ),
            actions: [
              if (!submitted)
                ElevatedButton(
                  onPressed: () => setDialogState(() => submitted = true),
                  child: const Text('Submit'),
                ),
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Close'),
              ),
            ],
          );
        },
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

class _PdfResourcePage extends StatelessWidget {
  final LearningCourse course;
  final VoidCallback? onTakeQuiz;

  const _PdfResourcePage({
    required this.course,
    this.onTakeQuiz,
  });

  Future<void> _openExternal(BuildContext context) async {
    final uri = Uri.tryParse(course.pdfUrl);
    if (uri != null &&
        await launchUrl(uri, mode: LaunchMode.externalApplication)) {
      return;
    }
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not open PDF link')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF7F9FC),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        title: Text(
          course.title,
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: Color(0xFF0B1220),
          ),
        ),
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xFFE5E7EB)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Icon(Icons.picture_as_pdf,
                          color: Color(0xFF16B8A6), size: 22),
                      SizedBox(width: 8),
                      Text(
                        'PDF Resource',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF0B1220),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  SelectableText(
                    course.pdfUrl,
                    style: const TextStyle(
                      fontSize: 13,
                      color: Color(0xFF3B4FD6),
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: () => _openExternal(context),
                          icon: const Icon(Icons.open_in_new, size: 16),
                          label: const Text('Open PDF'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF16B8A6),
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      OutlinedButton.icon(
                        onPressed: () async {
                          await Clipboard.setData(
                              ClipboardData(text: course.pdfUrl));
                          if (!context.mounted) return;
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                                content: Text('PDF link copied to clipboard')),
                          );
                        },
                        icon: const Icon(Icons.copy, size: 16),
                        label: const Text('Copy'),
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(
                              vertical: 12, horizontal: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            if (onTakeQuiz != null) ...[
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: onTakeQuiz,
                  icon: const Icon(Icons.quiz_outlined, size: 18),
                  label: Text('Take Quiz (${course.quizQuestions.length})'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF0B1220),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}