import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/config/feature_flags.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../core/otp/otp_provider_exception.dart';
import '../../../core/otp/otp_provider_service.dart';
import '../models/otp_purpose_model.dart';
import '../models/otp_screen_args_model.dart';
import '../models/signup_payload_model.dart';
import '../providers/auth_provider.dart';
import '../providers/username_availability_provider.dart';
import '../widgets/country_code_picker.dart';
import '../widgets/password_field.dart';
import '../widgets/terms_checkbox_row.dart';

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
    final theme = Theme.of(context);
    final usernameCheck = ref.watch(usernameAvailabilityProvider);

    return Scaffold(
      // Back arrow only (Sign Up is pushed from Log In); the headline below
      // carries the page title, as in the redesign.
      appBar: AppBar(),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Create your TFN Account',
                style: theme.textTheme.headlineLarge?.copyWith(fontSize: 28),
              ),
              const SizedBox(height: 6),
              Text(
                kPaperTradingEnabled
                    ? 'Start paper trading risk-free with virtual money'
                    : 'Learn trading and join the community',
                style: theme.textTheme.bodySmall,
              ),
              const SizedBox(height: 24),

              // Phone Number with Country Code Picker
              const AppFieldLabel('Phone number'),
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
                    child: AppTextField(
                      controller: _phoneController,
                      keyboardType: TextInputType.phone,
                      hintText: '10-digit number',
                      errorText: _fieldErrors['phone_number'],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              AppTextField(
                label: 'Email address',
                controller: _emailController,
                keyboardType: TextInputType.emailAddress,
                hintText: 'name@example.com',
                errorText: _fieldErrors['email'],
              ),
              const SizedBox(height: 16),

              AppTextField(
                label: 'Full name',
                controller: _fullNameController,
                keyboardType: TextInputType.name,
                hintText: 'Enter your full name',
                errorText: _fieldErrors['name'],
              ),
              const SizedBox(height: 16),

              // Username Field — checked live against GET /check-username.
              AppTextField(
                label: 'Username',
                controller: _usernameController,
                hintText: 'Choose unique username',
                errorText: _fieldErrors['username'],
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
              if (_fieldErrors['password'] != null)
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text(
                    _fieldErrors['password']!,
                    style: theme.textTheme.bodySmall
                        ?.copyWith(color: theme.colorScheme.error),
                  ),
                ),
              const SizedBox(height: 16),

              // Confirm Password Field
              PasswordField(
                controller: _confirmPasswordController,
                labelText: 'Confirm Password',
                hintText: 'Re-enter your password',
              ),
              const SizedBox(height: 16),

              // Terms & Conditions checkbox — required by POST /register.
              TermsCheckboxRow(
                value: _termsAccepted,
                onChanged: (value) => setState(() => _termsAccepted = value),
              ),

              if (_formError != null)
                Padding(
                  padding: const EdgeInsets.only(top: 4, bottom: 4),
                  child: Text(
                    _formError!,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.error,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              const SizedBox(height: 8),

              // Sign Up Button
              ElevatedButton(
                onPressed: _isSubmitting ? null : _onSignUpPressed,
                style: ElevatedButton.styleFrom(
                  minimumSize: const Size.fromHeight(52),
                ),
                child: _isSubmitting
                    ? SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: theme.colorScheme.onPrimary,
                        ),
                      )
                    : const Text('Sign Up'),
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
                        color: theme.colorScheme.primary,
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
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final base = theme.textTheme.bodySmall;

    switch (state.status) {
      case UsernameAvailability.idle:
        return const SizedBox.shrink();
      case UsernameAvailability.checking:
        return Text('Checking availability…', style: base);
      case UsernameAvailability.available:
        return Text('✓ Username available',
            style: base?.copyWith(
                color: colors.primary, fontWeight: FontWeight.w600));
      case UsernameAvailability.error:
        return Text("Couldn't check availability", style: base);
      case UsernameAvailability.taken:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('✗ Username taken',
                style: base?.copyWith(
                    color: colors.error, fontWeight: FontWeight.w600)),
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
