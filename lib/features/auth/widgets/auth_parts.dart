import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

/// A soft red box showing a form-level error (wrong password, terms not
/// accepted, network problem...), replacing the old bare red text.
class AuthErrorBanner extends StatelessWidget {
  /// The message to show.
  final String message;

  /// Constructs an [AuthErrorBanner].
  const AuthErrorBanner(this.message, {super.key});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: scheme.errorContainer.withValues(alpha: 0.6),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: scheme.error.withValues(alpha: 0.35)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.error_outline, size: 20, color: scheme.error),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: scheme.onErrorContainer,
                    fontWeight: FontWeight.w600,
                  ),
            ),
          ),
        ],
      ),
    );
  }
}

/// The big green full-width button at the bottom of auth forms, with a
/// spinner while the request is running.
///
/// Built on [ElevatedButton] (styled by the app theme) so existing widget
/// tests that look for an `ElevatedButton` keep working.
class AuthSubmitButton extends StatelessWidget {
  /// Button text.
  final String label;

  /// Whether a request is in flight (disables the button, shows a spinner).
  final bool isBusy;

  /// Called when the button is pressed.
  final VoidCallback onPressed;

  /// Constructs an [AuthSubmitButton].
  const AuthSubmitButton({
    super.key,
    required this.label,
    required this.isBusy,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    // No fixed height: the theme's button padding plus the text needs about
    // 58px, and forcing less clips the label. Width is set by the form.
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton(
        onPressed: isBusy ? null : onPressed,
        child: isBusy
            ? const SizedBox(
                height: 22,
                width: 22,
                child: CircularProgressIndicator(
                    strokeWidth: 2.5, color: Colors.white),
              )
            : Text(label),
      ),
    );
  }
}

/// A checkbox followed by "I agree to the Terms & Conditions", where the
/// "Terms & Conditions" part is an underlined link that opens the Terms
/// screen. Tapping "I Agree" on that screen ticks the box.
class AuthTermsRow extends StatelessWidget {
  /// Whether the box is ticked.
  final bool value;

  /// Called with the new value when the box is toggled.
  final ValueChanged<bool> onChanged;

  /// Constructs an [AuthTermsRow].
  const AuthTermsRow({super.key, required this.value, required this.onChanged});

  /// Opens the Terms screen; if the user presses "I Agree" there, ticks the
  /// box for them.
  Future<void> _openTerms(BuildContext context) async {
    // `extra: true` asks the Terms screen to show its sticky "I Agree"
    // button and to hand back `true` when it is pressed.
    final agreed = await context.push<bool>('/terms', extra: true);
    if (agreed == true) onChanged(true);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Row(
      children: [
        Checkbox(
          value: value,
          onChanged: (checked) => onChanged(checked ?? false),
        ),
        Expanded(
          child: Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              const Text('I agree to the '),
              InkWell(
                onTap: () => _openTerms(context),
                child: Text(
                  'Terms & Conditions',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.primary,
                    fontWeight: FontWeight.w600,
                    decoration: TextDecoration.underline,
                    decorationColor: theme.colorScheme.primary,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// "Don't have an account? **Sign up**" style row: a plain prompt followed
/// by a bold green tappable action.
class AuthSwitchRow extends StatelessWidget {
  /// Plain text before the action, e.g. "Don't have an account? ".
  final String prompt;

  /// The tappable bold text, e.g. "Sign up".
  final String action;

  /// Called when the action is tapped.
  final VoidCallback onTap;

  /// Constructs an [AuthSwitchRow].
  const AuthSwitchRow({
    super.key,
    required this.prompt,
    required this.action,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text(prompt, style: theme.textTheme.bodyLarge),
        InkWell(
          onTap: onTap,
          child: Text(
            action,
            style: theme.textTheme.bodyLarge?.copyWith(
              fontWeight: FontWeight.w700,
              color: theme.colorScheme.primary,
            ),
          ),
        ),
      ],
    );
  }
}

/// The "Need help? Contact support" link with a headset icon, shown at the
/// bottom of the login and signup screens.
class AuthSupportLink extends StatelessWidget {
  /// Constructs an [AuthSupportLink].
  const AuthSupportLink({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Center(
      child: TextButton.icon(
        onPressed: () => context.push('/support/new'),
        icon: const Icon(Icons.headset_mic_outlined, size: 20),
        label: Text(
          'Need help? Contact support',
          style: theme.textTheme.bodyLarge?.copyWith(
            color: theme.colorScheme.primary,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}
