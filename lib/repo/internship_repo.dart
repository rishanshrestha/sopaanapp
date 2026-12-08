import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import '../view/model/internship_model.dart';

class InternshipRepo {
  static const List<String> _visibleStatuses = ['Published', 'Active'];

  Stream<List<Internship>> internshipsStream() {
    return FirebaseFirestore.instance
        .collection('internships')
        .where('status', whereIn: _visibleStatuses)
        .snapshots()
        .map((snap) => snap.docs
        .map((d) => Internship.fromMap(d.id, d.data()))
        .toList());
  }

  Future<List<String>> fetchUserSkills() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return [];
    try {
      final snap =
      await FirebaseFirestore.instance.collection('users').doc(uid).get();
      return Internship.listFrom(snap.data()?['skills']);
    } catch (e) {
      debugPrint('could not read user skills for matching: $e');
      return [];
    }
  }
}