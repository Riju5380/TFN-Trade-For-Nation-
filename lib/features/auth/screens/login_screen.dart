import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../widgets/country_code_picker.dart';
import '../widgets/password_field.dart';

/// Enumeration of supported user login methods.
enum LoginMethod {
  /// Login using registered email address.
  email,

  /// Login using registered phone number + country code.
  phone,
}

/// Login screen supporting Email or Phone login modes (Phase 1 UI skeleton).
///
/// Navigates to [HomeScreen] via `context.go('/home')` on login tap, clearing
/// auth screens from the navigation stack.
class LoginScreen extends StatefulWidget {
  /// Constructs a [LoginScreen] widget.
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  LoginMethod _selectedMethod = LoginMethod.email;
  bool _rememberMe = false;
  CountryCode _selectedCountry = const CountryCode(
    flag: '🇮🇳',
    name: 'India',
    dialCode: '+91',
  );

  /// Handles Login button press.
  ///
  /// PHASE 1 NOTE: Navigates to main app shell using [context.go('/home')] to clear
  /// authentication screens from back-stack history. Phase 2 will execute real
  /// credentials validation against Laravel REST API.
  void _onLoginPressed() {
    context.go('/home');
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
                  });
                },
              ),
              const SizedBox(height: 20),

              // Email or Phone Input Field
              if (_selectedMethod == LoginMethod.email)
                const TextField(
                  keyboardType: TextInputType.emailAddress,
                  decoration: InputDecoration(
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
                    const Expanded(
                      child: TextField(
                        keyboardType: TextInputType.phone,
                        decoration: InputDecoration(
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
              const PasswordField(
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
              const SizedBox(height: 20),

              // Login Button
              ElevatedButton(
                onPressed: _onLoginPressed,
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  backgroundColor: Theme.of(context).colorScheme.primary,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                child: const Text(
                  'Log In',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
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
            ],
          ),
        ),
      ),
    );
  }
}
