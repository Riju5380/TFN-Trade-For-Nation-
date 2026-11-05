import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../core/widgets/legal_page.dart';

/// The terms shown on [TermsScreen].
///
/// DRAFT WORDING — written from what the app does, NOT reviewed by a lawyer.
/// It must be replaced/approved by TFN's legal team before public release,
/// and the version label below must then match the backend's `terms_version`
/// (`docs/FLUTTER_APP_API_GUIDE.md` §5.1 / §5.3).
const List<LegalSection> _kTermsSections = [
  LegalSection(
    '1. About TFN',
    'Trade For Nation (TFN) is an education and community app operated by '
        'TFN Educare Technologies Private Limited. It offers paid courses, '
        'approved market news, trading calls shared by our team, and a '
        'community chat.',
  ),
  LegalSection(
    '2. Education only, not investment advice',
    'Everything in TFN, including courses, news and Live Calls, is shared '
        'for learning and information. It is not personalised investment '
        'advice and is not a recommendation to buy or sell any security. '
        'Please do your own research or speak to a registered adviser '
        'before you invest.',
  ),
  LegalSection(
    '3. Risk of loss',
    'Trading and investing in the stock market involves risk, and you can '
        'lose some or all of your money. Past performance does not '
        'guarantee future results. TFN is not responsible for any gain or '
        'loss you make from acting on content in the app.',
  ),
  LegalSection(
    '4. Your account',
    'You must give accurate details when you sign up and keep your password '
        'and OTP private. You are responsible for activity on your account. '
        'One person, one account: please do not share your login.',
  ),
  LegalSection(
    '5. Courses and payments',
    'Paid courses are unlocked after a successful payment through our '
        'payment partner. Course videos and documents are for your personal '
        'use only. You may not copy, record, share or resell them.',
  ),
  LegalSection(
    '6. Community conduct',
    'Be respectful in Community Chat. Do not post spam, abuse, '
        'misleading tips, or promotions. Messages may be moderated and '
        'accounts that break these rules may be restricted or removed.',
  ),
  LegalSection(
    '7. Privacy',
    'We collect the details you give us (name, email, phone number) and '
        'your usage of the app to run your account, process payments, send '
        'OTPs and improve TFN. We do not sell your personal data.',
  ),
  LegalSection(
    '8. Changes to these terms',
    'We may update these terms from time to time. When we do, the version '
        'shown above changes and we may ask you to accept the new terms '
        'again.',
  ),
  LegalSection(
    '9. Contact',
    'Questions about these terms? Use "Contact support" in the app.',
  ),
];

/// Terms & Conditions page, reachable from Log In and Sign Up before the
/// user has an account (the `/terms` route is public — see `app_router.dart`)
/// and from the Profile page.
///
/// With [showAgree] (the default, used from Log In / Sign Up) it ends with an
/// "I Agree" button that pops with `true` so the caller can tick its Terms
/// checkbox; going back pops with `null`. From Profile it is read-only.
class TermsScreen extends StatelessWidget {
  /// Whether to show the "I Agree" button.
  final bool showAgree;

  /// Constructs a [TermsScreen].
  const TermsScreen({super.key, this.showAgree = true});

  @override
  Widget build(BuildContext context) {
    return LegalPage(
      title: 'Terms & Conditions',
      version: 'Version v1.3 · 15 Jul 2026',
      sections: _kTermsSections,
      onAgree: showAgree ? () => context.pop(true) : null,
    );
  }
}
