import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../../models/user.dart';
import '../repositories/auth_repository.dart';
import 'api_client.dart';

/// Real login against the backend. Same interface as the mock, so no screen changes.
class ApiAuthRepository implements AuthRepository {
  ApiAuthRepository(this._api);
  final ApiClient _api;

  static const _kToken = 'auth_token';
  static const _kUser = 'auth_user';

  @override
  Future<User?> login(String email, String password) async {
    try {
      final res = await _api.dio.post('/auth/login',
          data: {'email': email.trim(), 'password': password});
      final data = res.data as Map<String, dynamic>;
      final user = User.fromJson(data['user'] as Map<String, dynamic>);
      _api.token = data['token'] as String;
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_kToken, _api.token!);
      await prefs.setString(_kUser, json.encode(user.toJson()));
      return user;
    } catch (e) {
      throw Exception(ApiClient.messageFor(e));
    }
  }

  /// Restores the saved session. The fingerprint prompt itself is still a UI simulation;
  /// what this checks for real is that the saved token is still valid on the server.
  @override
  Future<User?> authenticateBiometric() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString(_kToken);
    if (token == null) return null;
    _api.token = token;
    try {
      final res = await _api.dio.get('/auth/me');
      return User.fromJson(res.data as Map<String, dynamic>);
    } catch (_) {
      await clearSavedLogin();     // expired or server says no: sign in again
      return null;
    }
  }

  @override
  Future<bool> hasSavedLogin() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_kToken) != null && prefs.getString(_kUser) != null;
  }

  @override
  Future<void> saveLogin(User user) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kUser, json.encode(user.toJson()));
  }

  @override
  Future<void> clearSavedLogin() async {
    _api.token = null;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_kToken);
    await prefs.remove(_kUser);
  }
}