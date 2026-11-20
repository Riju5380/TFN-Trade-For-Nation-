/// Contact Support form — raises a new ticket.
///
/// Reachable both while logged out (Login/Signup screens, posting to the
/// guest endpoint, `FLUTTER_APP_API_GUIDE.md` §5.34) and while logged in
/// (from the Support ticket list, `POST /support-tickets`, §5.32) — see
/// REQUIREMENTS.md §10. Which flow runs is decided by [authProvider]'s
/// status, not a route argument, so this screen behaves correctly no
/// matter how it was reached.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/widgets/tfn_app_bar.dart';
import '../../../core/widgets/tfn_segmented_toggle.dart';
import '../../auth/providers/auth_provider.dart';
import '../../auth/widgets/auth_parts.dart';
import '../../auth/widgets/auth_phone_field.dart';
import '../../auth/widgets/country_code_picker.dart';
import '../models/support_ticket_model.dart';
import '../providers/support_tickets_provider.dart';
import '../repository/support_repository.dart';

/// Displays the "Contact support" ticket-raising form.
///
/// Redesign: a "Call me | WhatsApp me" toggle, the phone row, then plain
/// hint-only Subject and Description boxes and a green Submit button.
class ContactSupportFormScreen extends ConsumerStatefulWidget {
  /// Constructs a [ContactSupportFormScreen].
  const ContactSupportFormScreen({super.key});

  @override
  ConsumerState<ContactSupportFormScreen> createState() =>
      _ContactSupportFormScreenState();
}

class _ContactSupportFormScreenState
    extends ConsumerState<ContactSupportFormScreen> {
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _subjectController = TextEditingController();
  final TextEditingController _descriptionController = TextEditingController();

  CountryCode _selectedCountry = const CountryCode(
    flag: '🇮🇳',
    name: 'India',
    dialCode: '+91',
  );
  SupportTicketChannel _channel = SupportTicketChannel.call;
  bool _isSubmitting = false;
  Map<String, String> _fieldErrors = {};
  String? _formError;

  @override
  void dispose() {
    _phoneController.dispose();
    _subjectController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  /// Handles the submit button — raises a ticket via the guest endpoint
  /// (§5.34) while logged out, or the authenticated one (§5.32) otherwise.
  Future<void> _onSubmitPressed() async {
    if (_isSubmitting) return;

    final auth = ref.read(authProvider);
    final isGuest = auth.status != AuthStatus.authenticated;
    final subject = _subjectController.text.trim();
    final description = _descriptionController.text.trim();

    setState(() {
      _isSubmitting = true;
      _formError = null;
      _fieldErrors = {};
    });

    try {
      if (isGuest) {
        final phoneNumber =
            '${_selectedCountry.dialCode}${_phoneController.text.trim()}';
        await ref.read(supportRepositoryProvider).raiseGuestTicket(
              phoneNumber: phoneNumber,
              channel: _channel,
              subject: subject,
              description: description.isEmpty ? null : description,
            );
        if (!mounted) return;
        _showGuestConfirmationAndClose();
      } else {
        final overridePhone = _phoneController.text.trim();
        await ref.read(supportRepositoryProvider).raiseTicket(
              token: auth.token!,
              channel: _channel,
              subject: subject,
              description: description.isEmpty ? null : description,
              contactPhoneNumber: overridePhone.isEmpty
                  ? null
                  : '${_selectedCountry.dialCode}$overridePhone',
            );
        if (!mounted) return;
        ref.read(supportTicketsProvider.notifier).refresh();
        Navigator.pop(context);
      }
    } on ApiException catch (e) {
      setState(() {
        _fieldErrors = e.fieldErrors
            .map((field, messages) => MapEntry(field, messages.first));
        if (e.statusCode == 429) {
          final retryAfter = e.retryAfterSeconds;
          _formError = retryAfter == null
              ? 'Too many attempts — please try again shortly.'
              : 'Too many attempts — please try again in $retryAfter seconds.';
        } else if (_fieldErrors.isEmpty) {
          _formError = e.message;
        }
      });
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  /// Shows a one-time confirmation for the guest flow — there's no ticket
  /// to navigate to afterward, since a guest has no token to fetch it back
  /// with (§5.34).
  void _showGuestConfirmationAndClose() {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text("We'll be in touch"),
        content: const Text(
          'Thanks — our support team will reach out to you shortly over '
          'the number you provided.',
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(dialogContext);
              Navigator.pop(context);
            },
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final auth = ref.watch(authProvider);
    final isGuest = auth.status != AuthStatus.authenticated;

    return Scaffold(
      appBar: const TfnAppBar(pageTitle: 'Contact Support'),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(28, 24, 28, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                isGuest
                    ? "Can't log in, or stuck signing up? Tell us what's "
                        'wrong and how to reach you.'
                    : "Tell us what's wrong — we'll reach out directly.",
                style: theme.textTheme.bodyLarge,
              ),
              const SizedBox(height: 24),

              // Channel choice: the selected option shows a check, the
              // other keeps its icon.
              TfnSegmentedToggle(
                labels: const ['Call me', 'WhatsApp me'],
                icons: const [Icons.call_outlined, Icons.chat_outlined],
                showCheckOnSelected: true,
                selectedIndex: _channel == SupportTicketChannel.call ? 0 : 1,
                onChanged: (index) => setState(() => _channel = index == 0
                    ? SupportTicketChannel.call
                    : SupportTicketChannel.text),
              ),
              const SizedBox(height: 20),

              // Phone number — required for guests, optional override when
              // already logged in (defaults silently to the account number).
              AuthPhoneField(
                controller: _phoneController,
                hint: isGuest
                    ? 'Phone Number'
                    : "Phone Number (optional - defaults to your account's)",
                country: _selectedCountry,
                onCountryChanged: (country) =>
                    setState(() => _selectedCountry = country),
                errorText: _fieldErrors['phone_number'] ??
                    _fieldErrors['contact_phone_number'],
              ),
              const SizedBox(height: 16),

              // Subject.
              TextField(
                controller: _subjectController,
                decoration: InputDecoration(
                  hintText: 'Subject',
                  errorText: _fieldErrors['subject'],
                ),
              ),
              const SizedBox(height: 16),

              // Description (optional).
              TextField(
                controller: _descriptionController,
                minLines: 5,
                maxLines: 5,
                decoration: const InputDecoration(
                  hintText: 'Description (optional)',
                  alignLabelWithHint: true,
                ),
              ),

              if (_formError != null) ...[
                const SizedBox(height: 16),
                AuthErrorBanner(_formError!),
              ],
              const SizedBox(height: 24),

              AuthSubmitButton(
                label: 'Submit',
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
