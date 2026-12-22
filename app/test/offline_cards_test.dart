import 'package:flutter_test/flutter_test.dart';
import 'package:pdf_flashcards/data/offline_cards.dart';

void main() {
  Map<String, String> make(String notes, {int count = 20}) => {
    for (final card in cardsFromNotes(notes, count)) card.term: card.definition,
  };

  test('reads "term: definition" and "term - definition" lines', () {
    expect(
      make('''
Osmosis: the movement of water through a membrane
- Diffusion - particles spreading out from high to low concentration
2) Active transport – moving particles using energy from the cell.
'''),
      {
        'Osmosis': 'The movement of water through a membrane.',
        'Diffusion': 'Particles spreading out from high to low concentration.',
        'Active transport': 'Moving particles using energy from the cell.',
      },
    );
  });

  test('reads sentences that define something', () {
    expect(
      make(
        'The mitochondrion is the organelle that releases energy. '
        'Enzymes are proteins that speed up reactions. '
        'Photosynthesis refers to making glucose with light. '
        'Aerobic means using oxygen from air.',
      ),
      {
        'Mitochondrion': 'The organelle that releases energy.',
        'Enzymes': 'Proteins that speed up reactions.',
        'Photosynthesis': 'Making glucose with light.',
        'Aerobic': 'Using oxygen from air.',
      },
    );
  });

  test('joins lines that a PDF broke mid-sentence', () {
    expect(make('Inflation is the rate at which\nprices rise over\ntime.'), {
      'Inflation': 'The rate at which prices rise over time.',
    });
  });

  test('keeps separate lines apart', () {
    expect(
      make(
        'Osmosis: the movement of water through a membrane\n'
        'Enzymes are proteins that speed up reactions\n'
        'Habitat is the place where a species lives\n'
        'Lesson ends here',
      ),
      {
        'Osmosis': 'The movement of water through a membrane.',
        'Enzymes': 'Proteins that speed up reactions.',
        'Habitat': 'The place where a species lives.',
      },
    );
  });

  test('joins a wrapped line that goes on with a name', () {
    expect(make('Paris: the capital city of\nFrance'), {
      'Paris': 'The capital city of France.',
    });
    expect(
      make(
        'Washington is the capital city and the seat of government of the United\n'
        'States of America.',
      ),
      {
        'Washington': 'The capital city and the seat of government of the United States of America.',
      },
    );
  });

  test('makes no cards from unclear text', () {
    for (final text in [
      '',
      'See you on Friday!',
      'It is the process that makes energy.',
      'This means the cell loses all water.',
      'The test is on Friday at noon.',
      'Mitochondria are found in most cells.',
      'Biology is an important subject to learn.',
      'What is the powerhouse of the cell?',
      'Note: bring a pencil to class',
      'Example: 3 + 4 equals 7 always',
      'The lesson starts at 10:30 in room 4',
      'Read https://example.com before the lesson',
      'A whale is not a fish at all.',
      'A cell wall is a wall around a cell wall.',
      'Osmosis: water',
      'Heat that is lost is the waste of the system.',
    ]) {
      expect(make(text), isEmpty, reason: text);
    }
  });

  test('keeps the first of each term, up to the count', () {
    final notes = [
      'Ion: an atom with a charge',
      'ion: something else completely different',
      for (var i = 0; i < 10; i++) 'Term $i: the meaning of number $i',
    ].join('\n');
    expect(make(notes)['Ion'], 'An atom with a charge.');
    expect(make(notes), hasLength(11));
    expect(make(notes, count: 5).keys.last, 'Term 3');
  });

  test('copes with long and odd input', () {
    expect(make('word ' * 20000), isEmpty);
    expect(make('is is is : - : - are are'), isEmpty);
    expect(make('Énergie: la capacité de fournir un travail'), {
      'Énergie': 'La capacité de fournir un travail.',
    });
  });

  test('skips a definition only if it has the term as a whole word', () {
    expect(
      make('''
Ion: a charged atom, often found in a solution
Enzyme: one of the enzymes that speed up reactions
Cell: the smallest cell in the body
'''),
      {'Ion': 'A charged atom, often found in a solution.'},
    );
  });
}
