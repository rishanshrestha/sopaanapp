import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import '../model/job_filter_model.dart';
import '../model/job_model.dart';

class JobRepository {
  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;

  JobRepository({FirebaseFirestore? firestore, FirebaseAuth? auth})
      : _firestore = firestore ?? FirebaseFirestore.instance,
        _auth = auth ?? FirebaseAuth.instance;

  /// Stream of active jobs from Firestore with optional seed fallback
  Stream<List<JobModel>> streamJobs() {
    return _firestore
        .collection('jobs')
        .snapshots()
        .asyncMap((snap) async {
          if (snap.docs.isEmpty) {
            await seedSampleJobsIfEmpty();
          }
          final userSavedIds = await _fetchUserSavedJobIds();
          return snap.docs.map((doc) {
            final isSaved = userSavedIds.contains(doc.id);
            return JobModel.fromMap(doc.data(), id: doc.id, isSaved: isSaved);
          }).toList();
        })
        .handleError((e) {
          debugPrint('JobRepository.streamJobs error: $e');
          return <JobModel>[];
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

  /// Seed initial sample tech jobs into Firestore if empty
  Future<void> seedSampleJobsIfEmpty() async {
    try {
      final snap = await _firestore.collection('jobs').limit(1).get();
      if (snap.docs.isNotEmpty) return;

      final sampleJobs = [
        {
          'title': 'Senior Flutter & Mobile Developer',
          'company': 'Sopaan Tech Labs',
          'location': 'Kathmandu',
          'type': 'Full-time',
          'experienceLevel': 'Senior level',
          'minSalary': 120000,
          'maxSalary': 180000,
          'salaryText': '\$120,000 - \$180,000 / yr',
          'matchScore': 95,
          'requirements': ['Flutter', 'Dart', 'Firebase', 'GetX', 'REST API', 'Git'],
          'description':
              'Build cross-platform mobile apps for millions of users with Flutter, Firebase, and clean state management architecture.',
          'postedDate': '2 hours ago',
        },
        {
          'title': 'Frontend React Developer',
          'company': 'CloudScale Systems',
          'location': 'Lalitpur',
          'type': 'Full-time',
          'experienceLevel': 'Mid level',
          'minSalary': 85000,
          'maxSalary': 130000,
          'salaryText': '\$85,000 - \$130,000 / yr',
          'matchScore': 88,
          'requirements': ['React', 'TypeScript', 'Next.js', 'CSS', 'Redux', 'Git'],
          'description':
              'Architect modern, responsive web portals using Next.js, React Server Components, and Tailwind CSS.',
          'postedDate': '1 day ago',
        },
        {
          'title': 'AI & Machine Learning Engineer',
          'company': 'NeuroCode AI',
          'location': 'Remote',
          'type': 'Full-time',
          'experienceLevel': 'Senior level',
          'minSalary': 135000,
          'maxSalary': 200000,
          'salaryText': '\$135,000 - \$200,000 / yr',
          'matchScore': 92,
          'requirements': ['Python', 'TensorFlow', 'PyTorch', 'SQL', 'NLP', 'Docker'],
          'description':
              'Train and deploy generative AI, NLP models, and computer vision algorithms for enterprise cloud services.',
          'postedDate': '3 days ago',
        },
        {
          'title': 'UI/UX Product Designer',
          'company': 'DesignCraft Studio',
          'location': 'Pokhara',
          'type': 'Contract',
          'experienceLevel': 'Mid level',
          'minSalary': 65000,
          'maxSalary': 95000,
          'salaryText': '\$65,000 - \$95,000 / yr',
          'matchScore': 84,
          'requirements': ['Figma', 'UI Design', 'UX Research', 'Prototyping', 'CSS'],
          'description':
              'Design intuitive mobile and desktop UI components, user flows, and interactive design systems.',
          'postedDate': '4 days ago',
        },
        {
          'title': 'Backend Python Microservices Engineer',
          'company': 'DataStream Technologies',
          'location': 'Remote',
          'type': 'Full-time',
          'experienceLevel': 'Senior level',
          'minSalary': 110000,
          'maxSalary': 160000,
          'salaryText': '\$110,000 - \$160,000 / yr',
          'matchScore': 89,
          'requirements': ['Python', 'FastAPI', 'PostgreSQL', 'Docker', 'Redis', 'AWS'],
          'description':
              'Engineer high-throughput async microservices using FastAPI, Redis caching, and PostgreSQL databases.',
          'postedDate': '5 days ago',
        },
        {
          'title': 'Junior Mobile App Intern',
          'company': 'Sopaan Innovations',
          'location': 'Kathmandu',
          'type': 'Internship',
          'experienceLevel': 'Entry level',
          'minSalary': 25000,
          'maxSalary': 40000,
          'salaryText': '\$25,000 - \$40,000 / yr',
          'matchScore': 96,
          'requirements': ['Flutter', 'Dart', 'Git', 'Firebase'],
          'description':
              'Learn and contribute to real-world mobile app features under senior engineering mentorship.',
          'postedDate': '1 day ago',
        },
      ];

      for (final job in sampleJobs) {
        await _firestore.collection('jobs').add({
          ...job,
          'createdAt': FieldValue.serverTimestamp(),
        });
      }
      debugPrint('JobRepository: Successfully seeded sample jobs to Firestore.');
    } catch (e) {
      debugPrint('Error seeding sample jobs: $e');
    }
  }
}
