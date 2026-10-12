import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/otp/otp_provider_exception.dart';
import '../../../core/otp/otp_provider_service.dart';
import '../models/otp_purpose_model.dart';
import '../models/otp_screen_args_model.dart';
import '../models/reset_password_args_model.dart';
import '../providers/auth_provider.dart';

/// OTP verification screen for confirming user registration or password reset.
///
/// Branches on whether [OtpScreenArgs.reqId] is set:
/// - Set (always true for signup/login-retry, phone-only; true for
///   password-reset when the phone method was chosen): the typed code is
///   verified against MSG91 directly ([OtpProviderService.verifyOtp]),
///   which returns an access token forwarded to the backend — the backend
///   independently re-verifies it with MSG91 (`docs/FLUTTER_APP_API_GUIDE.md`
///   §3). Signup reports it to `POST /register/verify-otp`, which logs the
///   user in — navigates to `/home`. Password Reset carries the token
///   forward to [ResetPasswordScreen].
/// - `null` (password-reset by email only — MSG91's widget is phone/SMS-only):
///   the typed code is submitted as-is, unchecked here, to
///   [ResetPasswordScreen] — the backend checks it in one call at
///   `POST /forgot-password/reset`.
class OtpScreen extends ConsumerStatefulWidget {
  /// Navigation arguments — purpose, identifier, and (for phone identifiers)
  /// the MSG91 request ID for the code that was already sent.
  final OtpScreenArgs args;

  /// Constructs an [OtpScreen] widget.
  const OtpScreen({super.key, required this.args});

  @override
  ConsumerState<OtpScreen> createState() => _OtpScreenState();
}

class _OtpScreenState extends ConsumerState<OtpScreen> {
  /// Every code in this app is 6 digits, whether typed for MSG91 or for the
  /// backend's own Stub-mode/email codes — see `docs/FLUTTER_APP_API_GUIDE.md`
  /// §3's example (`"482913"`).
  static const _codeLength = 6;

  final List<TextEditingController> _controllers =
      List.generate(_codeLength, (_) => TextEditingController());
  final List<FocusNode> _focusNodes =
      List.generate(_codeLength, (_) => FocusNode());

  int _resendSeconds = 30;
  Timer? _timer;
  bool _isSubmitting = false;
  bool _isResending = false;
  String? _errorMessage;

  /// The MSG91 request ID for the current code, or `null` for an email
  /// identifier (which never goes through MSG91 at all) — starts as
  /// whatever [OtpScreenArgs.reqId] carried in.
  String? _reqId;

  @override
  void initState() {
    super.initState();
    _reqId = widget.args.reqId;
    _startResendCountdown();
  }

  @override
  void dispose() {
    _timer?.cancel();
    for (var controller in _controllers) {
      controller.dispose();
    }
    for (var node in _focusNodes) {
      node.dispose();
    }
    super.dispose();
  }

  /// Starts the 30-second resend OTP countdown timer.
  void _startResendCountdown() {
    _resendSeconds = 30;
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_resendSeconds > 0) {
        setState(() {
          _resendSeconds--;
        });
      } else {
        timer.cancel();
      }
    });
  }

  String get _enteredCode => _controllers.map((c) => c.text).join();

  /// Resends the code. With a [_reqId] (phone), re-sends via
  /// [OtpProviderService.retryOtp] for the same request ID — never a fresh
  /// `POST /register`. Without one (email only), re-calls
  /// `requestPasswordResetOtp` (`docs/FLUTTER_APP_API_GUIDE.md` §5.7) for a
  /// fresh backend-generated code.
  Future<void> _onResendOtpPressed() async {
    if (_resendSeconds > 0 || _isResending) return;

    setState(() {
      _isResending = true;
      _errorMessage = null;
    });

    try {
      final reqId = _reqId;
      if (reqId != null) {
        await ref.read(otpProviderServiceProvider).retryOtp(reqId);
      } else {
        await ref
            .read(authProvider.notifier)
            .requestPasswordResetOtp(widget.args.identifier);
      }
      if (!mounted) return;
      _startResendCountdown();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('A new OTP code has been sent.'),
          duration: Duration(seconds: 2),
        ),
      );
    } on OtpProviderException catch (e) {
      setState(() => _errorMessage = e.message);
    } on ApiException catch (e) {
      setState(() => _errorMessage = e.message);
    } finally {
      if (mounted) setState(() => _isResending = false);
    }
  }

  /// Handles OTP Verify button press.
  ///
  /// With a [_reqId] (phone): verifies the entered code against MSG91
  /// first, then forwards the access token it returns — Signup reports it
  /// to the backend, which logs the user in; Password Reset carries it to
  /// [ResetPasswordScreen]. Without one (email only): the typed code is
  /// forwarded to [ResetPasswordScreen] unchecked — the backend checks it
  /// in one call at `POST /forgot-password/reset`.
  Future<void> _onVerifyPressed() async {
    if (_isSubmitting) return;
    final code = _enteredCode;
    if (code.length != _codeLength) {
      setState(() => _errorMessage = 'Enter all $_codeLength digits');
      return;
    }

    setState(() {
      _isSubmitting = true;
      _errorMessage = null;
    });

    try {
      final reqId = _reqId;
      if (reqId == null) {
        if (!mounted) return;
        context.push(
          '/reset-password',
          extra: ResetPasswordArgs.withCode(
              identifier: widget.args.identifier, code: code),
        );
        return;
      }

      final accessToken = await ref
          .read(otpProviderServiceProvider)
          .verifyOtp(reqId: reqId, otp: code);

      if (widget.args.purpose != OtpPurpose.signup) {
        if (!mounted) return;
        context.push(
          '/reset-password',
          extra: ResetPasswordArgs.withAccessToken(
              identifier: widget.args.identifier, accessToken: accessToken),
        );
        return;
      }

      await ref.read(authProvider.notifier).verifySignupOtp(
            phoneNumber: widget.args.identifier,
            accessToken: accessToken,
          );
      if (!mounted) return;
      context.go('/home');
    } on OtpProviderException catch (e) {
      setState(() => _errorMessage = e.message);
    } on ApiException catch (e) {
      setState(
          () => _errorMessage = e.firstErrorFor('access_token') ?? e.message);
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isSignup = widget.args.purpose == OtpPurpose.signup;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Verify OTP'),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Enter Verification Code',
                style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              Text(
                isSignup
                    ? 'We sent a 6-digit code to your registered mobile number.'
                    : 'Enter the 6-digit verification code to reset your password.',
                style: TextStyle(
                  color: Theme.of(context)
                      .textTheme
                      .bodyMedium
                      ?.color
                      ?.withValues(alpha: 0.7),
                ),
              ),
              const SizedBox(height: 32),

              // 6 Digit Input Boxes
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: List.generate(_codeLength, (index) {
                  return SizedBox(
                    width: 44,
                    height: 60,
                    child: TextField(
                      controller: _controllers[index],
                      focusNode: _focusNodes[index],
                      keyboardType: TextInputType.number,
                      textAlign: TextAlign.center,
                      maxLength: 1,
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                      ),
                      inputFormatters: [
                        FilteringTextInputFormatter.digitsOnly,
                      ],
                      decoration: const InputDecoration(
                        counterText: '',
                        // Default OutlineInputBorder content padding eats
                        // most of a 44px-wide box, pushing the digit off to
                        // one side — isDense + zero padding lets it center
                        // in the box regardless of how narrow it is.
                        isDense: true,
                        contentPadding: EdgeInsets.symmetric(vertical: 12),
                        border: OutlineInputBorder(),
                      ),
                      onChanged: (value) {
                        if (value.isNotEmpty && index < _codeLength - 1) {
                          FocusScope.of(context)
                              .requestFocus(_focusNodes[index + 1]);
                        } else if (value.isEmpty && index > 0) {
                          FocusScope.of(context)
                              .requestFocus(_focusNodes[index - 1]);
                        }
                      },
                    ),
                  );
                }),
              ),
              const SizedBox(height: 16),

              if (_errorMessage != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 16.0),
                  child: Text(
                    _errorMessage!,
                    style: const TextStyle(
                        color: Colors.red,
                        fontSize: 13,
                        fontWeight: FontWeight.w600),
                    textAlign: TextAlign.center,
                  ),
                ),

              // Verify Button
              ElevatedButton(
                onPressed: _isSubmitting ? null : _onVerifyPressed,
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
                        'Verify OTP',
                        style: TextStyle(
                            fontSize: 16, fontWeight: FontWeight.bold),
                      ),
              ),
              const SizedBox(height: 24),

              // Resend Timer Row
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Text("Didn't receive code? "),
                  if (_resendSeconds > 0)
                    Text(
                      'Resend in ${_resendSeconds}s',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: Theme.of(context).textTheme.bodyMedium?.color,
                      ),
                    )
                  else
                    GestureDetector(
                      onTap: _isResending ? null : _onResendOtpPressed,
                      child: Text(
                        _isResending ? 'Sending…' : 'Resend OTP',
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
