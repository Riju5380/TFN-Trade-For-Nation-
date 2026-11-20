/// The text of TFN's legal documents shown inside the app.
///
/// Kept in this one file, separate from the screen that displays it, so the
/// wording can be replaced without touching any UI code.
///
/// IMPORTANT (TODO for the client): the full Terms & Conditions wording from
/// the previous build could not be recovered. Sections 1-3 below were read
/// from photos of that build; everything after them must be replaced with
/// the client's approved legal text before release.
library;

/// One numbered section of a legal document.
class LegalSection {
  /// The section heading, e.g. "1. About TFN".
  final String heading;

  /// The section body text.
  final String body;

  /// Constructs a [LegalSection].
  const LegalSection({required this.heading, required this.body});
}

/// A full legal document: title, version label and its sections.
class LegalDocument {
  /// Screen title, e.g. "Terms & Conditions".
  final String title;

  /// Version label shown in the chip at the top, e.g. "v1.3 · 15 Jul 2026".
  final String versionLabel;

  /// The document's sections in reading order.
  final List<LegalSection> sections;

  /// Constructs a [LegalDocument].
  const LegalDocument({
    required this.title,
    required this.versionLabel,
    required this.sections,
  });
}

/// The Privacy Policy — a PLACEHOLDER.
///
/// The real policy text was not available when the app was rebuilt, and legal
/// wording must not be invented. The client has to supply the approved text
/// before release; replace the single section below with it.
const LegalDocument privacyPolicy = LegalDocument(
  title: 'Privacy policy',
  versionLabel: 'draft',
  sections: [
    LegalSection(
      heading: 'Coming soon',
      body: 'Our full privacy policy will be published here before launch. '
          'If you have questions about how your data is handled, please '
          'contact support from the Profile page.',
    ),
  ],
);

/// The Terms & Conditions. The version matches the `terms_version` the
/// backend records when a user signs up (`v1.3 — 15 Jul 2026`).
const LegalDocument termsAndConditions = LegalDocument(
  title: 'Terms & Conditions',
  versionLabel: 'v1.3 · 15 Jul 2026',
  sections: [
    LegalSection(
      heading: '1. About TFN',
      body: 'Trade For Nation (TFN) is an education and community app '
          'operated by TFN Educare Technologies Private Limited. It offers '
          'paid courses, approved market news, trading calls shared by our '
          'team, and a community chat.',
    ),
    LegalSection(
      heading: '2. Education only, not investment advice',
      body: 'Everything in TFN, including courses, news and Live Calls, is '
          'shared for learning and information. It is not personalised '
          'investment advice and is not a recommendation to buy or sell any '
          'security. Please do your own research or speak to a registered '
          'adviser before you invest.',
    ),
    LegalSection(
      heading: '3. Risk of loss',
      body: 'Trading and investing in the stock market involves risk, and '
          'you can lose some or all of your money.',
    ),
  ],
);
