import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/otp/otp_provider_exception.dart';
import '../../../core/otp/otp_provider_service.dart';
import '../../../core/widgets/tfn_app_bar.dart';
import '../../auth/models/otp_purpose_model.dart';
import '../../auth/models/otp_screen_args_model.dart';
import '../../auth/providers/auth_provider.dart';

/// Hides all but the last 3 digits of [phone], keeping a leading country code:
/// `+919876543210` → `+91 ••••• ••210`.
String maskPhone(String phone) {
  final digits = phone.replaceAll(RegExp(r'[^0-9+]'), '');
  if (digits.length < 6) return phone;
  final tail = digits.substring(digits.length - 3);
  final hasPlus = digits.startsWith('+');
  // Assume a 2-digit country code when there is a "+" and enough digits.
  final code = hasPlus ? digits.substring(0, 3) : '';
  return '${code.isEmpty ? '' : '$code '}••••• ••$tail';
}

/// "Change password" page, opened from Profile.
///
/// The backend has no "change password while signed in" endpoint, so this
/// reuses the forgot-password flow: it sends a one-time code to the phone
/// number on the account, then the OTP screen and the "choose a new
/// password" screen take over. (Reset by email is switched off for now, so
/// text message is the only option.)
class ChangePasswordScreen extends ConsumerStatefulWidget {
  /// Constructs a [ChangePasswordScreen].
  const ChangePasswordScreen({super.key});

  @override
  ConsumerState<ChangePasswordScreen> createState() =>
      _ChangePasswordScreenState();
}

class _ChangePasswordScreenState extends ConsumerState<ChangePasswordScreen> {
  bool _isSending = false;
  String? _errorMessage;

  /// Asks the backend for a reset code, sends the SMS, then opens the OTP
  /// screen — the same steps as the Forgot password screen.
  Future<void> _sendCode(String phone) async {
    if (_isSending) return;
    setState(() {
      _isSending = true;
      _errorMessage = null;
    });
    try {
      await ref.read(authProvider.notifier).requestPasswordResetOtp(phone);
      final reqId = await ref.read(otpProviderServiceProvider).sendOtp(phone);
      if (!mounted) return;
      context.push(
        '/otp',
        extra: OtpScreenArgs(
          purpose: OtpPurpose.passwordReset,
          identifier: phone,
          reqId: reqId,
        ),
      );
    } on ApiException catch (e) {
      setState(() => _errorMessage = e.message);
    } on OtpProviderException catch (e) {
      setState(() => _errorMessage = e.message);
    } finally {
      if (mounted) setState(() => _isSending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final phone = ref.watch(authProvider).user?.phoneNumber ?? '';

    return Scaffold(
      appBar: const TfnAppBar(pageTitle: 'Change password'),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 28, 20, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Align(
                alignment: Alignment.centerLeft,
                child: Container(
                  width: 64,
                  height: 64,
                  decoration: BoxDecoration(
                    color: colors.primaryContainer,
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Icon(Icons.lock_outline_rounded,
                      size: 30, color: colors.primary),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Confirm it is you',
                style: theme.textTheme.headlineSmall
                    ?.copyWith(fontSize: 25, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 10),
              Text(
                'We will send a one-time code first. After you enter it, you '
                'can choose a new password.',
                style: theme.textTheme.bodyLarge
                    ?.copyWith(height: 1.6, color: colors.onSurfaceVariant),
              ),
              const SizedBox(height: 24),
              Text(
                'SEND THE CODE TO',
                style: theme.textTheme.labelMedium?.copyWith(
                  letterSpacing: 1,
                  color: colors.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 10),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                decoration: BoxDecoration(
                  color: colors.primaryContainer,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: colors.primary, width: 1.5),
                ),
                child: Row(
                  children: [
                    Icon(Icons.radio_button_checked,
                        size: 22, color: colors.primary),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Text message',
                              style: theme.textTheme.bodyLarge
                                  ?.copyWith(fontWeight: FontWeight.w500)),
                          const SizedBox(height: 2),
                          Text(
                            maskPhone(phone),
                            style: TextStyle(
                              fontFamily: 'JetBrainsMono',
                              fontSize: 13,
                              color: colors.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              if (_errorMessage != null) ...[
                const SizedBox(height: 14),
                Text(_errorMessage!,
                    style: TextStyle(color: colors.error),
                    textAlign: TextAlign.center),
              ],
              const SizedBox(height: 24),
              ElevatedButton(
                onPressed:
                    _isSending || phone.isEmpty ? null : () => _sendCode(phone),
                style: ElevatedButton.styleFrom(
                    minimumSize: const Size.fromHeight(52)),
                child: _isSending
                    ? const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(strokeWidth: 2.5),
                      )
                    : const Text('Send code'),
              ),
              const SizedBox(height: 14),
              Text(
                'Codes expire after a few minutes. If you did not ask for '
                'this, ignore the message.',
                textAlign: TextAlign.center,
                style: theme.textTheme.bodySmall
                    ?.copyWith(height: 1.5, color: colors.onSurfaceVariant),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
