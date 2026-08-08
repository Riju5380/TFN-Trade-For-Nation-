import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/network/api_exception.dart';
import '../models/otp_purpose_model.dart';
import '../models/otp_screen_args_model.dart';
import '../providers/auth_provider.dart';
import '../widgets/country_code_picker.dart';

/// Enumeration of contact options for password reset requests.
enum ResetMethod {
  /// Request password reset link via email.
  email,

  /// Request password reset code via SMS phone OTP.
  phone,
}

/// Forgot Password screen for requesting password reset instructions.
///
/// Calls `POST /forgot-password/otp` (`API_DOC_from_backend.md` §5.7), then
/// navigates to [OtpScreen] via `context.push('/otp')`.
class ForgotPasswordScreen extends ConsumerStatefulWidget {
  /// Constructs a [ForgotPasswordScreen] widget.
  const ForgotPasswordScreen({super.key});

  @override
  ConsumerState<ForgotPasswordScreen> createState() =>
      _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends ConsumerState<ForgotPasswordScreen> {
  final TextEditingController _identifierController = TextEditingController();

  ResetMethod _resetMethod = ResetMethod.email;
  CountryCode _selectedCountry = const CountryCode(
    flag: '🇮🇳',
    name: 'India',
    dialCode: '+91',
  );
  bool _isSubmitting = false;
  String? _errorMessage;

  @override
  void dispose() {
    _identifierController.dispose();
    super.dispose();
  }

  /// The email or phone number to submit as `identifier`, combining the
  /// country code when resetting via phone.
  String get _identifier {
    return _resetMethod == ResetMethod.email
        ? _identifierController.text.trim()
        : '${_selectedCountry.dialCode}${_identifierController.text.trim()}';
  }

  /// Handles submit password reset request.
  ///
  /// Calls `POST /forgot-password/otp`, then navigates to OTP verification
  /// with [OtpPurpose.passwordReset].
  Future<void> _onSubmitPressed() async {
    if (_isSubmitting) return;

    setState(() {
      _isSubmitting = true;
      _errorMessage = null;
    });

    final identifier = _identifier;
    try {
      await ref.read(authProvider.notifier).requestPasswordResetOtp(identifier);
      if (!mounted) return;
      context.push(
        '/otp',
        extra: OtpScreenArgs(
            purpose: OtpPurpose.passwordReset, identifier: identifier),
      );
    } on ApiException catch (e) {
      setState(
          () => _errorMessage = e.firstErrorFor('identifier') ?? e.message);
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Forgot Password'),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Reset your Password',
                style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              Text(
                'Select how you would like to receive password reset instructions.',
                style: TextStyle(
                  color: Theme.of(context)
                      .textTheme
                      .bodyMedium
                      ?.color
                      ?.withValues(alpha: 0.7),
                ),
              ),
              const SizedBox(height: 24),

              // Reset Method Selector (Email vs Phone)
              SegmentedButton<ResetMethod>(
                segments: const [
                  ButtonSegment<ResetMethod>(
                    value: ResetMethod.email,
                    label: Text('Email'),
                    icon: Icon(Icons.email_outlined),
                  ),
                  ButtonSegment<ResetMethod>(
                    value: ResetMethod.phone,
                    label: Text('Phone'),
                    icon: Icon(Icons.phone_android_outlined),
                  ),
                ],
                selected: {_resetMethod},
                onSelectionChanged: (Set<ResetMethod> selection) {
                  setState(() {
                    _resetMethod = selection.first;
                    _identifierController.clear();
                  });
                },
              ),
              const SizedBox(height: 20),

              // Email or Phone input field
              if (_resetMethod == ResetMethod.email)
                TextField(
                  controller: _identifierController,
                  keyboardType: TextInputType.emailAddress,
                  decoration: const InputDecoration(
                    labelText: 'Email Address',
                    hintText: 'Enter your registered email',
                    prefixIcon: Icon(Icons.email_outlined),
                    border: OutlineInputBorder(),
                  ),
                )
              else
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    CountryCodePicker(
                      initialCountry: _selectedCountry,
                      onChanged: (country) {
                        setState(() {
                          _selectedCountry = country;
                        });
                      },
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextField(
                        controller: _identifierController,
                        keyboardType: TextInputType.phone,
                        decoration: const InputDecoration(
                          labelText: 'Phone Number',
                          hintText: 'Enter registered phone',
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ),
                  ],
                ),
              const SizedBox(height: 16),

              if (_errorMessage != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12.0),
                  child: Text(
                    _errorMessage!,
                    style: const TextStyle(
                        color: Colors.red,
                        fontSize: 13,
                        fontWeight: FontWeight.w600),
                  ),
                ),

              // Submit Button
              ElevatedButton(
                onPressed: _isSubmitting ? null : _onSubmitPressed,
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  backgroundColor: Theme.of(context).colorScheme.primary,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                child: _isSubmitting
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(
                            strokeWidth: 2, color: Colors.white),
                      )
                    : const Text(
                        'Send Reset Request',
                        style: TextStyle(
                            fontSize: 16, fontWeight: FontWeight.bold),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
