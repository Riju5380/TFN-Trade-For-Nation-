import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/otp/otp_provider_exception.dart';
import '../../../core/otp/otp_provider_service.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/tfn_segmented_toggle.dart';
import '../models/otp_purpose_model.dart';
import '../models/otp_screen_args_model.dart';
import '../providers/auth_provider.dart';
import '../widgets/auth_field.dart';
import '../widgets/auth_parts.dart';
import '../widgets/auth_phone_field.dart';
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
/// Always calls `POST /forgot-password/otp` (`FLUTTER_APP_API_GUIDE.md`
/// §5.7) first. For a **phone** identifier, also triggers a real OTP send
/// via [OtpProviderService] (MSG91's widget is phone/SMS-only — see §3) and
/// carries the resulting request ID forward. For an **email** identifier,
/// MSG91 is never involved — the backend's own code (from §5.7) is what the
/// user types on the next screen. Either way, navigates to [OtpScreen] via
/// `context.push('/otp')`.
///
/// Redesign: lock icon tile, heading, an Email | Phone toggle (Email is
/// dimmed while email OTP is switched off), an amber notice and the field.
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
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Scaffold(
      // Back arrow only — the heading is in the body.
      appBar: AppBar(),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(28, 8, 28, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Lock icon tile.
              Align(
                alignment: Alignment.centerLeft,
                child: Container(
                  width: 72,
                  height: 72,
                  decoration: BoxDecoration(
                    color: scheme.primaryContainer,
                    borderRadius: BorderRadius.circular(AppTheme.radiusXl),
                  ),
                  child:
                      Icon(Icons.lock_outline, size: 34, color: scheme.primary),
                ),
              ),
              const SizedBox(height: 24),
              Text('Reset your Password', style: theme.textTheme.headlineLarge),
              const SizedBox(height: 8),
              Text(
                'Select how you would like to receive password reset '
                'instructions.',
                style: theme.textTheme.bodyLarge?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 24),

              // Reset method selector — Email is dimmed, see notice below.
              TfnSegmentedToggle(
                labels: const ['Email', 'Phone'],
                selectedIndex: _resetMethod.index,
                disabledIndexes: const {0},
                onChanged: (index) => setState(() {
                  _resetMethod = ResetMethod.values[index];
                  _identifierController.clear();
                }),
              ),
              const SizedBox(height: 16),

              // Amber notice.
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: scheme.secondaryContainer,
                  borderRadius: BorderRadius.circular(AppTheme.radiusLg),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.info_outline,
                        size: 22, color: scheme.onSecondaryContainer),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'Email OTP verification is temporarily disabled. '
                        'Please use your registered mobile number to verify '
                        'and reset your password.',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: scheme.onSecondaryContainer,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),

              // Email or phone input.
              if (_resetMethod == ResetMethod.email)
                AuthField(
                  label: 'Email address',
                  controller: _identifierController,
                  hint: 'Enter your registered email',
                  keyboardType: TextInputType.emailAddress,
                )
              else
                AuthPhoneField(
                  label: 'Phone number',
                  controller: _identifierController,
                  country: _selectedCountry,
                  onCountryChanged: (country) =>
                      setState(() => _selectedCountry = country),
                ),

              if (_errorMessage != null) ...[
                const SizedBox(height: 16),
                AuthErrorBanner(_errorMessage!),
              ],
              const SizedBox(height: 24),

              AuthSubmitButton(
                label: 'Send Reset Request',
                isBusy: _isSubmitting,
                onPressed: _onSubmitPressed,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
