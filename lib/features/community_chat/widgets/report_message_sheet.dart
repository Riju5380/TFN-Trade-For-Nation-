/// Widget for the Community Chat feature.
///
/// Bottom sheet for reporting a message (`POST /chat/messages/{id}/report`,
/// §3.3) — a reason (max 500 chars) submitted against [ReportMessageSheet.messageId].
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/network/api_exception.dart';
import '../providers/community_chat_provider.dart';

/// Lets the user submit a report reason for [messageId].
class ReportMessageSheet extends ConsumerStatefulWidget {
  /// The id of the message being reported.
  final int messageId;

  /// Constructs a [ReportMessageSheet] for [messageId].
  const ReportMessageSheet({super.key, required this.messageId});

  @override
  ConsumerState<ReportMessageSheet> createState() => _ReportMessageSheetState();
}

class _ReportMessageSheetState extends ConsumerState<ReportMessageSheet> {
  final _controller = TextEditingController();
  bool _isSubmitting = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  /// Submits the typed reason, showing a [SnackBar] on success or failure —
  /// the three rejection cases in §3.3 all come back as a plain message,
  /// shown verbatim — and closing the sheet either way.
  Future<void> _submit() async {
    final reason = _controller.text.trim();
    if (reason.isEmpty || _isSubmitting) return;

    setState(() => _isSubmitting = true);
    final messenger = ScaffoldMessenger.of(context);
    try {
      await ref
          .read(communityChatProvider.notifier)
          .reportMessage(widget.messageId, reason);
      if (!mounted) return;
      Navigator.of(context).pop();
      messenger
          .showSnackBar(const SnackBar(content: Text('Report submitted.')));
    } on ApiException catch (e) {
      if (!mounted) return;
      Navigator.of(context).pop();
      messenger.showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 20,
        bottom: MediaQuery.of(context).viewInsets.bottom + 20,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Report message',
              style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 12),
          TextField(
            controller: _controller,
            maxLength: 500,
            maxLines: 3,
            decoration: const InputDecoration(
              hintText: 'Why are you reporting this message?',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          FilledButton(
            onPressed: _isSubmitting ? null : _submit,
            child: _isSubmitting
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Text('Submit report'),
          ),
        ],
      ),
    );
  }
}
