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
import '../widgets/auth_field.dart';
import '../widgets/auth_parts.dart';
import '../widgets/auth_phone_field.dart';
import '../widgets/country_code_picker.dart';
import '../widgets/password_field.dart';

/// Signup screen for new user registration.
///
/// Calls `POST /register` (see `FLUTTER_APP_API_GUIDE.md` §5.2), then
/// triggers a real OTP send via [OtpProviderService] and navigates to
/// [OtpScreen] via `context.push('/otp')` to verify the phone number and
/// complete the signup.
///
/// Only the look changed in the redesign (labels above fields, no field
/// icons, new subtitle); the field order and the signup logic are the same.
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
  /// account isn't usable until that succeeds (`FLUTTER_APP_API_GUIDE.md`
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

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final usernameCheck = ref.watch(usernameAvailabilityProvider);

    return Scaffold(
      // Back arrow only — the screen's own heading is in the body.
      appBar: AppBar(),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(28, 8, 28, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Create your TFN Account',
                style: theme.textTheme.headlineLarge,
              ),
              const SizedBox(height: 8),
              Text(
                'Learn trading and join the community',
                style: theme.textTheme.bodyLarge?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 28),

              // Phone number with country code picker.
              AuthPhoneField(
                label: 'Phone number',
                controller: _phoneController,
                country: _selectedCountry,
                onCountryChanged: (country) =>
                    setState(() => _selectedCountry = country),
                errorText: _fieldErrors['phone_number'],
              ),
              const SizedBox(height: 20),

              AuthField(
                label: 'Email address',
                controller: _emailController,
                hint: 'name@example.com',
                keyboardType: TextInputType.emailAddress,
                errorText: _fieldErrors['email'],
              ),
              const SizedBox(height: 20),

              AuthField(
                label: 'Full name',
                controller: _fullNameController,
                hint: 'Enter your full name',
                keyboardType: TextInputType.name,
                errorText: _fieldErrors['name'],
              ),
              const SizedBox(height: 20),

              // Username — checked live against GET /check-username.
              AuthField(
                label: 'Username',
                controller: _usernameController,
                hint: 'Choose unique username',
                errorText: _fieldErrors['username'],
                onChanged: (value) => ref
                    .read(usernameAvailabilityProvider.notifier)
                    .onUsernameChanged(value),
              ),
              const SizedBox(height: 6),
              _UsernameAvailabilityHint(
                state: usernameCheck,
                onSuggestionTap: (suggestion) {
                  _usernameController.text = suggestion;
                  ref
                      .read(usernameAvailabilityProvider.notifier)
                      .onUsernameChanged(suggestion);
                },
              ),
              const SizedBox(height: 14),

              PasswordField(
                controller: _passwordController,
                labelText: 'Password',
                hintText: 'Create a password (min 8 characters)',
                errorText: _fieldErrors['password'],
              ),
              const SizedBox(height: 20),

              PasswordField(
                controller: _confirmPasswordController,
                labelText: 'Confirm Password',
                hintText: 'Re-enter your password',
              ),
              const SizedBox(height: 16),

              // Terms & Conditions checkbox — required by POST /register.
              AuthTermsRow(
                value: _termsAccepted,
                onChanged: (value) => setState(() => _termsAccepted = value),
              ),

              if (_formError != null) ...[
                const SizedBox(height: 12),
                AuthErrorBanner(_formError!),
              ],
              const SizedBox(height: 20),

              AuthSubmitButton(
                label: 'Sign Up',
                isBusy: _isSubmitting,
                onPressed: _onSignUpPressed,
              ),
              const SizedBox(height: 24),

              AuthSwitchRow(
                prompt: 'Already have an account? ',
                action: 'Log in',
                onTap: _onLoginPressed,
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

/// Shows the live username-availability result below the username field,
/// with tappable suggestions when the typed name is taken.
class _UsernameAvailabilityHint extends StatelessWidget {
  final UsernameAvailabilityState state;
  final ValueChanged<String> onSuggestionTap;

  const _UsernameAvailabilityHint(
      {required this.state, required this.onSuggestionTap});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final style = Theme.of(context).textTheme.bodySmall;

    switch (state.status) {
      case UsernameAvailability.idle:
        return const SizedBox.shrink();
      case UsernameAvailability.checking:
        return Text('Checking availability…', style: style);
      case UsernameAvailability.available:
        return Text('✓ Username available',
            style: style?.copyWith(color: scheme.primary));
      case UsernameAvailability.error:
        return Text("Couldn't check availability", style: style);
      case UsernameAvailability.taken:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('✗ Username taken',
                style: style?.copyWith(color: scheme.error)),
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
