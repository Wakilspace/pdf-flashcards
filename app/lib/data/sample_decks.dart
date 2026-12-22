import '../models/deck.dart';

typedef _Card = (String term, String definition, Difficulty difficulty);

/// A ready-made deck. These ship inside the app, so they need no AI and no
/// internet connection.
class SampleDeck {
  const SampleDeck(this.title, this.subject, this._cards);

  final String title;
  final String subject;
  final List<_Card> _cards;

  int get size => _cards.length;

  /// A new copy with its own ids, so the same sample can be added twice.
  Deck create({int mastered = 0}) => Deck(
    id: newId(),
    title: title,
    cards: [
      for (final (i, (term, definition, difficulty)) in _cards.indexed)
        Flashcard(
          id: newId(),
          term: term,
          definition: definition,
          difficulty: difficulty,
          mastered: i < mastered,
        ),
    ],
  );
}

/// Shown on first launch, partly learned, so every screen has something in it.
Deck firstDeck() => sampleDecks.first.create(mastered: 2);

const sampleDecks = [
  SampleDeck('Cellular Energy & Respiration', 'Biology', [
    (
      'Cellular Respiration',
      'The process cells use to break down glucose with oxygen, releasing energy that is stored as ATP.',
      Difficulty.easy,
    ),
    (
      'ATP',
      'The molecule that carries energy around the cell. It releases energy when its last phosphate group breaks off.',
      Difficulty.easy,
    ),
    (
      'Mitochondrion',
      'The organelle where most of the energy from food is turned into a form the cell can use.',
      Difficulty.easy,
    ),
    (
      'Glycolysis',
      'The first stage of glucose breakdown. It happens in the cytoplasm, needs no oxygen, and makes two pyruvate and a net gain of two ATP.',
      Difficulty.medium,
    ),
    (
      'Krebs Cycle',
      'A loop of reactions in the mitochondrial matrix that releases carbon dioxide and loads up NADH and FADH₂.',
      Difficulty.hard,
    ),
    (
      'Electron Transport Chain',
      'A series of proteins in the inner mitochondrial membrane that pass electrons along and pump hydrogen ions across it.',
      Difficulty.hard,
    ),
    (
      'Anaerobic Respiration',
      'Releasing energy from glucose without oxygen. It is quicker but yields far less ATP.',
      Difficulty.medium,
    ),
    (
      'ATP Synthase',
      'The enzyme that uses hydrogen ions flowing back across the membrane to join ADP and phosphate.',
      Difficulty.hard,
    ),
  ]),
  SampleDeck('How the Web Works', 'Computing', [
    (
      'Browser',
      'A program that requests web pages and turns the code it gets back into something you can see and use.',
      Difficulty.easy,
    ),
    (
      'Server',
      'A computer or program that waits for requests from other programs and sends back responses.',
      Difficulty.easy,
    ),
    (
      'IP Address',
      'A number that identifies a device on a network, so data can be sent to it.',
      Difficulty.easy,
    ),
    (
      'DNS',
      'The system that looks up a name such as example.com and returns the numeric address to connect to.',
      Difficulty.medium,
    ),
    (
      'HTTP',
      'The set of rules browsers and servers follow to exchange requests and responses.',
      Difficulty.medium,
    ),
    (
      'HTTPS',
      'The encrypted form of web traffic. It uses TLS, so others on the network cannot read or change the data.',
      Difficulty.medium,
    ),
    (
      'API',
      'An agreed way for one program to ask another for data or actions, without knowing how it works inside.',
      Difficulty.medium,
    ),
    (
      'Status Code',
      'A three-digit number that says how a request went, such as 200 for success or 404 for not found.',
      Difficulty.easy,
    ),
    (
      'Cache',
      'A stored copy of data kept close by, so it can be reused without fetching it again.',
      Difficulty.hard,
    ),
  ]),
  SampleDeck('Supply & Demand', 'Economics', [
    (
      'Demand',
      'How much of a product buyers are willing and able to buy at each price.',
      Difficulty.easy,
    ),
    (
      'Supply',
      'How much of a product sellers are willing and able to sell at each price.',
      Difficulty.easy,
    ),
    (
      'Law of Demand',
      'When the price of something rises, people buy less of it, if nothing else changes.',
      Difficulty.easy,
    ),
    (
      'Equilibrium Price',
      'The price at which the amount buyers want equals the amount sellers offer.',
      Difficulty.medium,
    ),
    (
      'Shortage',
      'What happens when a price is held too low and buyers want more than sellers offer.',
      Difficulty.medium,
    ),
    (
      'Surplus',
      'What happens when a price is held too high and sellers offer more than buyers want.',
      Difficulty.medium,
    ),
    (
      'Substitutes',
      'Products that can replace each other, such as tea and coffee. When one gets dearer, people buy more of the other.',
      Difficulty.medium,
    ),
    (
      'Price Elasticity',
      'A measure of how strongly the amount bought or sold responds to a change in price.',
      Difficulty.hard,
    ),
  ]),
  SampleDeck('The Solar System', 'Astronomy', [
    (
      'The Sun',
      'The star at the centre of our planetary system. It holds more than 99% of the system’s mass.',
      Difficulty.easy,
    ),
    (
      'Mercury',
      'The smallest planet and the closest to the Sun, which it circles in about 88 days.',
      Difficulty.easy,
    ),
    (
      'Venus',
      'The hottest planet, because its thick carbon dioxide atmosphere traps heat.',
      Difficulty.medium,
    ),
    (
      'Mars',
      'The fourth planet from the Sun. Iron oxide, or rust, in its soil gives it a red colour.',
      Difficulty.easy,
    ),
    (
      'Asteroid Belt',
      'The region between the orbits of Mars and Jupiter where many rocky bodies circle the Sun.',
      Difficulty.medium,
    ),
    (
      'Jupiter',
      'The largest planet, a gas giant whose Great Red Spot is a long-lasting storm.',
      Difficulty.easy,
    ),
    (
      'Dwarf Planet',
      'A round body that orbits the Sun but has not cleared its orbit of other objects, such as Pluto.',
      Difficulty.hard,
    ),
    (
      'Astronomical Unit',
      'The average distance between Earth and the Sun, about 150 million kilometres.',
      Difficulty.hard,
    ),
  ]),
];
