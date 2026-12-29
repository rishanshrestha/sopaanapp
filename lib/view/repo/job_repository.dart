import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import '../model/job_filter_model.dart';
import '../model/job_model.dart';

class JobRepository {
  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;
  List<JobModel>? _cachedJobs;

  List<JobModel>? get cachedJobs => _cachedJobs;

  JobRepository({FirebaseFirestore? firestore, FirebaseAuth? auth})
      : _firestore = firestore ?? FirebaseFirestore.instance,
        _auth = auth ?? FirebaseAuth.instance;

  /// Stream of active jobs from Firestore
  Stream<List<JobModel>> streamJobs() {
    return _firestore
        .collection('jobs')
        .snapshots()
        .where((snap) => !(snap.docs.isEmpty && snap.metadata.isFromCache))
        .asyncMap((snap) async {
          final userSavedIds = await _fetchUserSavedJobIds();
          final jobs = snap.docs.map((doc) {
            final isSaved = userSavedIds.contains(doc.id);
            return JobModel.fromMap(doc.data(), id: doc.id, isSaved: isSaved);
          }).toList();
          _cachedJobs = jobs;
          return jobs;
        })
        .handleError((e) {
          debugPrint('JobRepository.streamJobs error: $e');
          return _cachedJobs ?? <JobModel>[];
        });
  }

  /// Stream of all opportunities (jobs + internships + freelance)
  Stream<List<JobModel>> streamAllOpportunities() {
    return _firestore.collection('jobs').snapshots().asyncMap((jobsSnap) async {
      final userSavedIds = await _fetchUserSavedJobIds();
      final list = <JobModel>[];

      for (final doc in jobsSnap.docs) {
        list.add(JobModel.fromMap(
          doc.data(),
          id: doc.id,
          isSaved: userSavedIds.contains(doc.id),
        ));
      }

      try {
        final internSnap = await _firestore.collection('internships').get();
        for (final doc in internSnap.docs) {
          final data = Map<String, dynamic>.from(doc.data());
          data['type'] ??= 'Internship';
          list.add(JobModel.fromMap(
            data,
            id: doc.id,
            isSaved: userSavedIds.contains(doc.id),
          ));
        }
      } catch (e) {
        debugPrint('JobRepository.streamAllOpportunities internships error: $e');
      }

      try {
        final freelanceSnap =
            await _firestore.collection('freelance_projects').get();
        for (final doc in freelanceSnap.docs) {
          final data = Map<String, dynamic>.from(doc.data());
          data['type'] ??= 'Freelance';
          list.add(JobModel.fromMap(
            data,
            id: doc.id,
            isSaved: userSavedIds.contains(doc.id),
          ));
        }
      } catch (e) {
        debugPrint('JobRepository.streamAllOpportunities freelance error: $e');
      }

      _cachedJobs = list;
      return list;
    }).handleError((e) {
      debugPrint('JobRepository.streamAllOpportunities error: $e');
      return _cachedJobs ?? <JobModel>[];
    });
  }

  /// Stream of active internships
  Stream<List<InternshipModel>> streamInternships() {
    return _firestore
        .collection('internships')
        .snapshots()
        .map((snap) => snap.docs
            .map((doc) => InternshipModel.fromMap(doc.data(), id: doc.id))
            .toList())
        .handleError((e) {
      debugPrint('JobRepository.streamInternships error: $e');
      return <InternshipModel>[];
    });
  }

  /// Combined Filter logic for Jobs
  List<JobModel> filterJobs(
    List<JobModel> jobs,
    JobFilterModel filter, {
    List<String> userSkills = const [],
  }) {
    final query = filter.searchQuery.trim().toLowerCase();

    return jobs.where((job) {
      // 1. Search Query Filter
      if (query.isNotEmpty) {
        final text = [
          job.title,
          job.company,
          job.location,
          job.type,
          job.experienceLevel,
          job.description,
          ...job.requirements,
        ].join(' ').toLowerCase();

        if (!text.contains(query)) return false;
      }

      // 2. Location Filter
      if (filter.location != 'All') {
        final loc = job.location.toLowerCase();
        final filterLoc = filter.location.toLowerCase();
        if (filterLoc == 'remote') {
          if (!loc.contains('remote') && !job.type.toLowerCase().contains('remote')) {
            return false;
          }
        } else if (!loc.contains(filterLoc)) {
          return false;
        }
      }

      // 3. Job Type Filter
      if (filter.jobType != 'All') {
        final type = job.type.toLowerCase();
        final filterType = filter.jobType.toLowerCase();
        if (!type.contains(filterType)) return false;
      }

      // 4. Experience Level Filter
      if (filter.experienceLevel != 'All') {
        final exp = job.experienceLevel.toLowerCase();
        final filterExp = filter.experienceLevel.toLowerCase();
        if (!exp.contains(filterExp)) return false;
      }

      // 5. Minimum Salary Filter
      if (filter.minSalary > 0) {
        if (job.minSalary > 0 && job.minSalary < filter.minSalary) {
          return false;
        }
      }

      // 6. Selected Skills Filter (Must match at least one selected skill tag)
      if (filter.selectedSkills.isNotEmpty) {
        final jobSkills = job.requirements.map((s) => s.toLowerCase()).toList();
        final hasSkillMatch = filter.selectedSkills.any(
          (skill) => jobSkills.any((js) => js.contains(skill.toLowerCase())),
        );
        if (!hasSkillMatch) return false;
      }

      // 7. Saved Jobs Only Filter
      if (filter.savedOnly && !job.isSaved) {
        return false;
      }

      return true;
    }).toList();
  }

  /// Toggle job bookmark in Firestore user document
  Future<void> toggleSaveJob(String jobId, bool currentSavedState) async {
    final uid = _auth.currentUser?.uid;
    if (uid == null) return;

    final userRef = _firestore.collection('users').doc(uid);
    if (currentSavedState) {
      await userRef.set({
        'savedJobs': FieldValue.arrayRemove([jobId])
      }, SetOptions(merge: true));
    } else {
      await userRef.set({
        'savedJobs': FieldValue.arrayUnion([jobId])
      }, SetOptions(merge: true));
    }
  }

  Future<Set<String>> _fetchUserSavedJobIds() async {
    final uid = _auth.currentUser?.uid;
    if (uid == null) return {};
    try {
      final snap = await _firestore.collection('users').doc(uid).get();
      final data = snap.data();
      if (data != null && data.containsKey('savedJobs')) {
        final list = data['savedJobs'] as List?;
        if (list != null) {
          return list.map((e) => e.toString()).toSet();
        }
      }
    } catch (e) {
      debugPrint('Error fetching saved jobs: $e');
    }
    return {};
  }

  /// Add a new job to Firestore (admin panel)
  Future<void> addJob(JobModel job) async {
    final docRef = job.id.isNotEmpty
        ? _firestore.collection('jobs').doc(job.id)
        : _firestore.collection('jobs').doc();
    final data = job.copyWith(id: docRef.id).toMap()
      ..['createdAt'] = FieldValue.serverTimestamp();
    await docRef.set(data);
  }
  Future<void> applyToJob(JobModel job) async {
    final user = _auth.currentUser;
    if (user == null) {
      throw StateError('Please log in to apply for jobs.');
    }

    final userDoc = await _firestore.collection('users').doc(user.uid).get();
    final userData = userDoc.data() ?? {};
    final name = (userData['displayName'] ??
        userData['fullName'] ??
        user.displayName ??
        user.email?.split('@').first ??
        'Applicant')
        .toString();
    final rawSkills = userData['skills'];
    final skills = rawSkills is List
        ? rawSkills.map((e) => e.toString().trim()).where((s) => s.isNotEmpty).toList()
        : <String>[];

    await _firestore
        .collection('job_applications')
        .doc('${user.uid}_${job.id}')
        .set({
      'jobId': job.id,
      'jobTitle': job.title,
      'company': job.company,
      'employerId': job.employerId,
      'applicantId': user.uid,
      'applicantName': name,
      'applicantEmail': user.email ?? '',
      'applicantSkills': skills,
      'status': 'Submitted',
      'appliedAt': DateTime.now().toIso8601String(),
    });
  }
}
