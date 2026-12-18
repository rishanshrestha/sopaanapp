import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import '../model/cv_model.dart';

class CVRepository {
  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;

  CVRepository({
    FirebaseFirestore? firestore,
    FirebaseAuth? auth,
  })  : _firestore = firestore ?? FirebaseFirestore.instance,
        _auth = auth ?? FirebaseAuth.instance;

  String? get currentUid => _auth.currentUser?.uid;

  /// Save or update user CV
  Future<void> saveCV(CVModel cv) async {
    final uid = currentUid;
    if (uid == null) return;

    try {
      final data = cv.toMap();
      data['userId'] = uid;
      data['savedAt'] = FieldValue.serverTimestamp();

      await _firestore.collection('user_cvs').doc(uid).set(
            data,
            SetOptions(merge: true),
          );
    } catch (e) {
      debugPrint('CVRepository.saveCV error: $e');
      rethrow;
    }
  }

  /// Get current user CV
  Future<CVModel?> getCV() async {
    final uid = currentUid;
    if (uid == null) return null;

    try {
      final doc = await _firestore.collection('user_cvs').doc(uid).get();
      if (doc.exists && doc.data() != null) {
        return CVModel.fromMap(doc.data()!);
      }
    } catch (e) {
      debugPrint('CVRepository.getCV error: $e');
    }
    return null;
  }
}

Future<void> saveCV(Map<String, dynamic> cvData) async {
  try {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      throw Exception('Please login first');
    }

    await FirebaseFirestore.instance.collection('users').doc(user.uid).set({
      'cv': cvData,
      'cvUpdatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));

    debugPrint('CV saved successfully');
  } catch (e) {
    debugPrint('Could not save CV: $e');
    rethrow;
  }
}
