import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tfn/app.dart';
import 'package:tfn/core/widgets/app_banner.dart';
import 'package:tfn/features/news/models/news_model.dart';
import 'package:tfn/features/news/utils/news_format.dart';
import 'package:tfn/features/news/widgets/news_card.dart';
import 'package:tfn/features/shell/widgets/bottom_nav_bar.dart';
import 'helpers/fake_auth.dart';
import 'helpers/fake_community_chat.dart';
import 'helpers/fake_live_calls.dart';
import 'helpers/fake_news.dart';

Future<void> _openNews(WidgetTester tester) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        ...loggedInAuthOverrides(),
        ...communityChatOverrides(),
        ...newsOverrides(repository: FakeNewsRepository()),
        ...liveCallsOverrides(),
      ],
      child: const TfnApp(),
    ),
  );
  await tester.pumpAndSettle();
  await tester.tap(find.widgetWithText(TfnNavItem, 'News'));
  await tester.pumpAndSettle();
}

void main() {
  group('news helpers', () {
    test('reading time is about 200 words a minute, never below 1', () {
      News story(int words) => News(
            id: 1,
            title: 't',
            content: List.filled(words, 'word').join(' '),
          );
      expect(readMinutes(story(5)), 1);
      expect(readMinutes(story(200)), 1);
      expect(readMinutes(story(201)), 2);
      expect(readMinutes(story(650)), 4);
    });

    test('a missing date reads "Date unavailable"', () {
      expect(newsAge(null), 'Date unavailable');
      expect(newsFullDate(null), 'Date unavailable');
    });
  });

  group('News screens', () {
    testWidgets('every story, including the first, is a plain row',
        (tester) async {
      await _openNews(tester);

      expect(find.byType(NewsCard), findsWidgets);
      // The first story looks like all the others: it is the first row.
      final firstRow = tester.getRect(find.byType(NewsCard).first);
      final secondRow = tester.getRect(find.byType(NewsCard).at(1));
      expect(firstRow.width, secondRow.width);
    });

    testWidgets('a story with no picture shows the default TFN banner',
        (tester) async {
      await _openNews(tester);
      // The fake feed has at least one story without an image.
      expect(find.byType(AppDefaultBanner), findsWidgets);
    });

    testWidgets(
        'the article pager shows the position and moves with its '
        'arrows', (tester) async {
      await _openNews(tester);
      await tester.tap(find.byType(NewsCard).first);
      await tester.pumpAndSettle();

      expect(find.textContaining(RegExp(r'^1 / \d+$')), findsOneWidget);
      // Can't go back from the first story.
      expect(
        tester
            .widget<IconButton>(
                find.widgetWithIcon(IconButton, Icons.chevron_left_rounded))
            .onPressed,
        isNull,
      );

      await tester.tap(find.byTooltip('Next story'));
      await tester.pumpAndSettle();
      expect(find.textContaining(RegExp(r'^2 / \d+$')), findsOneWidget);
    });
  });

  group('NewsCard excerpt', () {
    Future<void> pumpCard(WidgetTester tester, News news) async {
      await tester.pumpWidget(MaterialApp(
        home: Scaffold(body: NewsCard(news: news, onTap: () {})),
      ));
    }

    testWidgets('a short headline is followed by the start of the article',
        (tester) async {
      await pumpCard(
        tester,
        const News(id: 1, title: 'Tata Stock Fall', content: 'Shares slid.'),
      );
      expect(find.text('Shares slid.'), findsOneWidget);
    });

    testWidgets('a three-line headline leaves no room for an excerpt',
        (tester) async {
      await pumpCard(
        tester,
        News(
          id: 2,
          title: List.filled(40, 'Headline').join(' '),
          content: 'Should stay hidden.',
        ),
      );
      expect(find.text('Should stay hidden.'), findsNothing);
    });
  });
}
