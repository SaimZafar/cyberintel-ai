import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:local_auth/local_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// ok = the phone confirmed it is you.
/// message = something worth showing the user (null when ok, or when they simply cancelled).
class BiometricResult {
  const BiometricResult(this.ok, [this.message]);
  final bool ok;
  final String? message;
}

class BiometricService {
  final LocalAuthentication _auth = LocalAuthentication();
  static const _kEnabled = 'biometric_enabled';

  /// True when the phone has a fingerprint / face sensor or at least a screen lock.
  Future<bool> isAvailable() async {
    try {
      return await _auth.isDeviceSupported();
    } catch (_) {
      return false;
    }
  }

  Future<bool> isEnabled() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_kEnabled) ?? true;
  }

  Future<void> setEnabled(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_kEnabled, value);
  }

  /// Opens the phone's real fingerprint / face / PIN prompt.
  Future<BiometricResult> authenticate({String reason = 'Unlock CyberIntel AI'}) async {
    try {
      final ok = await _auth.authenticate(
        localizedReason: reason,
        persistAcrossBackgrounding: true,
      );
      return BiometricResult(ok);
    } on LocalAuthException catch (e) {
      switch (e.code.name) {
        case 'userCanceled':
        case 'systemCanceled':
          return const BiometricResult(false); // they backed out: say nothing
        case 'noBiometricHardware':
          return const BiometricResult(false, 'This phone has no fingerprint sensor.');
        case 'noBiometricsEnrolled':
        case 'noCredentialsSet':
          return const BiometricResult(
              false, 'Set up a fingerprint or screen lock in your phone settings first.');
        case 'temporaryLockout':
        case 'biometricLockout':
          return const BiometricResult(
              false, 'Too many attempts. Try again later or use your password.');
        default:
          return BiometricResult(false, 'Authentication failed (${e.code.name}).');
      }
    } catch (_) {
      return const BiometricResult(false, 'Could not use the phone sensor.');
    }
  }
}

final biometricServiceProvider = Provider<BiometricService>((ref) => BiometricService());

/// The Settings switch. Saved on the phone.
class BiometricEnabledNotifier extends Notifier<bool> {
  @override
  bool build() {
    _load();
    return true;
  }

  Future<void> _load() async {
    final v = await ref.read(biometricServiceProvider).isEnabled();
    if (!ref.mounted) return;
    state = v;
  }

  Future<void> set(bool value) async {
    state = value;
    await ref.read(biometricServiceProvider).setEnabled(value);
  }
}

final biometricEnabledProvider =
    NotifierProvider<BiometricEnabledNotifier, bool>(BiometricEnabledNotifier.new);