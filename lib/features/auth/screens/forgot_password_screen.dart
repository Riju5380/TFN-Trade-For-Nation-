import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../models/otp_purpose_model.dart';
import '../widgets/country_code_picker.dart';

/// Enumeration of contact options for password reset requests.
enum ResetMethod {
  /// Request password reset link via email.
  email,

  /// Request password reset code via SMS phone OTP.
  phone,
}

/// Forgot Password screen for requesting password reset instructions (Phase 1 UI skeleton).
///
/// Accepts an email or phone number and navigates to [OtpScreen] via `context.push('/otp', extra: OtpPurpose.passwordReset)`.
class ForgotPasswordScreen extends StatefulWidget {
  /// Constructs a [ForgotPasswordScreen] widget.
  const ForgotPasswordScreen({super.key});

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  ResetMethod _resetMethod = ResetMethod.email;
  CountryCode _selectedCountry = const CountryCode(
    flag: '🇮🇳',
    name: 'India',
    dialCode: '+91',
  );

  /// Handles submit password reset request.
  ///
  /// PHASE 1 NOTE: Navigates to OTP verification screen with [OtpPurpose.passwordReset].
  /// Phase 2 will execute the backend API call to dispatch reset OTP.
  void _onSubmitPressed() {
    context.push('/otp', extra: OtpPurpose.passwordReset);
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
                  color: Theme.of(context).textTheme.bodyMedium?.color?.withValues(alpha: 0.7),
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
                  });
                },
              ),
              const SizedBox(height: 20),

              // Email or Phone input field
              if (_resetMethod == ResetMethod.email)
                const TextField(
                  keyboardType: TextInputType.emailAddress,
                  decoration: InputDecoration(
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
                    const Expanded(
                      child: TextField(
                        keyboardType: TextInputType.phone,
                        decoration: InputDecoration(
                          labelText: 'Phone Number',
                          hintText: 'Enter registered phone',
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ),
                  ],
                ),
              const SizedBox(height: 24),

              // Submit Button
              ElevatedButton(
                onPressed: _onSubmitPressed,
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  backgroundColor: Theme.of(context).colorScheme.primary,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                child: const Text(
                  'Send Reset Request',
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
