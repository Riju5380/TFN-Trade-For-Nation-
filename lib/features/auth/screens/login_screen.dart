import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/otp/otp_provider_exception.dart';
import '../../../core/otp/otp_provider_service.dart';
import '../../../core/widgets/tfn_segmented_toggle.dart';
import '../models/otp_purpose_model.dart';
import '../models/otp_screen_args_model.dart';
import '../providers/auth_provider.dart';
import '../widgets/auth_field.dart';
import '../widgets/auth_parts.dart';
import '../widgets/auth_phone_field.dart';
import '../widgets/country_code_picker.dart';
import '../widgets/password_field.dart';

/// Enumeration of supported user login methods.
enum LoginMethod {
  /// Login using registered email address.
  email,

  /// Login using registered phone number + country code.
  phone,
}

/// The one login error the API doc says needs distinct handling — see
/// `FLUTTER_APP_API_GUIDE.md` §5.4's table of three 422 causes, only
/// distinguishable by exact message text.
const _unverifiedPhoneMessage =
    'Verify your phone number with the OTP sent at signup before logging in.';

/// Login screen supporting Email or Phone login modes.
///
/// Calls `POST /login` (`FLUTTER_APP_API_GUIDE.md` §5.4) and navigates to
/// `/home` on success — the router's `redirect` (see `app_router.dart`)
/// also enforces this once [authProvider]'s status flips.
///
/// Layout follows the redesign: centered logo, "Welcome Back" heading, an
/// Email | Phone toggle, labelled fields, Remember me / Forgot password, the
/// Terms checkbox, then the green Log In button and the Sign up / Contact
/// support links. Only the look changed — the login logic is untouched.
class LoginScreen extends ConsumerStatefulWidget {
  /// Constructs a [LoginScreen] widget.
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final TextEditingController _identifierController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();

  LoginMethod _selectedMethod = LoginMethod.email;
  bool _rememberMe = false;
  bool _termsAccepted = false;
  bool _isSubmitting = false;
  String? _errorMessage;
  CountryCode _selectedCountry = const CountryCode(
    flag: '🇮🇳',
    name: 'India',
    dialCode: '+91',
  );

  @override
  void dispose() {
    _identifierController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  /// The email or phone number to submit as `login`, combining the country
  /// code when logging in by phone.
  String get _identifier {
    return _selectedMethod == LoginMethod.email
        ? _identifierController.text.trim()
        : '${_selectedCountry.dialCode}${_identifierController.text.trim()}';
  }

  /// Handles Login button press.
  ///
  /// Calls `POST /login`. On the one 422 case that means "signup was never
  /// finished" (see [_unverifiedPhoneMessage]), routes to the OTP screen
  /// instead of showing a generic error.
  Future<void> _onLoginPressed() async {
    if (_isSubmitting) return;

    if (!_termsAccepted) {
      setState(() =>
          _errorMessage = 'You must accept the Terms & Conditions to continue');
      return;
    }

    setState(() {
      _isSubmitting = true;
      _errorMessage = null;
    });

    try {
      await ref.read(authProvider.notifier).login(
            identifier: _identifier,
            password: _passwordController.text,
            remember: _rememberMe,
          );
      if (!mounted) return;
      context.go('/home');
    } on ApiException catch (e) {
      final loginError = e.firstErrorFor('login');
      if (loginError == _unverifiedPhoneMessage &&
          _selectedMethod == LoginMethod.phone) {
        try {
          // No OTP has been sent yet for this attempt — trigger one before
          // handing off to the OTP screen.
          final reqId =
              await ref.read(otpProviderServiceProvider).sendOtp(_identifier);
          if (!mounted) return;
          context.push(
            '/otp',
            extra: OtpScreenArgs(
              purpose: OtpPurpose.signup,
              identifier: _identifier,
              reqId: reqId,
            ),
          );
        } on OtpProviderException catch (otpError) {
          setState(() => _errorMessage = otpError.message);
        }
        return;
      }
      setState(() => _errorMessage = loginError ?? e.message);
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  /// Navigates to Forgot Password screen using [context.push].
  void _onForgotPasswordPressed() {
    context.push('/forgot-password');
  }

  /// Navigates to Signup screen using [context.push].
  void _onSignUpPressed() {
    context.push('/signup');
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(28, 24, 28, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Logo + heading.
              Center(
                child: Image.asset(
                  'assets/icon/icon.png',
                  height: 112,
                  width: 112,
                  fit: BoxFit.contain,
                ),
              ),
              const SizedBox(height: 24),
              Text(
                'Welcome Back',
                textAlign: TextAlign.center,
                style: theme.textTheme.headlineLarge,
              ),
              const SizedBox(height: 8),
              Text(
                'Log in to continue learning',
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyLarge?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 28),

              // Login method toggle (Email vs Phone).
              TfnSegmentedToggle(
                labels: const ['Email', 'Phone'],
                selectedIndex: _selectedMethod.index,
                onChanged: (index) => setState(() {
                  _selectedMethod = LoginMethod.values[index];
                  _identifierController.clear();
                }),
              ),
              const SizedBox(height: 24),

              // Email or phone input.
              if (_selectedMethod == LoginMethod.email)
                AuthField(
                  label: 'Email address',
                  controller: _identifierController,
                  hint: 'name@example.com',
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
              const SizedBox(height: 20),

              PasswordField(
                controller: _passwordController,
                labelText: 'Password',
                hintText: 'Enter password',
              ),
              const SizedBox(height: 8),

              // Remember me & Forgot password.
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Checkbox(
                        value: _rememberMe,
                        onChanged: (value) =>
                            setState(() => _rememberMe = value ?? false),
                      ),
                      const Text('Remember me'),
                    ],
                  ),
                  TextButton(
                    onPressed: _onForgotPasswordPressed,
                    child: const Text('Forgot password?'),
                  ),
                ],
              ),

              // Terms & Conditions checkbox — required on both Login and
              // Signup per REQUIREMENTS.md §1. `/login` itself has no such
              // field; this is a client-side gate only.
              AuthTermsRow(
                value: _termsAccepted,
                onChanged: (value) => setState(() => _termsAccepted = value),
              ),

              if (_errorMessage != null) ...[
                const SizedBox(height: 12),
                AuthErrorBanner(_errorMessage!),
              ],
              const SizedBox(height: 20),

              AuthSubmitButton(
                label: 'Log In',
                isBusy: _isSubmitting,
                onPressed: _onLoginPressed,
              ),
              const SizedBox(height: 28),

              AuthSwitchRow(
                prompt: "Don't have an account? ",
                action: 'Sign up',
                onTap: _onSignUpPressed,
              ),
              const SizedBox(height: 8),

              // "Contact support" — reachable before login (REQUIREMENTS.md
              // §1/§10), e.g. for someone stuck on the signup OTP screen.
              const AuthSupportLink(),
            ],
          ),
        ),
      ),
    );
  }
}
