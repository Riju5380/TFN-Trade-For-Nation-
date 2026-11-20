/// Small pure helpers shared by the lesson video player and document viewer.
///
/// Kept free of Flutter widgets so the rules can be unit-tested and read in
/// one place.
library;

import 'models/course_model.dart';

/// The playback speeds offered in the video player's speed sheet.
const List<double> kPlaybackSpeeds = [0.5, 0.75, 1.0, 1.25, 1.5, 2.0];

/// The short label on the player's speed chip: `1x`, `0.75x`, `2x`.
String speedChipLabel(double speed) =>
    speed == speed.roundToDouble() ? '${speed.toInt()}x' : '${speed}x';

/// The label of a speed in the speed sheet: `Normal` for 1x, otherwise
/// `0.5x`, `1.25x`, `2.0x`.
String speedMenuLabel(double speed) {
  if (speed == 1.0) return 'Normal';
  return speed == speed.roundToDouble()
      ? '${speed.toStringAsFixed(1)}x'
      : '${speed}x';
}

/// The lessons shown in the player's "Lessons" tab: every unlocked video,
/// link or document in [module], in the module's own order. Notes, locked
/// items and quiz placeholders are left out because they don't open a viewer.
List<ModuleContent> lessonsInModule(CourseModule module) {
  return [
    for (final content in module.contents)
      if (!content.locked &&
          (content.payloadKind == ContentPayloadKind.video ||
              content.payloadKind == ContentPayloadKind.link ||
              content.payloadKind == ContentPayloadKind.document))
        content,
  ];
}

/// The text of the anti-piracy watermark drawn over lessons: the learner's
/// name and the last three digits of their phone, e.g. `Archisman Saha ·
/// ••••427`. Either part may be missing; an empty string means no watermark.
String watermarkLabel(String? name, String? phone) {
  final cleanName = (name ?? '').trim();
  final digits = (phone ?? '').replaceAll(RegExp(r'\D'), '');
  final tail = digits.length >= 3 ? digits.substring(digits.length - 3) : '';
  final masked = tail.isEmpty ? '' : '••••$tail';
  return [cleanName, masked].where((part) => part.isNotEmpty).join(' · ');
}
