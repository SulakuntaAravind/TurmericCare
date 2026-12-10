import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../services/auth.dart';
import 'shell.dart';
import 'login_screen.dart';

/// Shows the login screen when nobody is signed in, otherwise the home screen. Reacts to sign-in / sign-out.
class AuthGate extends StatelessWidget {
  const AuthGate({super.key});
  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: AuthService.changes,
      initialData: AuthService.user,
      builder: (_, snap) => AnimatedSwitcher(
        duration: const Duration(milliseconds: 350),
        child: snap.data == null ? const LoginScreen(key: ValueKey('login')) : const AppShell(key: ValueKey('home')),
      ),
    );
  }
}
