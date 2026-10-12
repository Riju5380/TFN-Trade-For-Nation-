import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/otp/otp_provider_exception.dart';
import '../../../core/otp/otp_provider_service.dart';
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
/// Always calls `POST /forgot-password/otp` (`docs/FLUTTER_APP_API_GUIDE.md`
/// §5.7) first. For a **phone** identifier, also triggers a real OTP send
/// via [OtpProviderService] (MSG91's widget is phone/SMS-only — see §3) and
/// carries the resulting request ID forward. For an **email** identifier,
/// MSG91 is never involved — the backend's own code (from §5.7) is what the
/// user types on the next screen. Either way, navigates to [OtpScreen] via
/// `context.push('/otp')`.
class ForgotPasswordScreen extends ConsumerStatefulWidget {
  /// Constructs a [ForgotPasswordScreen] widget.
  const ForgotPasswordScreen({super.key});

  @override
  ConsumerState<ForgotPasswordScreen> createState() =>
      _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends ConsumerState<ForgotPasswordScreen> {
  final TextEditingController _identifierController = TextEditingController();

  /// Email-based OTP verification is temporarily disabled (see notice in
  /// [build]) — password reset always starts on the phone method now.
  ResetMethod _resetMethod = ResetMethod.phone;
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
  /// Calls `POST /forgot-password/otp` unconditionally, then — only for a
  /// phone identifier — triggers the real OTP send via [OtpProviderService]
  /// before navigating to OTP verification with [OtpPurpose.passwordReset].
  /// An email identifier skips MSG91 entirely.
  Future<void> _onSubmitPressed() async {
    if (_isSubmitting) return;

    setState(() {
      _isSubmitting = true;
      _errorMessage = null;
    });

    final identifier = _identifier;
    try {
      await ref.read(authProvider.notifier).requestPasswordResetOtp(identifier);
      final reqId = _resetMethod == ResetMethod.phone
          ? await ref.read(otpProviderServiceProvider).sendOtp(identifier)
          : null;
      if (!mounted) return;
      context.push(
        '/otp',
        extra: OtpScreenArgs(
          purpose: OtpPurpose.passwordReset,
          identifier: identifier,
          reqId: reqId,
        ),
      );
    } on ApiException catch (e) {
      setState(
          () => _errorMessage = e.firstErrorFor('identifier') ?? e.message);
    } on OtpProviderException catch (e) {
      setState(() => _errorMessage = e.message);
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

              // Reset Method Selector (Email vs Phone) — Email is disabled,
              // see notice below.
              SegmentedButton<ResetMethod>(
                segments: const [
                  ButtonSegment<ResetMethod>(
                    value: ResetMethod.email,
                    label: Text('Email'),
                    icon: Icon(Icons.email_outlined),
                    enabled: false,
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
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.amber.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.amber.withValues(alpha: 0.4)),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(Icons.info_outline, size: 18, color: Colors.amber),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Email OTP verification is temporarily disabled. '
                        'Please use your registered mobile number to verify '
                        'and reset your password.',
                        style: TextStyle(
                          fontSize: 12.5,
                          color: Theme.of(context).textTheme.bodyMedium?.color,
                        ),
                      ),
                    ),
                  ],
                ),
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
