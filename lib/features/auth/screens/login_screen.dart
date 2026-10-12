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
import '../widgets/password_field.dart';

/// Enumeration of supported user login methods.
enum LoginMethod {
  /// Login using registered email address.
  email,

  /// Login using registered phone number + country code.
  phone,
}

/// The one login error the API doc says needs distinct handling — see
/// `docs/FLUTTER_APP_API_GUIDE.md` §5.4's table of three 422 causes, only
/// distinguishable by exact message text.
const _unverifiedPhoneMessage =
    'Verify your phone number with the OTP sent at signup before logging in.';

/// Login screen supporting Email or Phone login modes.
///
/// Calls `POST /login` (`docs/FLUTTER_APP_API_GUIDE.md` §5.4) and navigates to
/// `/home` on success — the router's `redirect` (see `app_router.dart`)
/// also enforces this once [authProvider]'s status flips.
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

  /// Navigates to the Contact Support form — reachable before login per
  /// REQUIREMENTS.md §1/§10, e.g. "can't receive the signup OTP."
  void _onContactSupportPressed() {
    context.push('/support/new');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Log In'),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Welcome Back',
                style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              Text(
                'Log in to access your Trade for Nation account',
                style: TextStyle(
                  color: Theme.of(context)
                      .textTheme
                      .bodyMedium
                      ?.color
                      ?.withValues(alpha: 0.7),
                ),
              ),
              const SizedBox(height: 24),

              // Login Method Toggle (Email vs Phone)
              SegmentedButton<LoginMethod>(
                segments: const [
                  ButtonSegment<LoginMethod>(
                    value: LoginMethod.email,
                    label: Text('Email'),
                    icon: Icon(Icons.email_outlined),
                  ),
                  ButtonSegment<LoginMethod>(
                    value: LoginMethod.phone,
                    label: Text('Phone'),
                    icon: Icon(Icons.phone_android_outlined),
                  ),
                ],
                selected: {_selectedMethod},
                onSelectionChanged: (Set<LoginMethod> newSelection) {
                  setState(() {
                    _selectedMethod = newSelection.first;
                    _identifierController.clear();
                  });
                },
              ),
              const SizedBox(height: 20),

              // Email or Phone Input Field
              if (_selectedMethod == LoginMethod.email)
                TextField(
                  controller: _identifierController,
                  keyboardType: TextInputType.emailAddress,
                  decoration: const InputDecoration(
                    labelText: 'Email Address',
                    hintText: 'name@example.com',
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
                          hintText: 'Enter 10-digit number',
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ),
                  ],
                ),
              const SizedBox(height: 16),

              // Password Field
              PasswordField(
                controller: _passwordController,
                labelText: 'Password',
                hintText: 'Enter password',
              ),
              const SizedBox(height: 8),

              // Remember Me & Forgot Password Row
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Checkbox(
                        value: _rememberMe,
                        onChanged: (value) {
                          setState(() {
                            _rememberMe = value ?? false;
                          });
                        },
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
              Row(
                children: [
                  Checkbox(
                    value: _termsAccepted,
                    onChanged: (value) =>
                        setState(() => _termsAccepted = value ?? false),
                  ),
                  const Expanded(
                      child: Text('I agree to the Terms & Conditions')),
                ],
              ),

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
              const SizedBox(height: 12),

              // Login Button
              ElevatedButton(
                onPressed: _isSubmitting ? null : _onLoginPressed,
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
                        'Log In',
                        style: TextStyle(
                            fontSize: 16, fontWeight: FontWeight.bold),
                      ),
              ),
              const SizedBox(height: 24),

              // Link to Sign Up
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Text("Don't have an account? "),
                  GestureDetector(
                    onTap: _onSignUpPressed,
                    child: Text(
                      'Sign up',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: Theme.of(context).colorScheme.primary,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),

              // "Contact support" — reachable before login (REQUIREMENTS.md
              // §1/§10), e.g. for someone stuck on the signup OTP screen.
              Center(
                child: TextButton.icon(
                  onPressed: _onContactSupportPressed,
                  icon: const Icon(Icons.support_agent_outlined, size: 18),
                  label: const Text('Need help? Contact support'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
