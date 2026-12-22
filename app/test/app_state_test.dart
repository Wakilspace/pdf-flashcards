import 'package:flutter_test/flutter_test.dart';
import 'package:pdf_flashcards/app_state.dart';

import 'helpers.dart';

void main() {
  late FakeStore store;
  late AppState state;

  setUp(() async {
    store = FakeStore([makeDeck('Biology', 4), makeDeck('Physics', 2)]);
    state = AppState(store);
    await state.load();
  });

  test(
    'starts with a sample deck, but respects having deleted every deck',
    () async {
      final first = AppState(FakeStore(null));
      await first.load();
      expect(first.deck?.cards, hasLength(8));

      final emptied = AppState(FakeStore([]));
      await emptied.load();
      expect(emptied.deck, isNull);
    },
  );

  test('moves within the deck and shows the front of each new card', () {
    state.previous();
    expect(state.index, 0);
    state.flip();
    state.next();
    expect((state.index, state.flipped), (1, false));
    for (var i = 0; i < 9; i++) {
      state.next();
    }
    expect(state.index, 3);
    expect(state.hasNext, isFalse);
  });

  test('mastering a card under review moves on to the next one', () {
    state.setReviewOnly(true);
    state.next();
    state.toggleMastered();
    expect(state.card?.term, 'Term 2');
    expect(state.studyCards, hasLength(3));
    state.next();
    state.toggleMastered();
    expect(state.card?.term, 'Term 2');
    state.toggleMastered();
    state.toggleMastered();
    expect(state.card, isNull);
  });

  test('mastering a card in the full deck stays on it, flipped or not', () {
    state.next();
    state.flip();
    state.toggleMastered();
    expect(state.card?.term, 'Term 1');
    expect((state.card?.mastered, state.flipped), (true, true));
  });

  test('shuffle keeps every card, and turning it off restores the order', () {
    final before = [for (final card in state.studyCards) card.id];
    state.toggleShuffle();
    expect([for (final c in state.studyCards) c.id], unorderedEquals(before));
    state.toggleShuffle();
    expect([for (final c in state.studyCards) c.id], before);
  });

  test('deleting the last card steps back, and added cards can be studied', () {
    state
      ..next()
      ..next()
      ..next();
    state.deleteCard(state.card!.id);
    expect(state.card?.term, 'Term 2');
    state.addCard('New', 'Card');
    state.next();
    expect(state.card?.term, 'New');
  });

  test('deck changes are saved and survive a restart', () async {
    state.toggleMastered();
    state.renameDeck(state.deck!.id, 'Cells');
    state.deleteDeck(state.decks.last.id);

    final reopened = AppState(store);
    await reopened.load();
    expect(reopened.decks.single.title, 'Cells');
    expect(reopened.card?.mastered, isTrue);
  });

  test('deleting the open deck opens another', () {
    state.deleteDeck(state.deck!.id);
    expect(state.deck?.title, 'Physics');
    expect(state.card, isNotNull);
  });
}
