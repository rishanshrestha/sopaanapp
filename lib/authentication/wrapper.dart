import 'package:firebase_auth/firebase_auth.dart' show FirebaseAuth, User;
import 'package:flutter/material.dart';
import '../home/homepage.dart';
import '../job/employer_company_profile_screen.dart';
import 'login.dart';
import 'services/firestore_service.dart';
import 'verify_email.dart';

class Wrapper extends StatefulWidget {
  static bool employerMode = false;

  const Wrapper({super.key});

  @override
  State<Wrapper> createState() => _WrapperState();
}

class _WrapperState extends State<Wrapper> {
  String? _syncedUid;

  void _syncIfNeeded(User user) {
    if (_syncedUid != user.uid) {
      _syncedUid = user.uid;
      FirestoreService.syncCurrentUser(isEmployer: Wrapper.employerMode);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: StreamBuilder<User?>(
        stream: FirebaseAuth.instance.authStateChanges(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return const Center(child: Text('Something went wrong!'));
          }

          final user = snapshot.data;

          if (user == null) {
            _syncedUid = null;
            return LoginScreen(isEmployer: Wrapper.employerMode);
          }

          _syncIfNeeded(user);

          if (user.emailVerified) {
            return Wrapper.employerMode
                ? const EmployerCompanyProfileScreen()
                : const HomeScreen();
          } else {
            return const VerifyEmail();
          }
        },
      ),
    );
  }
}