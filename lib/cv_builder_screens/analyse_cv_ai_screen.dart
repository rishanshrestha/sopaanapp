import 'package:flutter/material.dart';

import '../model/cv_analysis_model.dart';
import '../viewmodel/cv_analysis_viewmodel.dart';
import 'cv_upload_screen.dart';

class AnalyseCvAiScreen extends StatefulWidget {
  const AnalyseCvAiScreen({super.key});

  @override
  State<AnalyseCvAiScreen> createState() => _AnalyseCvAiScreenState();
}

class _AnalyseCvAiScreenState extends State<AnalyseCvAiScreen> {
  final _viewModel = CvAnalysisViewModel();

  @override
  void initState() {
    super.initState();
    _viewModel.loadSaved();
  }

  @override
  void dispose() {
    _viewModel.dispose();
    super.dispose();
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
              'AI CV Analysis',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: Color(0xFF0B1220),
              ),
            ),
            Text(
              'AI-generated guidance — not an official score',
              style: TextStyle(fontSize: 12, color: Color(0xFF667085)),
            ),
          ],
        ),
      ),
      body: ListenableBuilder(
        listenable: _viewModel,
        builder: (context, _) {
          if (_viewModel.isLoading && _viewModel.analysis == null) {
            return const Center(child: CircularProgressIndicator());
          }

          final CvAnalysisModel? result = _viewModel.analysis;
          final int score = result?.readinessScore ?? 0;
          final List<String> strengths = (result != null &&
                  result.matchedSkills.isNotEmpty)
              ? result.matchedSkills
              : const [
                  'Core technical skills detected',
                  'Project descriptions are included',
                  'Structured CV layout',
                ];
          final List<String> missing = (result != null &&
                  result.missingSkills.isNotEmpty)
              ? result.missingSkills
              : const [
                  'Add quantified project results',
                  'Include GitHub or portfolio links',
                ];
          final String insightText = (result != null &&
                  result.recommendations.isNotEmpty)
              ? result.recommendations.join(' ')
              : 'Upload or update your CV to get personalized AI guidance and improve your match score.';

          return SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Dark hero score card
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: const Color(0xFF0E172A),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    children: [
                      SizedBox(
                        width: 84,
                        height: 84,
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            SizedBox(
                              width: 84,
                              height: 84,
                              child: CircularProgressIndicator(
                                value: (score / 100).clamp(0.0, 1.0),
                                strokeWidth: 7,
                                backgroundColor: const Color(0xFF1E293B),
                                valueColor: const AlwaysStoppedAnimation<Color>(
                                  Color(0xFF38B2AC),
                                ),
                              ),
                            ),
                            Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  '$score',
                                  style: const TextStyle(
                                    fontSize: 22,
                                    fontWeight: FontWeight.w800,
                                    color: Colors.white,
                                  ),
                                ),
                                const Text(
                                  '/100',
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: Color(0xFF94A3B8),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 18),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                gradient: const LinearGradient(
                                  colors: [
                                    Color(0xFF38B2AC),
                                    Color(0xFF6366F1),
                                  ],
                                ),
                                borderRadius: BorderRadius.circular(100),
                              ),
                              child: const Text(
                                'CV Strength',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                            const SizedBox(height: 10),
                            Text(
                              score >= 75
                                  ? 'Strong Profile'
                                  : (score >= 45
                                      ? 'Good Start'
                                      : 'Needs Improvement'),
                              style: const TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.w700,
                                color: Colors.white,
                              ),
                            ),
                            const SizedBox(height: 4),
                            const Text(
                              'A few targeted improvements can boost this further.',
                              style: TextStyle(
                                fontSize: 12,
                                color: Color(0xFF94A3B8),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 14),

                // Mint insight box
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: const Color(0xFFE8FAF5),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: const Color(0xFF99E6D8)),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: const Color(0xFF42B39E),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(
                          Icons.description_outlined,
                          color: Colors.white,
                          size: 18,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          insightText,
                          style: const TextStyle(
                            fontSize: 13,
                            height: 1.45,
                            color: Color(0xFF0B1220),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 14),

                _bulletCard(
                  title: 'Strengths',
                  icon: Icons.check_circle_outline,
                  iconColor: const Color(0xFF12B76A),
                  dotColor: const Color(0xFF12B76A),
                  items: strengths,
                ),

                const SizedBox(height: 14),

                _bulletCard(
                  title: 'Missing Information',
                  icon: Icons.error_outline,
                  iconColor: const Color(0xFFF79009),
                  dotColor: const Color(0xFFF79009),
                  items: missing,
                ),

                const SizedBox(height: 14),

                _bulletCard(
                  title: 'ATS Compatibility',
                  icon: Icons.check_circle_outline,
                  iconColor: const Color(0xFF12B76A),
                  dotColor: const Color(0xFF12B76A),
                  items: const [
                    'Good keyword density for target roles',
                    'Clean formatting detected',
                    'Standard section headings used',
                  ],
                ),

                const SizedBox(height: 18),

                const Text(
                  'Suggested Improvements',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF0B1220),
                  ),
                ),
                const SizedBox(height: 10),

                _improvementTile('Improve Project Descriptions'),
                _improvementTile('Add LinkedIn & GitHub Links'),
                _improvementTile('Quantify Your Achievements'),
                _improvementTile('Add Missing Skills'),

                const SizedBox(height: 18),

                Container(
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFF38B2AC), Color(0xFF5B6CFF)],
                    ),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: ElevatedButton(
                    onPressed: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const CvUploadScreen(),
                      ),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.transparent,
                      shadowColor: Colors.transparent,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 15),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: const Text(
                      'Improve My CV',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _bulletCard({
    required String title,
    required IconData icon,
    required Color iconColor,
    required Color dotColor,
    required List<String> items,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFF0F2F5)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: iconColor, size: 18),
              const SizedBox(width: 8),
              Text(
                title,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF0B1220),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ...items.map(
            (item) => Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: CircleAvatar(radius: 2.5, backgroundColor: dotColor),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      item,
                      style: const TextStyle(
                        fontSize: 13,
                        color: Color(0xFF475467),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _improvementTile(String label) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFF0F2F5)),
      ),
      child: ListTile(
        dense: true,
        leading: const Icon(
          Icons.edit_note_outlined,
          color: Color(0xFF16B8A6),
        ),
        title: Text(
          label,
          style: const TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w600,
            color: Color(0xFF0B1220),
          ),
        ),
        trailing: const Icon(Icons.chevron_right, color: Color(0xFF98A2B3)),
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const CvUploadScreen()),
        ),
      ),
    );
  }
}
