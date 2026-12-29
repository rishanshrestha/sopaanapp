import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import '../model/employer_model.dart';
import '../view/model/job_model.dart';
import 'employer_repo.dart';

class EmployerRepoImpl implements EmployerRepo {
  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;

  EmployerRepoImpl({
    FirebaseFirestore? firestore,
    FirebaseAuth? auth,
  })  : _firestore = firestore ?? FirebaseFirestore.instance,
        _auth = auth ?? FirebaseAuth.instance;

  @override
  bool get isLoggedIn => _auth.currentUser != null;

  String? get _uid => _auth.currentUser?.uid;

  @override
  Future<EmployerCompanyModel?> loadCompanyProfile() async {
    final uid = _uid;
    if (uid == null) return null;

    try {
      final doc = await _firestore.collection('companies').doc(uid).get();
      if (doc.exists && doc.data() != null) {
        return EmployerCompanyModel.fromMap(doc.data()!, id: doc.id);
      }
      return EmployerCompanyModel(
        employerId: uid,
        email: _auth.currentUser?.email ?? '',
      );
    } catch (e) {
      debugPrint('EmployerRepoImpl.loadCompanyProfile error: $e');
      return null;
    }
  }

  @override
  Future<void> saveCompanyProfile(EmployerCompanyModel profile) async {
    final uid = _uid;
    if (uid == null) {
      throw StateError('Please log in to save your company profile.');
    }

    final data = EmployerCompanyModel(
      employerId: uid,
      companyName: profile.companyName,
      industry: profile.industry,
      location: profile.location,
      website: profile.website,
      email: profile.email,
      description: profile.description,
    ).toMap();

    await _firestore
        .collection('companies')
        .doc(uid)
        .set(data, SetOptions(merge: true));
  }

  @override
  Future<void> postJob({
    required EmployerCompanyModel company,
    required String title,
    required String location,
    required String type,
    required String experienceLevel,
    required String salaryText,
    required List<String> requirements,
    required String description,
  }) async {
    final uid = _uid;
    if (uid == null) {
      throw StateError('Please log in to post a job.');
    }

    final companyName = company.companyName.trim().isNotEmpty
        ? company.companyName.trim()
        : 'Employer';
    final loc = location.trim().isNotEmpty ? location.trim() : 'Nepal';
    final pay =
    salaryText.trim().isNotEmpty ? salaryText.trim() : 'Competitive';
    final now = DateTime.now().toIso8601String();

    if (type == 'Internship') {
      await _firestore.collection('internships').add({
        'employerId': uid,
        'title': title.trim(),
        'organization': companyName,
        'company': companyName,
        'location': loc,
        'duration': experienceLevel,
        'stipend': pay,
        'skills': requirements,
        'description': description.trim(),
        'status': 'Published',
        'createdAt': now,
      });
      return;
    }

    if (type == 'Freelance') {
      await _firestore.collection('freelance_projects').add({
        'employerId': uid,
        'title': title.trim(),
        'client': companyName,
        'company': companyName,
        'location': loc,
        'duration': experienceLevel,
        'budget': pay,
        'skills': requirements,
        'description': description.trim(),
        'status': 'Published',
        'createdAt': now,
      });
      return;
    }

    final minSalMatch = RegExp(r'\d+').firstMatch(salaryText);
    final minSal =
    minSalMatch != null ? double.tryParse(minSalMatch.group(0)!) ?? 0.0 : 0.0;

    await _firestore.collection('jobs').add({
      'employerId': uid,
      'title': title.trim(),
      'company': companyName,
      'location': loc,
      'type': type,
      'experienceLevel': experienceLevel,
      'salaryText': pay,
      'minSalary': minSal,
      'maxSalary': minSal,
      'requirements': requirements,
      'description': description.trim(),
      'postedDate': 'Just now',
      'status': 'Active',
      'createdAt': now,
    });
  }

  @override
  Future<void> deletePostedJob(String jobId) async {
    await _firestore.collection('jobs').doc(jobId).delete();
  }

  @override
  Stream<List<JobModel>> streamMyPostedJobs() {
    final uid = _uid;
    if (uid == null) return Stream.value(const []);

    return _firestore
        .collection('jobs')
        .where('employerId', isEqualTo: uid)
        .snapshots()
        .map((snap) => snap.docs
        .map((d) => JobModel.fromMap(d.data(), id: d.id))
        .toList())
        .handleError((e) {
      debugPrint('EmployerRepoImpl.streamMyPostedJobs error: $e');
      return <JobModel>[];
    });
  }

  @override
  Stream<List<JobApplicantModel>> streamApplicants() {
    final uid = _uid;
    if (uid == null) return Stream.value(const []);

    return _firestore
        .collection('job_applications')
        .where('employerId', isEqualTo: uid)
        .snapshots()
        .map((snap) {
      final list = snap.docs
          .map((d) => JobApplicantModel.fromMap(d.data(), id: d.id))
          .toList();
      list.sort((a, b) => b.appliedAt.compareTo(a.appliedAt));
      return list;
    }).handleError((e) {
      debugPrint('EmployerRepoImpl.streamApplicants error: $e');
      return <JobApplicantModel>[];
    });
  }
}