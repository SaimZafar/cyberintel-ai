import '../../models/user.dart';

abstract class AuthRepository {
  Future<User?> login(String email, String password);
  Future<User?> authenticateBiometric();
  Future<bool> hasSavedLogin();
  Future<void> saveLogin(User user);
  Future<void> clearSavedLogin();
}
