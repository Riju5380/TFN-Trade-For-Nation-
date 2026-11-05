import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/widgets/app_icon_badge.dart';
import '../models/reset_password_args_model.dart';
import '../providers/auth_provider.dart';
import '../widgets/password_field.dart';
import '../widgets/password_strength_meter.dart';

/// Screen allowing users to define a new password following OTP entry.
///
/// Calls `POST /forgot-password/reset` (`docs/FLUTTER_APP_API_GUIDE.md` §5.8)
/// with the new password, plus whichever of [ResetPasswordArgs.code]
/// (email — checked by the backend itself) or
/// [ResetPasswordArgs.accessToken] (phone — already verified by MSG91 on
/// the previous screen, independently re-checked by the backend) is set.
/// On success, returns the user to [LoginScreen] via `context.go('/login')`
/// (the doc confirms the user is not automatically logged in after a reset).
class ResetPasswordScreen extends ConsumerStatefulWidget {
  /// The identifier (email/phone) and confirmed code/access-token carried
  /// from the OTP screen.
  final ResetPasswordArgs args;

  /// Constructs a [ResetPasswordScreen] widget.
  const ResetPasswordScreen({super.key, required this.args});

  @override
  ConsumerState<ResetPasswordScreen> createState() =>
      _ResetPasswordScreenState();
}

class _ResetPasswordScreenState extends ConsumerState<ResetPasswordScreen> {
  final TextEditingController _newPasswordController = TextEditingController();
  final TextEditingController _confirmPasswordController =
      TextEditingController();

  String? _errorMessage;
  bool _isSubmitting = false;

  @override
  void dispose() {
    _newPasswordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  /// Validates password inputs, then calls `POST /forgot-password/reset`.
  ///
  /// The code was already verified on the OTP screen, so a 422 here is
  /// almost always a password-rule failure, not a bad code.
  Future<void> _onResetPasswordPressed() async {
    if (_isSubmitting) return;

    final newPassword = _newPasswordController.text;
    final confirmPassword = _confirmPasswordController.text;

    if (newPassword.isEmpty || confirmPassword.isEmpty) {
      setState(() => _errorMessage = 'Password cannot be empty');
      return;
    }
    if (newPassword != confirmPassword) {
      setState(() => _errorMessage = 'Passwords do not match');
      return;
    }

    setState(() {
      _isSubmitting = true;
      _errorMessage = null;
    });

    try {
      await ref.read(authProvider.notifier).resetPassword(
            identifier: widget.args.identifier,
            code: widget.args.code,
            accessToken: widget.args.accessToken,
            password: newPassword,
            passwordConfirmation: confirmPassword,
          );
      if (!mounted) return;
      // Finish on the confirmation screen (it links back to Log In).
      context.go('/password-updated');
    } on ApiException catch (e) {
      setState(() {
        _errorMessage = e.message;
      });
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Scaffold(
      // Back arrow only; the headline below is the page title.
      appBar: AppBar(),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Align(
                alignment: Alignment.centerLeft,
                child: AppIconBadge(icon: Icons.key_outlined),
              ),
              const SizedBox(height: 20),
              Text(
                'Create New Password',
                style: theme.textTheme.headlineLarge?.copyWith(fontSize: 28),
              ),
              const SizedBox(height: 8),
              Text(
                'Your new password must be different from previously used passwords.',
                style: theme.textTheme.bodySmall,
              ),
              const SizedBox(height: 24),

              // New Password Field
              PasswordField(
                controller: _newPasswordController,
                labelText: 'New Password',
                hintText: 'Enter new password',
                onChanged: (_) {
                  if (_errorMessage != null) {
                    setState(() => _errorMessage = null);
                  }
                },
              ),
              const SizedBox(height: 12),

              // Live strength feedback; rebuilds as the user types.
              ListenableBuilder(
                listenable: _newPasswordController,
                builder: (context, _) => PasswordStrengthMeter(
                  password: _newPasswordController.text,
                ),
              ),
              const SizedBox(height: 16),

              // Confirm Password Field
              PasswordField(
                controller: _confirmPasswordController,
                labelText: 'Confirm Password',
                hintText: 'Re-enter new password',
                onChanged: (_) {
                  if (_errorMessage != null) {
                    setState(() => _errorMessage = null);
                  }
                },
              ),
              const SizedBox(height: 12),

              // Inline Error Message Banner
              if (_errorMessage != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12.0),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(Icons.error_outline, color: colors.error, size: 18),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          _errorMessage!,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: colors.error,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

              const SizedBox(height: 16),

              // Reset Password Submit Button
              ElevatedButton(
                onPressed: _isSubmitting ? null : _onResetPasswordPressed,
                style: ElevatedButton.styleFrom(
                  minimumSize: const Size.fromHeight(52),
                ),
                child: _isSubmitting
                    ? SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: colors.onPrimary,
                        ),
                      )
                    : const Text('Reset Password'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
