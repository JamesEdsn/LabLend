import 'dart:convert';

import '../models/auth_user.dart';
import '../services/auth_api_service.dart';
import '../../../core/services/secure_storage_service.dart';

class AuthRepository {
  final AuthApiService _apiService;
  final SecureStorageService _secureStorage;

  AuthRepository({
    AuthApiService? apiService,
    SecureStorageService? secureStorage,
  }) : _apiService = apiService ?? AuthApiService(),
       _secureStorage = secureStorage ?? SecureStorageService();

  Future<AuthUser> register({
    required String nama,
    required String email,
    required String password,
  }) async {
    final data = await _apiService.register(
      nama: nama,
      email: email,
      password: password,
    );

    return AuthUser.fromJson(data);
  }

  Future<AuthUser> login({
    required String email,
    required String password,
  }) async {
    final data = await _apiService.login(email: email, password: password);

    final token = data['token'] as String;
    final userData = data['user'] as Map<String, dynamic>;

    final user = AuthUser.fromJson(userData);

    await _secureStorage.saveToken(token);
    await _secureStorage.saveUserData(jsonEncode(user.toJson()));

    return user;
  }

  Future<AuthUser?> restoreUser() async {
    final token = await _secureStorage.getToken();

    if (token == null || token.isEmpty) {
      return null;
    }

    final savedUser = await _secureStorage.getUserData();

    if (savedUser == null || savedUser.isEmpty) {
      await _secureStorage.clearAuthData();
      return null;
    }

    try {
      final decoded = jsonDecode(savedUser);

      if (decoded is! Map<String, dynamic>) {
        await _secureStorage.clearAuthData();
        return null;
      }

      return AuthUser.fromJson(decoded);
    } catch (_) {
      await _secureStorage.clearAuthData();
      return null;
    }
  }

  Future<void> logout() async {
    await _secureStorage.clearAuthData();
  }

  Future<String?> getToken() async {
    return _secureStorage.getToken();
  }

  void dispose() {
    _apiService.dispose();
  }
}
