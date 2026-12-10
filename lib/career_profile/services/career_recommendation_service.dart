import 'dart:math';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import '../../model/career_recommendation_model.dart';

class CareerRecommendationService {
  static final FirebaseFirestore _db = FirebaseFirestore.instance;
  static final FirebaseAuth _auth = FirebaseAuth.instance;

  static DocumentReference<Map<String, dynamic>>? get _userDoc {
    final uid = _auth.currentUser?.uid;
    if (uid == null) return null;
    return _db.collection('users').doc(uid);
  }

  /// Stream of saved recommendations from Firestore
  static Stream<List<CareerRecommendation>> streamRecommendations() {
    final doc = _userDoc;
    if (doc == null) return Stream.value([]);
    return doc.snapshots().map((snap) {
      final data = snap.data();
      if (data == null || !data.containsKey('careerRecommendations')) {
        return [];
      }
      final rawList = data['careerRecommendations'] as List?;
      if (rawList == null) return [];
      return rawList
          .whereType<Map<String, dynamic>>()
          .map((m) => CareerRecommendation.fromMap(m))
          .toList();
    });
  }

  /// Runs the ML Recommendation Engine based on user profile skills & target role
  static Future<List<CareerRecommendation>> generateAndSaveRecommendations({
    String targetRoleFilter = '',
  }) async {
    final doc = _userDoc;
    if (doc == null) {
      throw Exception('User is not logged in.');
    }

    // 1. Fetch user skills and projects from Firestore
    final snap = await doc.get();
    final data = snap.data() ?? {};

    final rawSkills = data['skills'] as List? ?? [];
    final rawProjects = data['projects'] as List? ?? [];
    final aiAnalysis = data['aiCareerAnalysis'] as Map<String, dynamic>? ?? {};
    final effectiveTargetRole = targetRoleFilter.isNotEmpty
        ? targetRoleFilter
        : (data['targetRole']?.toString() ?? '');

    final userSkills = <String>[];
    for (final s in rawSkills) {
      if (s is Map) {
        final val = s['name'] ?? s['title'];
        if (val != null && val.toString().trim().isNotEmpty) {
          userSkills.add(val.toString().trim());
        }
      } else if (s is String && s.trim().isNotEmpty) {
        userSkills.add(s.trim());
      }
    }

    final analysisSkills = aiAnalysis['detectedSkills'] as List? ??
        aiAnalysis['skills'] as List? ??
        [];
    for (final s in analysisSkills) {
      final val = s.toString().trim();
      if (val.isNotEmpty && !userSkills.contains(val)) {
        userSkills.add(val);
      }
    }

    for (final p in rawProjects) {
      if (p is String && p.trim().isNotEmpty) {
        final title = p.split('—').first.trim();
        userSkills.add(title);
      }
    }

    // 2. Compute recommendations using ML Recommender Engine
    final recommendations = _computeMlRecommendations(
      userSkills: userSkills,
      targetRole: effectiveTargetRole,
    );

    // 3. Save recommendations to Firestore
    await doc.set({
      'careerRecommendations': recommendations.map((r) => r.toMap()).toList(),
      'lastRecommendationUpdate': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));

    debugPrint('ML RECOMMENDATIONS: Saved ${recommendations.length} roles to Firestore');
    return recommendations;
  }

  // ---------------------------------------------------------------------------
  // ML TF-IDF & COSINE SIMILARITY RECOMMENDER ENGINE (ON-DEVICE EXECUTABLE)
  // ---------------------------------------------------------------------------
  static List<CareerRecommendation> _computeMlRecommendations({
    required List<String> userSkills,
    required String targetRole,
  }) {
    final userSkillSet = userSkills.map((s) => s.toLowerCase().trim()).toSet();
    final userTokens = _tokenize('${userSkills.join(' ')} $targetRole');

    final results = <CareerRecommendation>[];

    for (final career in _careerKnowledgeBase) {
      final reqSkillsList = (career['required_skills'] as List<String>);
      final requiredSkills = reqSkillsList
          .map((s) => s.toLowerCase())
          .toSet();

      // Cosine similarity on token TF-IDF representation
      final careerTokens = _tokenize(
        '${career['title']} ${career['category']} ${reqSkillsList.join(' ')} ${career['description']}',
      );
      final cosSim = _calculateCosineSimilarity(userTokens, careerTokens);

      // Direct skill intersection
      final matchingSkillsSet = userSkillSet.intersection(requiredSkills);
      final missingSkillsSet = requiredSkills.difference(userSkillSet);

      final skillRatio = requiredSkills.isNotEmpty
          ? matchingSkillsSet.length / requiredSkills.length
          : 0.0;

      double rawScore = (cosSim * 45.0) + (skillRatio * 55.0);

      if (targetRole.isNotEmpty &&
          career['title']
              .toString()
              .toLowerCase()
              .contains(targetRole.toLowerCase())) {
        rawScore += 15.0;
      }

      final matchScore = min(98, max(38, rawScore.round()));

      results.add(
        CareerRecommendation(
          id: career['id'].toString(),
          roleTitle: career['title'].toString(),
          category: career['category'].toString(),
          matchScore: matchScore,
          salaryRange: career['salary_range'].toString(),
          demandGrowth: career['growth_projection'].toString(),
          description: career['description'].toString(),
          matchingSkills: matchingSkillsSet
              .map((s) => _capitalize(s))
              .toList(),
          missingSkills: missingSkillsSet
              .map((s) => _capitalize(s))
              .toList(),
          roadmapSteps: List<String>.from(career['roadmap'] as List),
        ),
      );
    }

    // Sort descending by match score
    results.sort((a, b) => b.matchScore.compareTo(a.matchScore));
    return results;
  }

  static List<String> _tokenize(String text) {
    return text
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9/+-]'), ' ')
        .split(RegExp(r'\s+'))
        .where((t) => t.length > 1)
        .toList();
  }

  static double _calculateCosineSimilarity(
      List<String> tokensA, List<String> tokensB) {
    if (tokensA.isEmpty || tokensB.isEmpty) return 0.0;
    final tfA = <String, int>{};
    final tfB = <String, int>{};

    for (final t in tokensA) {
      tfA[t] = (tfA[t] ?? 0) + 1;
    }
    for (final t in tokensB) {
      tfB[t] = (tfB[t] ?? 0) + 1;
    }

    final vocab = {...tfA.keys, ...tfB.keys};
    double dot = 0.0;
    double normA = 0.0;
    double normB = 0.0;

    for (final word in vocab) {
      final valA = (tfA[word] ?? 0).toDouble();
      final valB = (tfB[word] ?? 0).toDouble();
      dot += valA * valB;
      normA += valA * valA;
      normB += valB * valB;
    }

    if (normA == 0 || normB == 0) return 0.0;
    return dot / (sqrt(normA) * sqrt(normB));
  }

  static String _capitalize(String str) {
    if (str.isEmpty) return str;
    return str.split(' ').map((w) {
      if (w.isEmpty) return w;
      return w[0].toUpperCase() + w.substring(1);
    }).join(' ');
  }

  // ---------------------------------------------------------------------------
  // CAREER KNOWLEDGE BASE
  // ---------------------------------------------------------------------------
  static const _careerKnowledgeBase = [
    {
      'id': 'flutter_dev',
      'title': 'Senior Flutter & Mobile Developer',
      'category': 'Mobile Development',
      'salary_range': '\$95,000 - \$145,000',
      'growth_projection': '+24% High Demand',
      'required_skills': [
        'flutter',
        'dart',
        'firebase',
        'state management',
        'getx',
        'provider',
        'bloc',
        'rest api',
        'git',
        'sqlite',
        'android',
        'ios'
      ],
      'description':
          'Specializes in building high-performance cross-platform mobile applications using Flutter and Dart with Firebase integration.',
      'roadmap': [
        'Master Dart 3 advanced language features and asynchronous programming',
        'Implement robust State Management (Bloc / Provider / Riverpod / GetX)',
        'Integrate Firebase Authentication, Firestore, and Cloud Functions',
        'Build offline-first caching using Hive, Isar, or Sqflite',
        'Configure CI/CD pipelines with GitHub Actions and Fastlane'
      ]
    },
    {
      'id': 'ai_ml_engineer',
      'title': 'AI & Machine Learning Engineer',
      'category': 'Data Science & AI',
      'salary_range': '\$115,000 - \$175,000',
      'growth_projection': '+38% Exponential',
      'required_skills': [
        'python',
        'machine learning',
        'deep learning',
        'tensorflow',
        'pytorch',
        'scikit-learn',
        'nlp',
        'pandas',
        'numpy',
        'computer vision',
        'sql',
        'model deployment'
      ],
      'description':
          'Designs, trains, and deploys predictive machine learning models and artificial intelligence systems for real-world enterprise apps.',
      'roadmap': [
        'Solidify linear algebra, probability, and Python data structures',
        'Master Scikit-Learn regression, classification, and clustering pipelines',
        'Build Neural Networks with PyTorch or TensorFlow for Computer Vision & NLP',
        'Learn MLOps: Model monitoring, Docker containerization, and API deployment',
        'Implement Fine-Tuning on Large Language Models (LLMs) and RAG pipelines'
      ]
    },
    {
      'id': 'fullstack_eng',
      'title': 'Full Stack Software Engineer',
      'category': 'Software Engineering',
      'salary_range': '\$100,000 - \$155,000',
      'growth_projection': '+21% Steady Growth',
      'required_skills': [
        'javascript',
        'typescript',
        'react',
        'node.js',
        'express',
        'sql',
        'mongodb',
        'postgresql',
        'rest api',
        'graphql',
        'docker',
        'git'
      ],
      'description':
          'Architects end-to-end web applications combining modern frontend frameworks with scalable backend microservices.',
      'roadmap': [
        'Master TypeScript and modern React concepts (Hooks, Next.js, Server Components)',
        'Build secure Node.js REST and GraphQL APIs with JWT authentication',
        'Design normalized relational databases (PostgreSQL) and NoSQL schemas',
        'Containerize applications with Docker and deploy to AWS / GCP',
        'Implement automated unit and integration test suites (Jest / Playwright)'
      ]
    },
    {
      'id': 'backend_architect',
      'title': 'Backend Microservices Engineer',
      'category': 'Backend Engineering',
      'salary_range': '\$110,000 - \$165,000',
      'growth_projection': '+19% High Demand',
      'required_skills': [
        'python',
        'java',
        'golang',
        'sql',
        'postgresql',
        'redis',
        'docker',
        'kubernetes',
        'kafka',
        'grpc',
        'system design',
        'microservices'
      ],
      'description':
          'Engineers highly available, distributed backend architectures, streaming pipelines, and high-throughput microservices.',
      'roadmap': [
        'Master distributed systems theory, CAP theorem, and concurrency models',
        'Build high-throughput microservices using Go, Java Spring, or Python FastAPI',
        'Implement caching strategies with Redis and message queuing with Apache Kafka',
        'Orchestrate service deployments using Kubernetes and Terraform',
        'Practice low-level and high-level System Design interview patterns'
      ]
    },
    {
      'id': 'ui_ux_designer',
      'title': 'UI/UX Product Designer',
      'category': 'Design & Product',
      'salary_range': '\$85,000 - \$130,000',
      'growth_projection': '+16% Steady Growth',
      'required_skills': [
        'figma',
        'ui design',
        'ux research',
        'wireframing',
        'prototyping',
        'design systems',
        'user testing',
        'information architecture',
        'css',
        'interaction design'
      ],
      'description':
          'Crafts user-centric interfaces, conducts qualitative research, and maintains comprehensive design systems.',
      'roadmap': [
        'Master Figma component libraries, auto-layout, and interactive prototyping',
        'Conduct qualitative user interviews and usability testing sessions',
        'Create accessible WCAG-compliant design systems and UI component specs',
        'Learn front-end basics (HTML/CSS/Flutter) for seamless developer handoff',
        'Build an interactive UX case study portfolio demonstrating problem-solving'
      ]
    },
    {
      'id': 'cloud_devops_eng',
      'title': 'Cloud & DevOps Infrastructure Engineer',
      'category': 'Cloud & Infrastructure',
      'salary_range': '\$105,000 - \$160,000',
      'growth_projection': '+27% Very High',
      'required_skills': [
        'aws',
        'azure',
        'gcp',
        'docker',
        'kubernetes',
        'terraform',
        'ansible',
        'ci/cd',
        'linux',
        'bash',
        'python',
        'networking',
        'security'
      ],
      'description':
          'Automates cloud infrastructure provisioning, CI/CD deployment pipelines, and site reliability engineering.',
      'roadmap': [
        'Earn AWS Certified Solutions Architect or GCP Cloud Engineer credential',
        'Write Infrastructure as Code (IaC) templates using HashiCorp Terraform',
        'Manage containerized microservices clusters using Kubernetes (EKS/GKE)',
        'Build zero-downtime CI/CD deployment pipelines using GitHub Actions',
        'Set up observability, logging, and monitoring (Prometheus & Grafana)'
      ]
    },
    {
      'id': 'data_analyst',
      'title': 'Data Analyst & BI Specialist',
      'category': 'Data Science & AI',
      'salary_range': '\$80,000 - \$120,000',
      'growth_projection': '+23% High Demand',
      'required_skills': [
        'sql',
        'python',
        'excel',
        'power bi',
        'tableau',
        'statistics',
        'data visualization',
        'pandas',
        'a/b testing',
        'business analytics'
      ],
      'description':
          'Transforms raw corporate data into actionable business insights, dashboards, and strategic forecasts.',
      'roadmap': [
        'Master advanced SQL queries (window functions, CTEs, aggregation)',
        'Learn Python data manipulation libraries (Pandas, NumPy, Matplotlib)',
        'Design interactive executive dashboards using Tableau or Power BI',
        'Apply statistical hypothesis testing and A/B test analysis methods',
        'Communicate data-driven recommendations effectively to stakeholders'
      ]
    },
    {
      'id': 'cybersecurity_analyst',
      'title': 'Cybersecurity Analyst',
      'category': 'Security',
      'salary_range': '\$98,000 - \$150,000',
      'growth_projection': '+32% Rapid Growth',
      'required_skills': [
        'network security',
        'ethical hacking',
        'siem',
        'python',
        'linux',
        'penetration testing',
        'cryptography',
        'wireshark',
        'compliance',
        'vulnerability assessment'
      ],
      'description':
          'Protects organizational IT infrastructure against cyber threats, performs security audits, and mitigates risks.',
      'roadmap': [
        'Master TCP/IP networking protocols, Linux administration, and cryptography',
        'Earn CompTIA Security+, CEH, or CISSP security certifications',
        'Perform vulnerability scans and penetration tests using Kali Linux tools',
        'Monitor network traffic and analyze threat logs using SIEM software',
        'Establish incident response protocols and regulatory compliance frameworks'
      ]
    }
  ];
}
