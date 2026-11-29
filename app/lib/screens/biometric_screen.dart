import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../app/theme.dart';
import '../providers/app_providers.dart';

class BiometricScreen extends ConsumerStatefulWidget {
  const BiometricScreen({super.key});

  @override
  ConsumerState<BiometricScreen> createState() => _BiometricScreenState();
}

class _BiometricScreenState extends ConsumerState<BiometricScreen> {
  bool _isAuthenticating = false;

  Future<void> _handleUnlock() async {
    setState(() {
      _isAuthenticating = true;
    });

    try {
      final authRepo = ref.read(authRepositoryProvider);
      final user = await authRepo.authenticateBiometric();
      if (!mounted) return;

      if (user != null) {
        ref.read(currentUserProvider.notifier).setUser(user);
        context.go('/dashboard');
      }
    } finally {
      if (mounted) {
        setState(() {
          _isAuthenticating = false;
        });
      }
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
                  'Touch the biometric sensor or use Face ID to authenticate session',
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
                    label: Text(_isAuthenticating ? 'Authenticating...' : 'Unlock Console'),
                  ),
                ),
                const SizedBox(height: 12),
                // Password Alternative Button
                TextButton(
                  onPressed: () => context.go('/login'),
                  child: Text(
                    'Use password instead',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: isDark ? AppColors.primaryTealLight : AppColors.primaryTeal,
                    ),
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
