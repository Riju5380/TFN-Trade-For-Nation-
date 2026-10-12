/// Unit tests for the uploaded-lesson-video `video` object (§5.14a) on
/// [ModuleContent], and the Support ticket `rejected` status.
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:tfn/features/courses/models/course_model.dart';
import 'package:tfn/features/support/models/support_ticket_model.dart';

/// Builds a Video content item's JSON with the given [video] object, matching
/// the shape of `GET /courses/{id}` in `docs/FLUTTER_APP_API_GUIDE.md` §5.14a.
Map<String, dynamic> _videoContentJson(Object? video, {bool locked = false}) {
  return {
    'id': 15,
    'title': 'Lesson 1 — Introduction',
    'content_type': 'Video',
    'order': 1,
    'locked': locked,
    'external_url': null,
    'document_url': null,
    'notes': null,
    'video': video,
  };
}

/// Builds a support ticket's JSON with the given raw [status] string.
Map<String, dynamic> _ticketJson(String status) {
  return {
    'id': 1,
    'channel': 'call',
    'subject': 'Refund not received',
    'description': null,
    'status': status,
    'contact_phone_number': '+919888888888',
    'created_at': '2026-08-21T07:00:00+00:00',
    'updated_at': '2026-08-21T07:00:00+00:00',
  };
}

void main() {
  group('ModuleContent.video (§5.14a)', () {
    test('ready video parses URL, cookies, expiry and is playable', () {
      final content = ModuleContent.fromJson(_videoContentJson({
        'status': 'ready',
        'hls_url': 'https://cdn.example.net/courses/12/15/source.m3u8',
        'cookies': {
          'CloudFront-Policy': 'p',
          'CloudFront-Signature': 's',
          'CloudFront-Key-Pair-Id': 'k',
        },
        'expires_at': '2099-01-01T00:00:00+00:00',
      }));

      final video = content.video!;
      expect(video.status, VideoStatus.ready);
      expect(video.isPlayable, isTrue);
      expect(video.isExpired, isFalse);
      expect(content.payloadKind, ContentPayloadKind.video);
      expect(
        video.httpHeaders['Cookie'],
        'CloudFront-Policy=p; CloudFront-Signature=s; CloudFront-Key-Pair-Id=k',
      );
    });

    test('ready video past expires_at reports expired', () {
      final content = ModuleContent.fromJson(_videoContentJson({
        'status': 'ready',
        'hls_url': 'https://cdn.example.net/a.m3u8',
        'cookies': {'CloudFront-Policy': 'p'},
        'expires_at': '2000-01-01T00:00:00+00:00',
      }));

      expect(content.video!.isExpired, isTrue);
    });

    for (final status in [
      'processing',
      'failed',
      'unavailable',
      'something_new'
    ]) {
      test('"$status" video is not playable and does not block completion', () {
        final content =
            ModuleContent.fromJson(_videoContentJson({'status': status}));

        expect(content.video!.isPlayable, isFalse);
        expect(content.payloadKind, ContentPayloadKind.videoNotReady);

        final module = CourseModule(
          id: 1,
          title: 'Module',
          order: 1,
          isCompleted: false,
          contents: [content],
        );
        expect(module.allContentConsumed(<int>{}), isTrue);
      });
    }

    test('null video (nothing uploaded, or locked) parses to null', () {
      final unlocked = ModuleContent.fromJson(_videoContentJson(null));
      final locked =
          ModuleContent.fromJson(_videoContentJson(null, locked: true));

      expect(unlocked.video, isNull);
      expect(unlocked.payloadKind, ContentPayloadKind.none);
      expect(locked.payloadKind, ContentPayloadKind.none);
    });
  });

  group('SupportTicket status', () {
    test('"rejected" parses to SupportTicketStatus.rejected', () {
      final ticket = SupportTicket.fromJson(_ticketJson('rejected'));
      expect(ticket.status, SupportTicketStatus.rejected);
      expect(ticket.status.label, 'Rejected');
    });

    test('an unknown status falls back to open instead of throwing', () {
      final ticket = SupportTicket.fromJson(_ticketJson('escalated'));
      expect(ticket.status, SupportTicketStatus.open);
    });
  });
}
