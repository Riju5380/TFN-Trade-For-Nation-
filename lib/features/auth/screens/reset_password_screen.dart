import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../widgets/password_field.dart';

/// Screen allowing users to define a new password following OTP verification (Phase 1 UI).
///
/// Features New Password and Confirm Password fields with inline validation for non-empty
/// and matching passwords. On success, returns the user to [LoginScreen] via `context.go('/login')`.
class ResetPasswordScreen extends StatefulWidget {
  /// Constructs a [ResetPasswordScreen] widget.
  const ResetPasswordScreen({super.key});

  @override
  State<ResetPasswordScreen> createState() => _ResetPasswordScreenState();
}

class _ResetPasswordScreenState extends State<ResetPasswordScreen> {
  final TextEditingController _newPasswordController = TextEditingController();
  final TextEditingController _confirmPasswordController = TextEditingController();

  String? _errorMessage;

  @override
  void dispose() {
    _newPasswordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  /// Validates password inputs and processes password reset.
  ///
  /// Requires both fields to be non-empty and identical. On match success, returns the user
  /// to [LoginScreen] using `context.go('/login')` and displays a SnackBar notification.
  void _onResetPasswordPressed() {
    final newPassword = _newPasswordController.text;
    final confirmPassword = _confirmPasswordController.text;

    setState(() {
      if (newPassword.isEmpty || confirmPassword.isEmpty) {
        _errorMessage = 'Password cannot be empty';
      } else if (newPassword != confirmPassword) {
        _errorMessage = 'Passwords do not match';
      } else {
        _errorMessage = null;
      }
    });

    if (_errorMessage == null) {
      // PHASE 1 NOTE: Navigates back to Login screen using context.go('/login') so user logs in fresh.
      // Phase 2 will execute the real backend password update API call.
      context.go('/login');
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Password reset successful. Please log in.'),
          duration: Duration(seconds: 3),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Set New Password'),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Create New Password',
                style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              Text(
                'Your new password must be different from previously used passwords.',
                style: TextStyle(
                  color: Theme.of(context).textTheme.bodyMedium?.color?.withValues(alpha: 0.7),
                ),
              ),
              const SizedBox(height: 28),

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
                    children: [
                      const Icon(Icons.error_outline, color: Colors.red, size: 18),
                      const SizedBox(width: 6),
                      Text(
                        _errorMessage!,
                        style: const TextStyle(color: Colors.red, fontSize: 13, fontWeight: FontWeight.w600),
                      ),
                    ],
                  ),
                ),

              const SizedBox(height: 16),

              // Reset Password Submit Button
              ElevatedButton(
                onPressed: _onResetPasswordPressed,
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  backgroundColor: Theme.of(context).colorScheme.primary,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                child: const Text(
                  'Reset Password',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
