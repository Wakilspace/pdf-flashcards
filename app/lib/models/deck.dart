enum Difficulty {
  easy,
  medium,
  hard;

  static Difficulty parse(Object? value) =>
      values.asNameMap()[value] ?? Difficulty.medium;
}

class Flashcard {
  const Flashcard({
    required this.id,
    required this.term,
    required this.definition,
    this.difficulty = Difficulty.medium,
    this.mastered = false,
  });

  factory Flashcard.fromJson(Map<String, dynamic> json) => Flashcard(
    id: json['id'] as String? ?? newId(),
    term: json['term'] as String,
    definition: json['definition'] as String,
    difficulty: Difficulty.parse(json['difficulty']),
    mastered: json['mastered'] as bool? ?? false,
  );

  final String id;
  final String term;
  final String definition;
  final Difficulty difficulty;
  final bool mastered;

  Flashcard copyWith({String? term, String? definition, bool? mastered}) =>
      Flashcard(
        id: id,
        term: term ?? this.term,
        definition: definition ?? this.definition,
        difficulty: difficulty,
        mastered: mastered ?? this.mastered,
      );

  Map<String, dynamic> toJson() => {
    'id': id,
    'term': term,
    'definition': definition,
    'difficulty': difficulty.name,
    'mastered': mastered,
  };
}

class Deck {
  const Deck({required this.id, required this.title, required this.cards});

  /// Reads a saved deck, or a new one from the server (which has no ids).
  factory Deck.fromJson(Map<String, dynamic> json) => Deck(
    id: json['id'] as String? ?? newId(),
    title: json['title'] as String,
    cards: [
      for (final card in json['cards'] as List)
        Flashcard.fromJson(card as Map<String, dynamic>),
    ],
  );

  final String id;
  final String title;
  final List<Flashcard> cards;

  int get masteredCount => cards.where((card) => card.mastered).length;
  int get reviewCount => cards.length - masteredCount;

  Deck copyWith({String? title, List<Flashcard>? cards}) =>
      Deck(id: id, title: title ?? this.title, cards: cards ?? this.cards);

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'cards': [for (final card in cards) card.toJson()],
  };
}

int _counter = 0;

/// Unique on this device, which is all that locally saved decks need.
String newId() => '${DateTime.now().microsecondsSinceEpoch}-${_counter++}';
