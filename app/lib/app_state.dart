import 'dart:math';

import 'package:flutter/foundation.dart';

import 'data/deck_store.dart';
import 'data/sample_decks.dart';
import 'models/deck.dart';

/// Everything the screens show: the decks, and where you are in the open one.
class AppState extends ChangeNotifier {
  AppState(this._store, {Random? random}) : _random = random ?? Random();

  final DeckStore _store;
  final Random _random;

  List<Deck> _decks = [];
  String? _deckId;

  /// Card ids in study order, which changes when shuffled.
  List<String> _order = [];
  int _index = 0;
  bool _reviewOnly = false;
  bool _flipped = false;
  bool _shuffled = false;
  bool _loaded = false;

  bool get loaded => _loaded;
  List<Deck> get decks => List.unmodifiable(_decks);
  Deck? get deck => _decks.where((deck) => deck.id == _deckId).firstOrNull;
  bool get reviewOnly => _reviewOnly;
  bool get flipped => _flipped;
  bool get shuffled => _shuffled;
  int get index => _index;

  /// The cards being studied, in order, after the "Needs Review" filter.
  List<Flashcard> get studyCards {
    final byId = {
      for (final card in deck?.cards ?? <Flashcard>[]) card.id: card,
    };
    return [
      for (final id in _order)
        if (byId[id] case final card? when !_reviewOnly || !card.mastered) card,
    ];
  }

  Flashcard? get card => studyCards.elementAtOrNull(_index);
  bool get hasPrevious => _index > 0;
  bool get hasNext => _index < studyCards.length - 1;

  Future<void> load() async {
    try {
      _decks = await _store.load() ?? [firstDeck()];
    } catch (error) {
      debugPrint('Could not read saved decks: $error');
      _decks = [firstDeck()];
    }
    _loaded = true;
    _open(_decks.firstOrNull?.id);
  }

  // Studying

  void flip() {
    if (card == null) return;
    _flipped = !_flipped;
    notifyListeners();
  }

  void next() => _goTo(_index + 1);
  void previous() => _goTo(_index - 1);

  void _goTo(int index) {
    if (index < 0 || index >= studyCards.length) return;
    _index = index;
    _flipped = false;
    notifyListeners();
  }

  void setReviewOnly(bool value) {
    _reviewOnly = value;
    _restart();
  }

  void toggleShuffle() {
    _shuffled = !_shuffled;
    _order = [for (final card in deck?.cards ?? <Flashcard>[]) card.id];
    if (_shuffled) _order.shuffle(_random);
    _restart();
  }

  void _restart() {
    _index = 0;
    _flipped = false;
    notifyListeners();
  }

  void toggleMastered() {
    if (card case final card?) setMastered(card.id, !card.mastered);
  }

  void setMastered(String cardId, bool mastered) => _editCards(
    (cards) => [
      for (final card in cards)
        card.id == cardId ? card.copyWith(mastered: mastered) : card,
    ],
  );

  // Editing cards in the open deck

  void addCard(String term, String definition) {
    final card = Flashcard(id: newId(), term: term, definition: definition);
    _order.add(card.id);
    _editCards((cards) => [...cards, card]);
  }

  void editCard(String cardId, String term, String definition) => _editCards(
    (cards) => [
      for (final card in cards)
        card.id == cardId
            ? card.copyWith(term: term, definition: definition)
            : card,
    ],
  );

  void deleteCard(String cardId) =>
      _editCards((cards) => [...cards.where((card) => card.id != cardId)]);

  void _editCards(List<Flashcard> Function(List<Flashcard>) edit) {
    final before = card?.id;
    _decks = [
      for (final deck in _decks)
        deck.id == _deckId ? deck.copyWith(cards: edit(deck.cards)) : deck,
    ];
    // Stay on the same card. If it left the list, the next one takes its place.
    final cards = studyCards;
    final kept = cards.indexWhere((card) => card.id == before);
    _index = kept >= 0 ? kept : min(_index, max(0, cards.length - 1));
    if (kept < 0) _flipped = false;
    _saveAndNotify();
  }

  // Decks

  void openDeck(String deckId) => _open(deckId);

  void addDeck(Deck deck) {
    _decks = [deck, ..._decks];
    _open(deck.id);
    _save();
  }

  void renameDeck(String deckId, String title) {
    _decks = [
      for (final deck in _decks)
        deck.id == deckId ? deck.copyWith(title: title) : deck,
    ];
    _saveAndNotify();
  }

  void deleteDeck(String deckId) {
    _decks = [..._decks.where((deck) => deck.id != deckId)];
    if (_deckId == deckId) _open(_decks.firstOrNull?.id);
    _saveAndNotify();
  }

  void _open(String? deckId) {
    _deckId = deckId;
    _order = [for (final card in deck?.cards ?? <Flashcard>[]) card.id];
    _reviewOnly = false;
    _shuffled = false;
    _restart();
  }

  void _saveAndNotify() {
    notifyListeners();
    _save();
  }

  Future<void> _save() async {
    try {
      await _store.save(_decks);
    } catch (error) {
      debugPrint('Could not save decks: $error');
    }
  }
}
