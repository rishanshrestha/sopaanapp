import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import '../view/model/freelance_model.dart';

class FreelanceRepo {
  static const List<String> _visibleStatuses = ['Open', 'Published', 'Active'];

  bool get isLoggedIn => FirebaseAuth.instance.currentUser != null;

  Stream<List<FreelanceProject>> projectsStream() {
    return FirebaseFirestore.instance
        .collection('freelance_projects')
        .where('status', whereIn: _visibleStatuses)
        .snapshots()
        .map((snap) => snap.docs
        .map((d) => FreelanceProject.fromMap(d.id, d.data()))
        .toList());
  }

  Future<List<String>> fetchUserSkills() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return [];
    try {
      final snap =
      await FirebaseFirestore.instance.collection('users').doc(uid).get();
      return FreelanceProject.listFrom(snap.data()?['skills']);
    } catch (e) {
      debugPrint('could not read user skills for matching: $e');
      return [];
    }
  }

  Future<Set<String>> fetchAppliedProjectIds() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return <String>{};
    try {
      final snap = await FirebaseFirestore.instance
          .collection('freelance_applications')
          .where('userId', isEqualTo: uid)
          .get();
      return snap.docs
          .map((d) => (d.data()['projectId'] ?? '').toString())
          .where((id) => id.isNotEmpty)
          .toSet();
    } catch (e) {
      debugPrint('could not read freelance applications: $e');
      return <String>{};
    }
  }

  Future<bool> submitProposal({
    required String projectId,
    required String projectTitle,
  }) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) throw StateError('Not signed in');

    final ref = FirebaseFirestore.instance
        .collection('freelance_applications')
        .doc('${user.uid}_$projectId');

    final existing = await ref.get();
    if (existing.exists) return false;

    final now = DateTime.now().toIso8601String();
    await ref.set({
      'projectId': projectId,
      'projectTitle': projectTitle,
      'userId': user.uid,
      'userEmail': user.email ?? '',
      'userName': user.displayName ?? '',
      'status': 'Submitted',
      'createdAt': now,
      'updatedAt': now,
    });
    return true;
  }
}