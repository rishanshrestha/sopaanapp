import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:flutter/foundation.dart';

import '../viewmodel/freelance_view_model.dart';
import '../view/model/freelance_model.dart';
import 'freelance_screen.dart';

class FreelancePage extends StatefulWidget {
  const FreelancePage({super.key, this.search});

  final ValueListenable<String>? search;

  @override
  State<FreelancePage> createState() => _FreelancePageState();
}

class _FreelancePageState extends State<FreelancePage> {
  late final FreelanceViewModel vm;
  late final String _tag = identityHashCode(this).toString();

  @override
  void initState() {
    super.initState();
    vm = Get.put(FreelanceViewModel(), tag: _tag);
  }

  @override
  void dispose() {
    Get.delete<FreelanceViewModel>(tag: _tag);
    super.dispose();
  }

  Future<void> _onApply(Map<String, dynamic> gig) async {
    final title = (gig['title'] ?? 'this project').toString();
    final result = await vm.apply(
      projectId: (gig['id'] ?? '').toString(),
      title: title,
    );
    if (!mounted) return;

    switch (result) {
      case ApplyResult.submitted:
        Get.snackbar(
          'Proposal Submitted!',
          'Your application for "$title" has been submitted.',
          snackPosition: SnackPosition.BOTTOM,
          backgroundColor: const Color(0xFF16B8A6),
          colorText: Colors.white,
          margin: const EdgeInsets.all(16),
          borderRadius: 12,
        );
      case ApplyResult.alreadyApplied:
        Get.snackbar(
          'Already Applied',
          'You have already applied for "$title".',
          snackPosition: SnackPosition.BOTTOM,
          backgroundColor: const Color(0xFF0B1220),
          colorText: Colors.white,
          margin: const EdgeInsets.all(16),
          borderRadius: 12,
        );
      case ApplyResult.notLoggedIn:
        Get.snackbar(
          'Login Required',
          'Please log in to apply for projects.',
          snackPosition: SnackPosition.BOTTOM,
          backgroundColor: const Color(0xFF0B1220),
          colorText: Colors.white,
          margin: const EdgeInsets.all(16),
          borderRadius: 12,
        );
      case ApplyResult.failed:
        Get.snackbar(
          'Could not submit',
          'Something went wrong. Please try again.',
          snackPosition: SnackPosition.BOTTOM,
          backgroundColor: const Color(0xFF0B1220),
          colorText: Colors.white,
          margin: const EdgeInsets.all(16),
          borderRadius: 12,
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      if (vm.isLoading.value) {
        return const Scaffold(
          backgroundColor: Color(0xFFF7F9FC),
          body: Center(
            child: CircularProgressIndicator(color: Color(0xFF16B8A6)),
          ),
        );
      }

      if (vm.errorMessage.value.isNotEmpty && vm.projects.isEmpty) {
        return Scaffold(
          backgroundColor: const Color(0xFFF7F9FC),
          body: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(vm.errorMessage.value),
                const SizedBox(height: 12),
                ElevatedButton(
                  onPressed: () => vm.load(),
                  child: const Text('Try again'),
                ),
              ],
            ),
          ),
        );
      }
      return FreelanceScreen(stream: vm.cardStream(), onApply: _onApply, search: widget.search);
    });
  }
}