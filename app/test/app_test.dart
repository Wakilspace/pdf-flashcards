import 'dart:async';
import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pdf_flashcards/app_state.dart';
import 'package:pdf_flashcards/data/card_api.dart';
import 'package:pdf_flashcards/data/sample_decks.dart';
import 'package:pdf_flashcards/main.dart';
import 'package:pdf_flashcards/models/deck.dart';
import 'package:pdf_flashcards/screens/new_deck_dialog.dart';
import 'package:pdf_flashcards/widgets/flip_card.dart';

import 'helpers.dart';

void main() {
  test('sample decks are complete, and every copy has its own ids', () {
    for (final sample in sampleDecks) {
      final deck = sample.create();
      expect(deck.cards.length, inInclusiveRange(8, 10));
      expect({
        for (final card in deck.cards) card.term,
      }, hasLength(sample.size));
      final ids = {
        for (final copy in [deck, sample.create()]) ...[
          copy.id,
          for (final card in copy.cards) card.id,
        ],
      };
      expect(ids, hasLength(2 * (sample.size + 1)));
    }
  });

  Future<AppState> open(
    WidgetTester tester, {
    Size size = const Size(1100, 800),
  }) async {
    tester.view
      ..physicalSize = size
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final state = AppState(FakeStore([makeDeck('Biology', 3)]));
    await state.load();
    await tester.pumpWidget(FlashcardsApp(state: state));
    await tester.pumpAndSettle();
    return state;
  }

  testWidgets('studies with the keyboard', (tester) async {
    await open(tester);
    expect(find.text('Term 0'), findsOneWidget);

    await tester.sendKeyEvent(LogicalKeyboardKey.space);
    await tester.pumpAndSettle();
    expect(find.text('Definition 0'), findsOneWidget);

    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await tester.sendKeyEvent(LogicalKeyboardKey.keyM);
    await tester.pumpAndSettle();
    expect(find.text('Term 1'), findsOneWidget);
    expect(find.text('2 of 3'), findsOneWidget);
    expect(find.text('1/3 mastered'), findsOneWidget);
  });

  testWidgets('keyboard shortcuts still work after using a button and a tab', (
    tester,
  ) async {
    await open(tester);
    await tester.tap(find.text('Next'));
    await tester.tap(find.text('Card List'));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(TextField));
    await tester.enterText(find.byType(TextField), 'term 2');
    await tester.pumpAndSettle();
    expect(find.text('Term 2'), findsOneWidget);
    expect(find.text('Term 1'), findsNothing);

    await tester.tap(find.text('Study'));
    await tester.pumpAndSettle();
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await tester.pumpAndSettle();
    expect(find.text('3 of 3'), findsOneWidget);
  });

  testWidgets('edits a card', (tester) async {
    await open(tester);
    await tester.tap(find.text('Card List'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Edit card').first);
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Term 0'),
      'Osmosis',
    );
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(find.text('Osmosis'), findsOneWidget);
  });

  testWidgets('fits a small phone on every tab', (tester) async {
    await open(tester, size: const Size(340, 640));
    for (final tab in ['Card List', 'Decks (1)', 'Study']) {
      await tester.tap(find.text(tab));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    }
  });

  for (final (name, size, cardHeight) in const [
    ('an upright iPad', Size(820, 1180), 460.0),
    ('a sideways iPad', Size(1180, 820), 350.0),
    ('an upright phone', Size(390, 844), 350.0),
    ('a sideways phone', Size(844, 390), 350.0),
  ]) {
    testWidgets(
      'fits $name, with touch wording',
      (tester) async {
        await open(tester, size: size);
        expect(tester.getSize(find.byType(FlipCard)).height, cardHeight);
        expect(find.text('Tap to reveal definition'), findsOneWidget);
        expect(find.textContaining('Space'), findsNothing);
        expect(find.text('Toggle Mastery'), findsNothing);

        // A sideways phone has to scroll to see the middle of the card.
        await tester.ensureVisible(find.text('Term 0'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Term 0'));
        await tester.pumpAndSettle();
        expect(find.text('Definition 0'), findsOneWidget);
        expect(find.text('Tap to reveal term'), findsOneWidget);

        // Tablets can have a keyboard.
        await tester.sendKeyEvent(LogicalKeyboardKey.space);
        await tester.pumpAndSettle();
        expect(find.text('Term 0'), findsOneWidget);

        for (final tab in ['Card List', 'Decks (1)', 'Study']) {
          await tester.tap(find.text(tab));
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
        }
      },
      variant: const TargetPlatformVariant({
        TargetPlatform.iOS,
        TargetPlatform.android,
      }),
    );
  }

  testWidgets(
    'keeps the keyboard hints and card size on a tall desktop window',
    (tester) async {
      await open(tester, size: const Size(1400, 1000));
      expect(tester.getSize(find.byType(FlipCard)).height, 350);
      expect(find.text('Space / Click to Flip'), findsOneWidget);
      expect(find.text('Toggle Mastery'), findsOneWidget);
    },
    variant: TargetPlatformVariant.desktop(),
  );

  testWidgets('keeps clear of the notch and home bar', (tester) async {
    tester.view.padding = const FakeViewPadding(top: 59, bottom: 34);
    await open(tester, size: const Size(390, 844));
    expect(tester.getTopLeft(find.text('New')).dy, greaterThanOrEqualTo(59));
    expect(
      tester.getBottomLeft(find.text('Card List')).dy,
      lessThanOrEqualTo(844 - 34),
    );
  });

  testWidgets('copes with large text', (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 1.6;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await open(tester);
    expect(tester.takeException(), isNull);
  });

  testWidgets('adds a sample deck, even twice, and studies it', (tester) async {
    final state = await open(tester, size: const Size(390, 844));
    for (var copies = 1; copies <= 2; copies++) {
      await tester.tap(find.text('New'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Offline'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      // The deck picker behind the dialog can show the same title.
      await tester.tap(
        find.descendant(
          of: find.byType(NewDeckDialog),
          matching: find.text('How the Web Works'),
        ),
      );
      await tester.pumpAndSettle();
      expect(state.decks, hasLength(1 + copies));
      expect(find.text('Browser'), findsOneWidget);
    }
    state.setMastered(state.card!.id, true);
    expect(state.decks[0].masteredCount, 1);
    expect(state.decks[1].masteredCount, 0);
  });

  group('new deck dialog', () {
    Future<List<Deck?>> openDialog(
      WidgetTester tester,
      MockClientHandler server, {
      bool send = true,
      FakeSettings? settings,
    }) async {
      final results = <Deck?>[];
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => TextButton(
              onPressed: () async => results.add(
                await showDialog<Deck>(
                  context: context,
                  builder: (_) => NewDeckDialog(
                    api: CardApi(client: MockClient(server)),
                    settings: settings ?? FakeSettings(),
                  ),
                ),
              ),
              child: const Text('open'),
            ),
          ),
        ),
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      if (!send) return results;
      await tester.tap(find.text('Paste notes'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'Énergie');
      await tester.pumpAndSettle();
      await tester.tap(find.text('Make flashcards'));
      await tester.pumpAndSettle();
      return results;
    }

    testWidgets('returns the deck the server made', (tester) async {
      final results = await openDialog(tester, (request) async {
        expect(request.url.path, '/api/generate');
        expect(request.url.queryParameters['count'], '10');
        expect(jsonDecode(request.body), {'notes': 'Énergie'});
        return http.Response.bytes(
          utf8.encode(
            jsonEncode({
              'title': 'Énergie',
              'cards': [
                {'term': 'ATP', 'definition': 'Énergie', 'difficulty': 'hard'},
              ],
            }),
          ),
          200,
        );
      });
      expect(results.single?.title, 'Énergie');
      expect(results.single?.cards.single.difficulty, Difficulty.hard);
    });

    testWidgets('cancelling as the deck arrives leaves the home screen open', (
      tester,
    ) async {
      final reply = Completer<http.Response>();
      final results = await openDialog(
        tester,
        (_) => reply.future,
        send: false,
      );
      await tester.tap(find.text('Paste notes'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'Notes');
      await tester.pumpAndSettle();
      await tester.tap(find.text('Make flashcards'));
      await tester.pump();

      await tester.tap(find.text('Cancel'));
      await tester.pump(const Duration(milliseconds: 20));
      expect(find.byType(NewDeckDialog), findsOneWidget);
      reply.complete(http.Response('{"title":"Late","cards":[]}', 200));
      await tester.pumpAndSettle();

      expect(find.byType(NewDeckDialog), findsNothing);
      expect(find.text('open'), findsOneWidget);
      expect(results, [null]);
    });

    testWidgets("shows the server's message and stays open", (tester) async {
      final results = await openDialog(
        tester,
        (_) async =>
            http.Response('{"error":"Please paste a little more text."}', 400),
      );
      expect(find.text('Please paste a little more text.'), findsOneWidget);
      expect(find.text('Use offline instead'), findsNothing);
      expect(results, isEmpty);
    });

    testWidgets('adds a sample deck without sending anything', (tester) async {
      var requests = 0;
      final results = await openDialog(tester, (_) async {
        requests++;
        return http.Response('', 500);
      }, send: false);
      await tester.tap(find.text('Offline'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Supply & Demand'));
      await tester.pumpAndSettle();
      expect(results.single?.title, 'Supply & Demand');
      expect(results.single?.cards, hasLength(8));
      expect(requests, 0);
    });

    final failures = <String, MockClientHandler>{
      'the free limit is reached': (_) async =>
          http.Response('{"error":"Problem"}', 429),
      'the AI is busy': (_) async => http.Response('{"error":"Problem"}', 502),
      'there is no connection': (_) async =>
          throw http.ClientException('Problem'),
    };
    for (final MapEntry(key: reason, value: server) in failures.entries) {
      testWidgets('offers offline, keeping the notes, when $reason', (
        tester,
      ) async {
        final results = await openDialog(tester, server);
        expect(
          find.textContaining(RegExp("Problem|Can't reach")),
          findsOneWidget,
        );
        expect(results, isEmpty);
        await tester.tap(find.text('Use offline instead'));
        await tester.pumpAndSettle();
        // The notes are still there.
        expect(find.text('Énergie'), findsOneWidget);
        await tester.tap(find.text('Sample decks'));
        await tester.pumpAndSettle();
        await tester.ensureVisible(find.text('The Solar System'));
        await tester.tap(find.text('The Solar System'));
        await tester.pumpAndSettle();
        expect(results.single?.title, 'The Solar System');
      });
    }

    Future<http.Response> lockedServer(http.Request request) async {
      final code = request.headers['X-Access-Code'];
      return code == 'GOOD-CODE'
          ? http.Response('{"title":"Made","cards":[]}', 200)
          : http.Response(
              '{"error":"${code == null ? 'Needs a code' : 'Wrong code'}"}',
              401,
            );
    }

    testWidgets('makes cards from notes offline, and remembers the choice', (
      tester,
    ) async {
      var requests = 0;
      Future<http.Response> server(http.Request _) async {
        requests++;
        return http.Response('', 500);
      }

      final settings = FakeSettings();
      final results = await openDialog(
        tester,
        server,
        send: false,
        settings: settings,
      );
      await tester.tap(find.text('Offline'));
      await tester.pumpAndSettle();
      expect(settings.offline, isTrue);
      expect(find.textContaining('PDFs need Online'), findsOneWidget);
      await tester.tap(find.text('Paste notes'));
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField), 'See you on Friday!');
      await tester.pumpAndSettle();
      await tester.tap(find.text('Make flashcards'));
      await tester.pumpAndSettle();
      expect(find.textContaining('No clear definitions'), findsOneWidget);
      expect(results, isEmpty);

      await tester.enterText(
        find.byType(TextField),
        'Osmosis: the movement of water through a membrane',
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Make flashcards'));
      await tester.pumpAndSettle();
      expect(results.single?.cards.single.term, 'Osmosis');
      expect(requests, 0);
    });

    testWidgets('opens on the remembered choice', (tester) async {
      await openDialog(
        tester,
        (_) async => http.Response('', 500),
        send: false,
        settings: FakeSettings(offline: true),
      );
      expect(find.text('How the Web Works'), findsOneWidget);
      expect(find.text('Upload PDF'), findsNothing);
    });

    for (final size in const [
      Size(340, 640),
      Size(844, 390),
      Size(820, 1180),
      Size(1400, 900),
    ]) {
      testWidgets('fits ${size.width} x ${size.height}', (tester) async {
        tester.view
          ..physicalSize = size
          ..devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        await openDialog(
          tester,
          (_) async => http.Response('', 500),
          send: false,
        );
        for (final choice in ['Paste notes', 'Offline', 'Sample decks']) {
          await tester.ensureVisible(find.text(choice));
          await tester.tap(find.text(choice));
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
        }
      });
    }

    testWidgets('asks for an access code only when needed, and remembers it', (
      tester,
    ) async {
      final settings = FakeSettings();
      final field = find.widgetWithText(TextField, 'Access code');
      final results = await openDialog(
        tester,
        lockedServer,
        settings: settings,
      );
      expect(find.text('Needs a code'), findsOneWidget);
      expect(find.text('Use offline instead'), findsOneWidget);

      Future<void> submit(String code) async {
        await tester.ensureVisible(field);
        await tester.enterText(field, code);
        await tester.pumpAndSettle();
        await tester.tap(find.text('Make flashcards'));
        await tester.pumpAndSettle();
      }

      await submit('BAD');
      expect(find.text('Wrong code'), findsOneWidget);
      expect(settings.code, isEmpty);
      await submit(' GOOD-CODE ');
      expect(results.single?.title, 'Made');
      expect(settings.code, 'GOOD-CODE');
    });

    testWidgets('uses a remembered access code without asking', (tester) async {
      final results = await openDialog(
        tester,
        lockedServer,
        settings: FakeSettings(code: 'GOOD-CODE'),
      );
      expect(results.single?.title, 'Made');
    });

    testWidgets('copes with a reply that is not JSON', (tester) async {
      await openDialog(tester, (_) async => http.Response('<html>', 504));
      expect(find.textContaining('had a problem'), findsOneWidget);
    });
  });
}
