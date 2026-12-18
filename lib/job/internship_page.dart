import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:flutter/foundation.dart';

import '../viewmodel/internship_view_model.dart';
import 'internship_screen.dart';

class InternshipsPage extends StatefulWidget {
  const InternshipsPage({super.key, this.search});

  final ValueListenable<String>? search;

  @override
  State<InternshipsPage> createState() => _InternshipsPageState();
}

class _InternshipsPageState extends State<InternshipsPage> {
  late final InternshipViewModel vm;
  late final String _tag = identityHashCode(this).toString();

  @override
  void initState() {
    super.initState();
    vm = Get.put(InternshipViewModel(), tag: _tag);
  }

  @override
  void dispose() {
    Get.delete<InternshipViewModel>(tag: _tag);
    super.dispose();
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
      // internships is only read when there is an error, so list updates do
      // not rebuild this page (the screen updates itself through the stream).
      if (vm.errorMessage.value.isNotEmpty && vm.internships.isEmpty) {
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
      return InternshipsScreen(stream: vm.cardStream(), search: widget.search);
    });
  }
}