import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/otp/otp_provider_exception.dart';
import '../../../core/otp/otp_provider_service.dart';
import '../models/otp_purpose_model.dart';
import '../models/otp_screen_args_model.dart';
import '../models/signup_payload_model.dart';
import '../providers/auth_provider.dart';
import '../providers/username_availability_provider.dart';
import '../widgets/country_code_picker.dart';
import '../widgets/password_field.dart';

/// Signup screen for new user registration.
///
/// Calls `POST /register` (see `docs/FLUTTER_APP_API_GUIDE.md` §5.2), then
/// triggers a real OTP send via [OtpProviderService] and navigates to
/// [OtpScreen] via `context.push('/otp')` to verify the phone number and
/// complete the signup.
class SignupScreen extends ConsumerStatefulWidget {
  /// Constructs a [SignupScreen] widget.
  const SignupScreen({super.key});

  @override
  ConsumerState<SignupScreen> createState() => _SignupScreenState();
}

class _SignupScreenState extends ConsumerState<SignupScreen> {
  final TextEditingController _fullNameController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _usernameController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _confirmPasswordController =
      TextEditingController();

  CountryCode _selectedCountry = const CountryCode(
    flag: '🇮🇳',
    name: 'India',
    dialCode: '+91',
  );

  bool _termsAccepted = false;
  bool _isSubmitting = false;
  Map<String, String> _fieldErrors = {};
  String? _formError;

  @override
  void dispose() {
    _fullNameController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    _usernameController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  /// Handles sign up button press.
  ///
  /// Calls `POST /register` with the entered fields, then triggers a real
  /// OTP send via [OtpProviderService] and moves to the OTP screen — the
  /// account isn't usable until that succeeds (`docs/FLUTTER_APP_API_GUIDE.md`
  /// §5.2/§5.3).
  Future<void> _onSignUpPressed() async {
    if (_isSubmitting) return;

    if (_passwordController.text != _confirmPasswordController.text) {
      setState(() {
        _formError = 'Passwords do not match';
        _fieldErrors = {};
      });
      return;
    }
    if (!_termsAccepted) {
      setState(() {
        _formError = 'You must accept the Terms & Conditions to continue';
        _fieldErrors = {};
      });
      return;
    }

    final phoneNumber =
        '${_selectedCountry.dialCode}${_phoneController.text.trim()}';
    final payload = SignupPayload(
      name: _fullNameController.text.trim(),
      username: _usernameController.text.trim(),
      email: _emailController.text.trim(),
      phoneNumber: phoneNumber,
      password: _passwordController.text,
      passwordConfirmation: _confirmPasswordController.text,
      termsAccepted: _termsAccepted,
    );

    setState(() {
      _isSubmitting = true;
      _formError = null;
      _fieldErrors = {};
    });

    try {
      await ref.read(authProvider.notifier).signUp(payload);
      final reqId =
          await ref.read(otpProviderServiceProvider).sendOtp(phoneNumber);
      if (!mounted) return;
      context.push(
        '/otp',
        extra: OtpScreenArgs(
          purpose: OtpPurpose.signup,
          identifier: phoneNumber,
          reqId: reqId,
        ),
      );
    } on ApiException catch (e) {
      setState(() {
        _fieldErrors = e.fieldErrors
            .map((field, messages) => MapEntry(field, messages.first));
        _formError = e.fieldErrors.isEmpty ? e.message : null;
      });
    } on OtpProviderException catch (e) {
      setState(() {
        _fieldErrors = {};
        _formError = e.message;
      });
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  /// Navigates to the Login screen.
  void _onLoginPressed() {
    context.push('/login');
  }

  /// Navigates to the Contact Support form — reachable before login per
  /// REQUIREMENTS.md §1/§10, e.g. "can't receive the signup OTP."
  void _onContactSupportPressed() {
    context.push('/support/new');
  }

  @override
  Widget build(BuildContext context) {
    final usernameCheck = ref.watch(usernameAvailabilityProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Sign Up'),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Create your TFN Account',
                style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              Text(
                'Start paper trading risk-free with virtual money',
                style: TextStyle(
                  color: Theme.of(context)
                      .textTheme
                      .bodyMedium
                      ?.color
                      ?.withValues(alpha: 0.7),
                ),
              ),
              const SizedBox(height: 28),

              // Phone Number with Country Code Picker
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
                      controller: _phoneController,
                      keyboardType: TextInputType.phone,
                      decoration: InputDecoration(
                        labelText: 'Phone Number',
                        hintText: 'Enter 10-digit number',
                        border: const OutlineInputBorder(),
                        errorText: _fieldErrors['phone_number'],
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Email Field
              TextField(
                controller: _emailController,
                keyboardType: TextInputType.emailAddress,
                decoration: InputDecoration(
                  labelText: 'Email Address',
                  hintText: 'name@example.com',
                  prefixIcon: const Icon(Icons.email_outlined),
                  border: const OutlineInputBorder(),
                  errorText: _fieldErrors['email'],
                ),
              ),
              const SizedBox(height: 16),

              // Full Name Field
              TextField(
                controller: _fullNameController,
                keyboardType: TextInputType.name,
                decoration: InputDecoration(
                  labelText: 'Full Name',
                  hintText: 'Enter your full name',
                  prefixIcon: const Icon(Icons.badge_outlined),
                  border: const OutlineInputBorder(),
                  errorText: _fieldErrors['name'],
                ),
              ),
              const SizedBox(height: 16),

              // Username Field — checked live against GET /check-username.
              TextField(
                controller: _usernameController,
                decoration: InputDecoration(
                  labelText: 'Username',
                  hintText: 'Choose unique username',
                  prefixIcon: const Icon(Icons.person_outline),
                  border: const OutlineInputBorder(),
                  errorText: _fieldErrors['username'],
                ),
                onChanged: (value) => ref
                    .read(usernameAvailabilityProvider.notifier)
                    .onUsernameChanged(value),
              ),
              const SizedBox(height: 4),
              _UsernameAvailabilityHint(
                state: usernameCheck,
                onSuggestionTap: (suggestion) {
                  _usernameController.text = suggestion;
                  ref
                      .read(usernameAvailabilityProvider.notifier)
                      .onUsernameChanged(suggestion);
                },
              ),
              const SizedBox(height: 12),

              // Password Field
              PasswordField(
                controller: _passwordController,
                labelText: 'Password',
                hintText: 'Create a password (min 8 characters)',
              ),
              const SizedBox(height: 4),
              if (_fieldErrors['password'] != null)
                Text(
                  _fieldErrors['password']!,
                  style: const TextStyle(color: Colors.red, fontSize: 12),
                ),
              const SizedBox(height: 12),

              // Confirm Password Field
              PasswordField(
                controller: _confirmPasswordController,
                labelText: 'Confirm Password',
                hintText: 'Re-enter your password',
              ),
              const SizedBox(height: 16),

              // Terms & Conditions checkbox — required by POST /register.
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

              if (_formError != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12.0),
                  child: Text(
                    _formError!,
                    style: const TextStyle(
                        color: Colors.red,
                        fontSize: 13,
                        fontWeight: FontWeight.w600),
                  ),
                ),
              const SizedBox(height: 8),

              // Sign Up Button
              ElevatedButton(
                onPressed: _isSubmitting ? null : _onSignUpPressed,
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
                        'Sign Up',
                        style: TextStyle(
                            fontSize: 16, fontWeight: FontWeight.bold),
                      ),
              ),
              const SizedBox(height: 20),

              // Link to Login
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Text('Already have an account? '),
                  GestureDetector(
                    onTap: _onLoginPressed,
                    child: Text(
                      'Log in',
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

/// Shows the live username-availability result below the username field,
/// with tappable suggestions when the typed name is taken.
class _UsernameAvailabilityHint extends StatelessWidget {
  final UsernameAvailabilityState state;
  final ValueChanged<String> onSuggestionTap;

  const _UsernameAvailabilityHint(
      {required this.state, required this.onSuggestionTap});

  @override
  Widget build(BuildContext context) {
    switch (state.status) {
      case UsernameAvailability.idle:
        return const SizedBox.shrink();
      case UsernameAvailability.checking:
        return const Text('Checking availability…',
            style: TextStyle(fontSize: 12, color: Colors.grey));
      case UsernameAvailability.available:
        return const Text('✓ Username available',
            style: TextStyle(fontSize: 12, color: Colors.green));
      case UsernameAvailability.error:
        return const Text("Couldn't check availability",
            style: TextStyle(fontSize: 12, color: Colors.grey));
      case UsernameAvailability.taken:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('✗ Username taken',
                style: TextStyle(fontSize: 12, color: Colors.red)),
            if (state.suggestions.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 6.0),
                child: Wrap(
                  spacing: 8,
                  children: state.suggestions
                      .map((suggestion) => ActionChip(
                            label: Text(suggestion),
                            onPressed: () => onSuggestionTap(suggestion),
                          ))
                      .toList(),
                ),
              ),
          ],
        );
    }
  }
}
