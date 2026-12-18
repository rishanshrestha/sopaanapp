import 'package:cloud_firestore/cloud_firestore.dart';

import '../model/learning_course_model.dart';

class LearningRepository {
  final FirebaseFirestore _firestore;

  LearningRepository({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  Stream<List<LearningCourse>> watchLearningPlans() {
    return _firestore.collection('learning_plans').snapshots().map((snapshot) {
      return snapshot.docs
          .map((d) => LearningCourse.fromMap(d.id, d.data()))
          .toList();
    });
  }
}
