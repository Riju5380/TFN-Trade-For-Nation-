import 'package:flutter/material.dart';
import '../../../core/widgets/legal_page.dart';

/// The privacy policy shown on [PrivacyPolicyScreen].
///
/// DRAFT WORDING — written from what the app actually does, NOT reviewed by a
/// lawyer. TFN's legal team must replace/approve it before public release.
const List<LegalSection> _kPrivacySections = [
  LegalSection(
    '1. What we collect',
    'The details you give us when you sign up: your name, username, email '
        'address and phone number. We also record which courses you own, '
        'your progress, and the messages you post in Community Chat.',
  ),
  LegalSection(
    '2. How we use it',
    'To run your account, send one-time codes, unlock the courses you buy, '
        'show your progress and certificates, and give you support. We do '
        'not sell your personal data.',
  ),
  LegalSection(
    '3. Payments',
    'Payments are handled by our payment partner. TFN does not see or store '
        'your card or bank details.',
  ),
  LegalSection(
    '4. Who can see what',
    'Messages you post in Community Chat are visible to other members. Your '
        'email address and phone number are never shown to other members.',
  ),
  LegalSection(
    '5. Notes and downloads',
    'Lesson notes, bookmarks and highlights you make are stored only on your '
        'phone. Course videos and documents cannot be screen-recorded or '
        'shared.',
  ),
  LegalSection(
    '6. Keeping and deleting data',
    'We keep your data while your account is active. To close your account '
        'and delete your data, contact support from the Profile page.',
  ),
  LegalSection(
    '7. Contact',
    'Questions about your privacy? Use "Contact support" in the app.',
  ),
];

/// Privacy policy page, reachable from the Profile page (and readable before
/// login — the `/privacy` route is public, like `/terms`).
class PrivacyPolicyScreen extends StatelessWidget {
  /// Constructs a [PrivacyPolicyScreen].
  const PrivacyPolicyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const LegalPage(
      title: 'Privacy policy',
      version: 'Version v1.0 · draft',
      sections: _kPrivacySections,
    );
  }
}
