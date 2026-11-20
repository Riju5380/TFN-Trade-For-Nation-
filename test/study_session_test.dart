import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tfn/features/streak/models/study_data.dart';
import 'package:tfn/features/streak/providers/study_provider.dart';
import 'package:tfn/features/streak/study_logic.dart';
import 'package:tfn/features/streak/study_session.dart';
import 'helpers/fake_study.dart';

/// A stand-in for a lesson screen: starts a [StudySession] when built and
/// closes it in `dispose`, exactly like the video player and document viewer.
class _FakeLessonScreen extends ConsumerStatefulWidget {
  final DateTime Function() clock;

  const _FakeLessonScreen({required this.clock});

  @override
  ConsumerState<_FakeLessonScreen> createState() => _FakeLessonScreenState();
}

class _FakeLessonScreenState extends ConsumerState<_FakeLessonScreen> {
  late final StudySession _session;

  @override
  void initState() {
    super.initState();
    _session =
        StudySession(ref.read(studyProvider.notifier), clock: widget.clock)
          ..setActive(true);
  }

  @override
  void dispose() {
    // Must not throw even though a widget elsewhere watches the study state.
    _session.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => const Text('lesson open');
}

/// Regression test: closing a lesson screen that still had unsaved study time
/// used to throw while Flutter was unmounting it, which aborted the rest of
/// the screen's `dispose` (the video player was never released and kept
/// playing). The time must now be recorded safely, after teardown.
void main() {
  testWidgets('closing a lesson saves its study time without throwing',
      (tester) async {
    final storage = FakeStudyStorage();
    final fixedNow = DateTime(2026, 11, 18, 15, 0);
    var now = fixedNow;

    final show = ValueNotifier<bool>(true);
    addTearDown(show.dispose);

    await tester.pumpWidget(ProviderScope(
      overrides: studyOverrides(storage: storage, now: fixedNow),
      child: MaterialApp(
        home: Consumer(
          builder: (context, ref, _) {
            // A listener on the study state, like Home's streak card: this is
            // what makes a state change during unmount blow up.
            final minutes = ref.watch(studySummaryProvider).weeklySeconds;
            return ValueListenableBuilder<bool>(
              valueListenable: show,
              builder: (context, visible, _) => Column(
                children: [
                  Text('seconds: $minutes'),
                  if (visible) _FakeLessonScreen(clock: () => now),
                ],
              ),
            );
          },
        ),
      ),
    ));
    await tester.pump();

    // The learner studies for 42 seconds, then closes the lesson.
    now = fixedNow.add(const Duration(seconds: 42));
    show.value = false;
    await tester.pump();

    expect(tester.takeException(), isNull);
    // The time was recorded once teardown finished.
    await tester.pump();
    expect(find.text('seconds: 42'), findsOneWidget);
    expect(storage.data.secondsByDay[dayKey(fixedNow)], 42);
  });

  test('saved positions are stored and cleared through the notifier', () {
    final notifier = StudyNotifier(FakeStudyStorage(), () => DateTime(2026));
    notifier.savePosition(StudyData.videoKey(7), 95);
    expect(notifier.positionFor(StudyData.videoKey(7)), 95);
    notifier.savePosition(StudyData.videoKey(7), 0);
    expect(notifier.positionFor(StudyData.videoKey(7)), 0);
    notifier.dispose();
  });
}
