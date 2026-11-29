import '../../models/user.dart';
import '../repositories/auth_repository.dart';
import 'mock_config.dart';

class MockAuthRepository implements AuthRepository {
  User? _savedUser;
  bool _hasSaved = false;

  @override
  Future<User?> login(String email, String password) async {
    await Future.delayed(Duration(milliseconds: MockConfig.simulatedDelayMs));

    if (MockConfig.forceError) {
      throw Exception('Server unreachable. Please check your network connection.');
    }

    final trimmedEmail = email.trim().toLowerCase();
    final trimmedPass = password.trim();

    if (trimmedEmail == 'admin@cyberintel.test' && trimmedPass.length >= 6) {
      final user = const User(
        id: 2,
        name: 'Sarah Connor (Lead Admin)',
        email: 'admin@cyberintel.test',
        role: UserRole.admin,
      );
      await saveLogin(user);
      return user;
    } else if (trimmedEmail == 'analyst@cyberintel.test' && trimmedPass.length >= 6) {
      final user = const User(
        id: 1,
        name: 'Alex Mercer',
        email: 'analyst@cyberintel.test',
        role: UserRole.analyst,
      );
      await saveLogin(user);
      return user;
    }

    throw Exception('Incorrect email or password');
  }

  @override
  Future<User?> authenticateBiometric() async {
    await Future.delayed(const Duration(milliseconds: 700));
    // Default to the saved user or analyst
    return _savedUser ??
        const User(
          id: 1,
          name: 'Alex Mercer',
          email: 'analyst@cyberintel.test',
          role: UserRole.analyst,
        );
  }

  @override
  Future<bool> hasSavedLogin() async {
    await Future.delayed(const Duration(milliseconds: 300));
    return _hasSaved && _savedUser != null;
  }

  @override
  Future<void> saveLogin(User user) async {
    _savedUser = user;
    _hasSaved = true;
  }

  @override
  Future<void> clearSavedLogin() async {
    _savedUser = null;
    _hasSaved = false;
  }
}
