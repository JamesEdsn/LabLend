import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/services/app_logger.dart';
import '../repositories/auth_repository.dart';
import 'auth_state.dart';

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  final repository = AuthRepository();

  ref.onDispose(repository.dispose);

  return repository;
});

final authProvider = NotifierProvider<AuthNotifier, AuthState>(
  AuthNotifier.new,
);

class AuthNotifier extends Notifier<AuthState> {
  late AuthRepository _repository;

  @override
  AuthState build() {
    _repository = ref.watch(authRepositoryProvider);

    return const AuthState(status: AuthStatus.loading);
  }

  // Restore session saat aplikasi dibuka kembali.
  Future<void> restoreSession() async {
    AppLogger.info('Session restoration started');

    try {
      final user = await _repository.restoreUser();

      if (user != null) {
        AppLogger.info('Session restored successfully');

        state = AuthState(status: AuthStatus.authenticated, user: user);
      } else {
        AppLogger.warning('No valid saved session found');

        state = const AuthState(status: AuthStatus.unauthenticated);
      }
    } catch (error, stackTrace) {
      AppLogger.error(
        'Session restoration failed',
        error: error,
        stackTrace: stackTrace,
      );

      state = AuthState(
        status: AuthStatus.error,
        errorMessage: _getErrorMessage(error),
      );
    }
  }

  // Login.
  Future<bool> login({required String email, required String password}) async {
    AppLogger.info('Login process started');

    state = const AuthState(status: AuthStatus.loading);

    try {
      final user = await _repository.login(email: email, password: password);

      AppLogger.info('Login successful');

      state = AuthState(status: AuthStatus.authenticated, user: user);

      return true;
    } catch (error, stackTrace) {
      AppLogger.error('Login failed', error: error, stackTrace: stackTrace);

      state = AuthState(
        status: AuthStatus.error,
        errorMessage: _getErrorMessage(error),
      );

      return false;
    }
  }

  // Register.
  Future<bool> register({
    required String nama,
    required String email,
    required String password,
  }) async {
    AppLogger.info('Registration process started');

    state = const AuthState(status: AuthStatus.loading);

    try {
      await _repository.register(nama: nama, email: email, password: password);

      AppLogger.info('Registration successful');

      state = const AuthState(status: AuthStatus.unauthenticated);

      return true;
    } catch (error, stackTrace) {
      AppLogger.error(
        'Registration failed',
        error: error,
        stackTrace: stackTrace,
      );

      state = AuthState(
        status: AuthStatus.error,
        errorMessage: _getErrorMessage(error),
      );

      return false;
    }
  }

  // Logout.
  Future<void> logout() async {
    AppLogger.info('Logout process started');

    try {
      await _repository.logout();

      AppLogger.info('Logout successful');

      state = const AuthState(status: AuthStatus.unauthenticated);
    } catch (error, stackTrace) {
      AppLogger.error('Logout failed', error: error, stackTrace: stackTrace);

      rethrow;
    }
  }

  String _getErrorMessage(Object error) {
    return error.toString().replaceFirst('Exception: ', '');
  }
}
