import 'dart:convert';

import 'package:pdf_flashcards/data/deck_store.dart';
import 'package:pdf_flashcards/data/dialog_settings.dart';
import 'package:pdf_flashcards/models/deck.dart';

/// Saves through JSON, like the real store, but in memory.
class FakeStore implements DeckStore {
  FakeStore(List<Deck>? decks) : _json = decks == null ? null : _encode(decks);

  String? _json;

  static String _encode(List<Deck> decks) =>
      jsonEncode([for (final deck in decks) deck.toJson()]);

  @override
  Future<List<Deck>?> load() async => _json == null
      ? null
      : [for (final deck in jsonDecode(_json!) as List) Deck.fromJson(deck)];

  @override
  Future<void> save(List<Deck> decks) async => _json = _encode(decks);
}

class FakeSettings implements DialogSettings {
  FakeSettings({this.code = '', this.offline = false});

  String code;
  bool offline;

  @override
  Future<({String code, bool offline})> load() async =>
      (code: code, offline: offline);

  @override
  Future<void> saveCode(String value) async => code = value;

  @override
  Future<void> saveOffline(bool value) async => offline = value;
}

Deck makeDeck(String title, int cards) => Deck(
  id: newId(),
  title: title,
  cards: [
    for (var i = 0; i < cards; i++)
      Flashcard(id: newId(), term: 'Term $i', definition: 'Definition $i'),
  ],
);
