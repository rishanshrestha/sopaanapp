import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../view/model/skill_gap_view_model.dart';
import 'skill_gap_screen.dart';


class SkillGapPage extends StatefulWidget {
  const SkillGapPage({super.key});

  @override
  State<SkillGapPage> createState() => _SkillGapPageState();
}

class _SkillGapPageState extends State<SkillGapPage> {
  late final SkillGapViewModel vm;

  @override
  void initState() {
    super.initState();
    vm = Get.put(SkillGapViewModel());
  }

  @override
  void dispose() {
    Get.delete<SkillGapViewModel>();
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
      if (!vm.loggedIn.value) {
        return const Scaffold(
          backgroundColor: Color(0xFFF7F9FC),
          body: Center(child: Text('Log in to see your skill gap.')),
        );
      }
      if (vm.errorMessage.value.isNotEmpty) {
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
      return SkillGapScreen(
        targetRole: vm.targetRole.value,
        readiness: vm.readiness.value,
        haveSkills: vm.haveSkills.toList(),
        gapSkills:
        vm.gapSkills.map((g) => SkillGapItem(g.name, g.priority)).toList(),
        insightText: vm.insight.value,
      );
    });
  }
}