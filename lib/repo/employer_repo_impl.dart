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
  Future<void> syncEmployerUser({String? displayName}) async {
    final user = _auth.currentUser;
    if (user == null) return;
    final docRef = _firestore.collection('employer_users').doc(user.uid);
    final snap = await docRef.get();
    final isNew = !snap.exists;

    final data = <String, dynamic>{
      'uid': user.uid,
      'email': user.email ?? '',
      'displayName': (displayName != null && displayName.isNotEmpty)
          ? displayName
          : (user.displayName ?? ''),
      'photoURL': user.photoURL ?? '',
      'role': 'employer',
      'lastSeen': FieldValue.serverTimestamp(),
    };

    if (isNew) {
      data['createdAt'] = FieldValue.serverTimestamp();
    }

    await docRef.set(data, SetOptions(merge: true));
  }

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
      logoUrl: profile.logoUrl,
      establishedIn: profile.establishedIn,
      certifications: profile.certifications,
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
    required DateTime validFrom,
    required DateTime expiresAt,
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
    final minSalMatch = RegExp(r'\d+').firstMatch(salaryText);
    final minSal =
    minSalMatch != null ? double.tryParse(minSalMatch.group(0)!) ?? 0.0 : 0.0;

    final jobDoc = {
      'employerId': uid,
      'title': title.trim(),
      'company': companyName,
      'organization': companyName,
      'client': companyName,
      'location': loc,
      'type': type,
      'experienceLevel': experienceLevel,
      'duration': experienceLevel,
      'salaryText': pay,
      'stipend': pay,
      'budget': pay,
      'minSalary': minSal,
      'maxSalary': minSal,
      'requirements': requirements,
      'skills': requirements,
      'description': description.trim(),
      'validFrom': validFrom.toIso8601String(),
      'expiresAt': expiresAt.toIso8601String(),
      'postedDate': 'Just now',
      'status': type == 'Internship' || type == 'Freelance'
          ? 'Published'
          : 'Active',
      'createdAt': now,
    };

    // Always write to `jobs` (so it appears in Employer Posted Jobs & All Jobs),
    // and also mirror to `internships` or `freelance_projects` when applicable.
    await _firestore.collection('jobs').add(jobDoc);
    if (type == 'Internship') {
      await _firestore.collection('internships').add(jobDoc);
    } else if (type == 'Freelance') {
      await _firestore.collection('freelance_projects').add(jobDoc);
    }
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
  Stream<List<JobApplicantModel>> streamApplicantsForJob(String jobId) {
    return _firestore
        .collection('job_applications')
        .where('jobId', isEqualTo: jobId)
        .snapshots()
        .map((snap) {
      final list = snap.docs
          .map((d) => JobApplicantModel.fromMap(d.data(), id: d.id))
          .toList();
      list.sort((a, b) => b.appliedAt.compareTo(a.appliedAt));
      return list;
    }).handleError((e) {
      debugPrint('EmployerRepoImpl.streamApplicantsForJob error: $e');
      return <JobApplicantModel>[];
    });
  }

  @override
  Future<Map<String, dynamic>?> fetchApplicantProfile(String applicantId) async {
    if (applicantId.isEmpty) return null;
    final doc = await _firestore.collection('users').doc(applicantId).get();
    return doc.data();
  }
}