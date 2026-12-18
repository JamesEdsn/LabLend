import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/auth_notifier.dart';
import '../providers/auth_state.dart';
import 'login_screen.dart';

import '../../peminjaman/screens/lab_lend_home.dart';
import '../../peminjaman/screens/aslab_home.dart';

class AuthGate extends ConsumerStatefulWidget {
  const AuthGate({super.key});

  @override
  ConsumerState<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends ConsumerState<AuthGate> {
  @override
  void initState() {
    super.initState();

    Future.microtask(() {
      ref.read(authProvider.notifier).restoreSession();
    });
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authProvider);

    switch (authState.status) {
      case AuthStatus.loading:
        return const Scaffold(body: Center(child: CircularProgressIndicator()));

      case AuthStatus.authenticated:
        final user = authState.user;

        debugPrint('========== AUTH DEBUG ==========');
        debugPrint('Email: ${user?.email}');
        debugPrint('Nama: ${user?.nama}');
        debugPrint('Role: ${user?.role}');
        debugPrint('================================');
        if (user == null) {
          return const LoginScreen();
        }

        switch (user.role.toUpperCase()) {
          case 'STUDENT':
            return const LabLendHome();

          case 'ASLAB':
            return const AslabHome();

          default:
            return const LoginScreen();
        }

      case AuthStatus.unauthenticated:
      case AuthStatus.error:
        return const LoginScreen();
    }
  }
}
