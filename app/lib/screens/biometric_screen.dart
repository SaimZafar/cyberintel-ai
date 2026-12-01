import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../app/theme.dart';
import '../services/biometric_service.dart';

class BiometricScreen extends ConsumerStatefulWidget {
  const BiometricScreen({super.key, this.returnTo});

  /// Set when the app locked itself after being away: where to go back to once unlocked.
  /// Null on a fresh launch, where the password screen comes next.
  final String? returnTo;

  @override
  ConsumerState<BiometricScreen> createState() => _BiometricScreenState();
}

class _BiometricScreenState extends ConsumerState<BiometricScreen> {
  bool _isAuthenticating = false;

  @override
  void initState() {
    super.initState();
    // Ask for the fingerprint as soon as the screen opens.
    WidgetsBinding.instance.addPostFrameCallback((_) => _handleUnlock());
  }

  void _snack(String text) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  /// Fresh launch: fingerprint, then the password screen.
  /// Coming back after being away: fingerprint, then straight back to where you were.
  Future<void> _handleUnlock() async {
    if (_isAuthenticating) return;
    setState(() => _isAuthenticating = true);

    try {
      final result = await ref.read(biometricServiceProvider).authenticate();
      if (!mounted) return;
      if (!result.ok) {
        if (result.message != null) _snack(result.message!);
        return;
      }
      final back = widget.returnTo;
      context.go(back != null && back.startsWith('/') ? back : '/login');
    } finally {
      if (mounted) setState(() => _isAuthenticating = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return PopScope(
      canPop: false,
      child: Scaffold(
        backgroundColor: isDark ? AppColors.darkCanvas : AppColors.lightCanvas,
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Spacer(),
                // Fingerprint Icon Container
                Container(
                  width: 120,
                  height: 120,
                  decoration: BoxDecoration(
                    color: (isDark ? AppColors.primaryTealLight : AppColors.primaryTeal)
                        .withValues(alpha: 0.12),
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: (isDark ? AppColors.primaryTealLight : AppColors.primaryTeal)
                          .withValues(alpha: 0.3),
                      width: 2,
                    ),
                  ),
                  child: Icon(
                    Icons.fingerprint_rounded,
                    size: 72,
                    color: isDark ? AppColors.primaryTealLight : AppColors.primaryTeal,
                  ),
                ),
                const SizedBox(height: 32),
                Text(
                  'Unlock CyberIntel AI',
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    letterSpacing: -0.3,
                    color: isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Use your fingerprint or face to continue. You will sign in with your password next.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 14,
                    color: isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary,
                  ),
                ),
                const Spacer(),
                // Unlock Button
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: _isAuthenticating ? null : _handleUnlock,
                    icon: _isAuthenticating
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                            ),
                          )
                        : const Icon(Icons.lock_open_rounded, size: 20),
                    label: Text(_isAuthenticating ? 'Authenticating...' : 'Unlock'),
                  ),
                ),
                const SizedBox(height: 24),
              ],
            ),
          ),
        ),
      ),
    );
  }
}