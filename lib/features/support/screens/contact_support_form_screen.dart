/// Contact Support form — raises a new ticket.
///
/// Reachable both while logged out (Login/Signup screens, posting to the
/// guest endpoint, `docs/FLUTTER_APP_API_GUIDE.md` §5.34) and while logged in
/// (from the Support ticket list, `POST /support-tickets`, §5.32) — see
/// REQUIREMENTS.md §10. Which flow runs is decided by [authProvider]'s
/// status, not a route argument, so this screen behaves correctly no
/// matter how it was reached.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/widgets/tfn_app_bar.dart';
import '../../auth/providers/auth_provider.dart';
import '../../auth/widgets/country_code_picker.dart';
import '../models/support_ticket_model.dart';
import '../providers/support_tickets_provider.dart';
import '../repository/support_repository.dart';

/// Displays the "Contact support" ticket-raising form.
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
  final TextEditingController _descriptionController =
      TextEditingController();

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
    final auth = ref.watch(authProvider);
    final isGuest = auth.status != AuthStatus.authenticated;

    return Scaffold(
      appBar: const TfnAppBar(pageTitle: 'Contact Support'),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                isGuest
                    ? "Can't log in, or stuck signing up? Tell us what's "
                        'wrong and how to reach you.'
                    : "Tell us what's wrong — we'll reach out directly.",
                style: Theme.of(context).textTheme.bodyMedium,
              ),
              const SizedBox(height: 20),

              // Channel choice.
              SegmentedButton<SupportTicketChannel>(
                segments: const [
                  ButtonSegment(
                    value: SupportTicketChannel.call,
                    label: Text('Call me'),
                    icon: Icon(Icons.call_outlined),
                  ),
                  ButtonSegment(
                    value: SupportTicketChannel.text,
                    label: Text('WhatsApp me'),
                    icon: Icon(Icons.chat_outlined),
                  ),
                ],
                selected: {_channel},
                onSelectionChanged: (selection) =>
                    setState(() => _channel = selection.first),
              ),
              const SizedBox(height: 16),

              // Phone number — required for guests, optional override when
              // already logged in (defaults silently to the account number).
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  CountryCodePicker(
                    initialCountry: _selectedCountry,
                    onChanged: (country) =>
                        setState(() => _selectedCountry = country),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextField(
                      controller: _phoneController,
                      keyboardType: TextInputType.phone,
                      decoration: InputDecoration(
                        labelText: isGuest
                            ? 'Phone Number'
                            : 'Phone Number (optional)',
                        hintText: isGuest
                            ? 'Enter 10-digit number'
                            : "Leave blank to use your account's number",
                        border: const OutlineInputBorder(),
                        errorText: _fieldErrors['phone_number'] ??
                            _fieldErrors['contact_phone_number'],
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Subject.
              TextField(
                controller: _subjectController,
                decoration: InputDecoration(
                  labelText: 'Subject',
                  hintText: "What's this about?",
                  border: const OutlineInputBorder(),
                  errorText: _fieldErrors['subject'],
                ),
              ),
              const SizedBox(height: 16),

              // Description (optional).
              TextField(
                controller: _descriptionController,
                maxLines: 4,
                decoration: const InputDecoration(
                  labelText: 'Description (optional)',
                  hintText: 'Any more detail that would help our team',
                  border: OutlineInputBorder(),
                ),
              ),

              if (_formError != null)
                Padding(
                  padding: const EdgeInsets.only(top: 16.0),
                  child: Text(
                    _formError!,
                    style: const TextStyle(
                        color: Colors.red,
                        fontSize: 13,
                        fontWeight: FontWeight.w600),
                  ),
                ),
              const SizedBox(height: 20),

              ElevatedButton(
                onPressed: _isSubmitting ? null : _onSubmitPressed,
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
                        'Submit',
                        style: TextStyle(
                            fontSize: 16, fontWeight: FontWeight.bold),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
