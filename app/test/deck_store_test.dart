import 'package:flutter_test/flutter_test.dart';
import 'package:pdf_flashcards/data/deck_store.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

import 'helpers.dart';

void main() {
  setUp(() {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
  });

  test('loads what it saved', () async {
    final store = DeckStore();
    expect(await store.load(), isNull);
    await store.save([makeDeck('Biology', 2)]);
    final decks = await store.load();
    expect(decks!.single.title, 'Biology');
    expect(decks.single.cards, hasLength(2));
  });

  for (final saved in ['[{"title":"Biology","car', '[{"title":"Biology"}]']) {
    test('keeps a copy of decks it cannot read: $saved', () async {
      final prefs = SharedPreferencesAsync();
      await prefs.setString('decks.v1', saved);
      final store = DeckStore();
      await expectLater(store.load(), throwsA(anything));
      await store.save([makeDeck('Chemistry', 1)]);
      expect(await prefs.getString('decks.v1.unreadable'), saved);
      expect((await store.load())!.single.title, 'Chemistry');
    });
  }
}
