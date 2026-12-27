import 'package:flutter/material.dart';

import '../viewmodel/mock_interview_viewmodel.dart';

class AiMockInterviewScreen extends StatefulWidget {
  final String targetRole;
  final List<String> skills;

  const AiMockInterviewScreen({
    super.key,
    this.targetRole = 'Backend Developer',
    this.skills = const ['Python', 'REST API'],
  });

  @override
  State<AiMockInterviewScreen> createState() => _AiMockInterviewScreenState();
}

class _AiMockInterviewScreenState extends State<AiMockInterviewScreen> {
  final _viewModel = MockInterviewViewModel();
  final Map<int, TextEditingController> _answerCtrls = {};

  @override
  void initState() {
    super.initState();
    _viewModel.loadQuestions(
      targetRole: widget.targetRole,
      skills: widget.skills,
    );
  }

  @override
  void dispose() {
    for (final c in _answerCtrls.values) {
      c.dispose();
    }
    _viewModel.dispose();
    super.dispose();
  }

  TextEditingController _ctrlFor(int index) {
    return _answerCtrls.putIfAbsent(index, () => TextEditingController());
  }

  Future<void> _submit() async {
    final qaList = <Map<String, String>>[];
    for (int i = 0; i < _viewModel.questions.length; i++) {
      qaList.add({
        'question': _viewModel.questions[i],
        'answer': _ctrlFor(i).text.trim(),
      });
    }
    await _viewModel.submitAnswers(
      targetRole: widget.targetRole,
      qaList: qaList,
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
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'AI Mock Interview',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: Color(0xFF0B1220),
              ),
            ),
            Text(
              '${widget.targetRole} · Medium Priority',
              style: const TextStyle(fontSize: 12, color: Color(0xFF667085)),
            ),
          ],
        ),
      ),
      body: ListenableBuilder(
        listenable: _viewModel,
        builder: (context, _) {
          if (_viewModel.isLoading && _viewModel.questions.isEmpty) {
            return const Center(child: CircularProgressIndicator());
          }
          final eval = _viewModel.evaluation;
          return SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (int i = 0; i < _viewModel.questions.length; i++) ...[
                  Container(
                    margin: const EdgeInsets.only(bottom: 14),
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: const Color(0xFFE5E7EB)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Q${i + 1}. ${_viewModel.questions[i]}',
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF0B1220),
                          ),
                        ),
                        const SizedBox(height: 10),
                        TextField(
                          controller: _ctrlFor(i),
                          maxLines: 3,
                          decoration: InputDecoration(
                            hintText: 'Type your answer...',
                            filled: true,
                            fillColor: const Color(0xFFF8FAFC),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide:
                                  const BorderSide(color: Color(0xFFE5E7EB)),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                Container(
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFF16B8A6), Color(0xFF5B6CFF)],
                    ),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: ElevatedButton(
                    onPressed: _viewModel.isLoading ? null : _submit,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.transparent,
                      shadowColor: Colors.transparent,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: Text(
                      _viewModel.isLoading
                          ? 'Evaluating...'
                          : 'Submit & Get AI Feedback',
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
                if (eval != null) ...[
                  const SizedBox(height: 18),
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
                        Text(
                          'Interview Score: ${eval.score}%',
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF0D7A6A),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(eval.feedback,
                            style: const TextStyle(fontSize: 13)),
                        if (eval.improvements.isNotEmpty) ...[
                          const SizedBox(height: 8),
                          ...eval.improvements.map(
                            (tip) => Text('• $tip',
                                style: const TextStyle(
                                    fontSize: 12.5, color: Color(0xFF475467))),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ],
            ),
          );
        },
      ),
    );
  }
}
