import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tfn/features/courses/models/study_activity_model.dart';
import 'package:tfn/features/courses/providers/study_activity_provider.dart';
import 'package:tfn/features/courses/utils/study_time_ticker.dart';
import 'package:tfn/features/home/providers/weekly_goal_provider.dart';
import 'helpers/fake_study_storage.dart';

void main() {
  testWidgets('counts time while studying, and only while the app is in front',
      (tester) async {
    final activity = StudyActivityNotifier(FakeStudyStorage());
    var studying = true;
    final ticker = StudyTimeTicker(
      activity: activity,
      isStudying: () => studying,
      interval: const Duration(seconds: 5),
    )..start();
    int today() => activity.state.secondsOn(DateTime.now());

    // 10 seconds of studying = two ticks.
    await tester.pump(const Duration(seconds: 10));
    expect(today(), 10);

    // Not studying (e.g. the document has not loaded): nothing is added.
    studying = false;
    await tester.pump(const Duration(seconds: 10));
    expect(today(), 10);

    // Studying again, but the app is in the background: still nothing.
    studying = true;
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await tester.pump(const Duration(seconds: 10));
    expect(today(), 10);

    // Back in front: counting resumes.
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump(const Duration(seconds: 5));
    expect(today(), 15);

    await ticker.stop();
    await tester.pump(const Duration(seconds: 10));
    expect(today(), 15, reason: 'stopped tickers add nothing');
  });

  test('a minute of document time is enough for the streak', () {
    final activity = StudyActivityNotifier(FakeStudyStorage());
    for (var i = 0; i < 12; i++) {
      activity.addSeconds(5); // 12 ticks of 5s = 60s
    }
    expect(activity.state.streak(DateTime.now()), 1);
    expect(activity.state.secondsOn(DateTime.now()),
        StudyActivity.streakThresholdSeconds);
  });

  test('the weekly goal can be set as high as 10 hours', () {
    expect(weeklyGoalChoices.first, 60);
    expect(weeklyGoalChoices.last, 600);
    expect(formatMinutes(weeklyGoalChoices.last), '10h');
    expect(weeklyGoalChoices, equals([...weeklyGoalChoices]..sort()));
  });
}
