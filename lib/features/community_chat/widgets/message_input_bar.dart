/// Widget for the Community Chat feature.
///
/// Text input + send button for posting to the global chat feed. Handles
/// three input states beyond the plain composer: a transient send error
/// (shown once, text kept for editing), a permanent muted/banned
/// restriction (input disabled for the rest of the session), and an
/// in-flight send (input disabled so the user can't double-submit).
library;

import 'package:flutter/material.dart';

/// A bottom text field + send button bar for composing a chat message.
///
/// Calls [onSend] with the trimmed message text when the user sends; awaits
/// the returned `Future<bool>` and only clears the field when it resolves
/// `true` — a rejected message stays editable so the user can fix and
/// retry. Text-only, per REQUIREMENTS.md §3 — no image/attachment
/// affordance.
class MessageInputBar extends StatefulWidget {
  /// Called with the trimmed message text when the user sends a message.
  /// Return `true` to clear the field, `false` to keep the text.
  final Future<bool> Function(String text) onSend;

  /// Whether the input is currently usable — `false` once a mute/ban
  /// restriction has been seen this session.
  final bool enabled;

  /// Shown instead of a transient [errorText] when [enabled] is `false` —
  /// the server's verbatim restriction message.
  final String? disabledMessage;

  /// A transient send-failure message to show once beneath the field.
  final String? errorText;

  /// True while a send is in flight — disables the send button.
  final bool isSending;

  /// Constructs a [MessageInputBar].
  const MessageInputBar({
    super.key,
    required this.onSend,
    this.enabled = true,
    this.disabledMessage,
    this.errorText,
    this.isSending = false,
  });

  @override
  State<MessageInputBar> createState() => _MessageInputBarState();
}

class _MessageInputBarState extends State<MessageInputBar> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final text = _controller.text.trim();
    if (text.isEmpty || widget.isSending) return;
    final cleared = await widget.onSend(text);
    if (cleared) _controller.clear();
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final banner = !widget.enabled ? widget.disabledMessage : widget.errorText;

    return Material(
      color: colorScheme.surface,
      elevation: 0,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 8.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (banner != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8.0),
                  child: Text(
                    banner,
                    style: Theme.of(context)
                        .textTheme
                        .bodySmall
                        ?.copyWith(color: colorScheme.error),
                  ),
                ),
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Expanded(
                    child: TextField(
                      controller: _controller,
                      enabled: widget.enabled,
                      style: Theme.of(context).textTheme.bodyMedium,
                      decoration: InputDecoration(
                        isDense: true,
                        hintText: 'Message the community...',
                        border: OutlineInputBorder(
                          borderRadius:
                              const BorderRadius.all(Radius.circular(20.0)),
                          borderSide:
                              BorderSide(color: colorScheme.outlineVariant),
                        ),
                        contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16.0, vertical: 8.0),
                      ),
                      textInputAction: TextInputAction.send,
                      onSubmitted: (_) => _submit(),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton.filled(
                    onPressed:
                        widget.enabled && !widget.isSending ? _submit : null,
                    icon: const Icon(Icons.send_rounded, size: 20),
                    tooltip: 'Send',
                    visualDensity: VisualDensity.compact,
                    style:
                        IconButton.styleFrom(minimumSize: const Size(36, 36)),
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
