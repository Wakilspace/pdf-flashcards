import '../models/deck.dart';

/// Makes cards from notes on the device, with no AI and no connection.
///
/// It finds definitions that are already written as one, and copies them word
/// for word. Anything unclear is skipped, because a missing card is better than
/// a wrong one. It understands:
///
///   Osmosis: the movement of water through a membrane
///   Osmosis - the movement of water through a membrane
///   Osmosis is the movement of water through a membrane.
///   Enzymes are proteins that speed up reactions.
///   "means" and "refers to" work the same way as "is".
List<Flashcard> cardsFromNotes(String notes, int count) {
  final cards = <String, Flashcard>{};

  void add((String, String)? found) {
    if (found case (final term, final definition)) {
      cards.putIfAbsent(
        term.toLowerCase(),
        () => Flashcard(id: newId(), term: term, definition: definition),
      );
    }
  }

  for (final block in _blocks(notes)) {
    final fromLine = _fromLine(block);
    if (fromLine != null) {
      add(fromLine);
    } else {
      block.split(_sentenceEnd).map(_fromSentence).forEach(add);
    }
  }
  return cards.values.take(count).toList();
}

final _bullet = RegExp(r'^(?:[-*•–—]|\d{1,3}[.)])\s+');
final _sentenceEnd = RegExp(r'(?<=[.!?])\s+(?=\p{Lu})', unicode: true);
final _line = RegExp(r'^([^:]+?)(?::\s+|\s+[-–—]\s+)(.+)$');
final _sentence = RegExp(
  r'^(?:(?:The|An?)\s+)?(.+?)\s+(is|are|means?|refers?\s+to)\s+(.+)$',
);

/// Splits notes into separate thoughts. Text copied from a PDF breaks lines
/// mid-sentence, so those lines are joined again.
Iterable<String> _blocks(String notes) sync* {
  var block = '';
  var lastLength = 0;
  for (final raw in notes.split(RegExp(r'\r\n?|\n'))) {
    final trimmed = raw.trim();
    final line = trimmed.replaceFirst(_bullet, '');
    final joins =
        line.isNotEmpty &&
        line == trimmed &&
        _carriesOn(block, line, lastLength);
    if (!joins && block.isNotEmpty) {
      yield block;
      block = '';
    }
    block = '$block $line'.trim();
    lastLength = trimmed.length;
  }
  if (block.isNotEmpty) yield block;
}

/// Whether [line] finishes the sentence that [block] started.
bool _carriesOn(String block, String line, int lastLength) {
  if (_fromLine(line) != null) return false;
  if (RegExp(r'^\p{Ll}', unicode: true).hasMatch(line)) return true;
  if (_unfinished.hasMatch(block)) return true;
  // A capital can still be mid-sentence, as in "the United / States", but only
  // after a line long enough to have been wrapped.
  return lastLength >= 60 &&
      !RegExp(r'[.!?]$').hasMatch(block) &&
      _fromSentence(line) == null;
}

final _unfinished = RegExp(
  r'(?:,|\s(?:a|an|the|of|in|on|at|to|by|for|from|with|and|or|is|are|as|that|which))$',
  caseSensitive: false,
);

(String, String)? _fromLine(String line) {
  final match = _line.firstMatch(line);
  if (match == null) return null;
  final term = match[1]!;
  if (_labels.contains(term.toLowerCase())) return null;
  return _card(term, match[2]!);
}

(String, String)? _fromSentence(String sentence) {
  final match = _sentence.firstMatch(sentence.trim());
  if (match == null) return null;
  final verb = match[2]!;
  final definition = match[3]!;
  // "The test is on Friday" is a fact, not a definition.
  if ((verb == 'is' || verb == 'are') && !_definesSomething(definition)) {
    return null;
  }
  return _card(match[1]!, definition);
}

/// Starts like "a process", "the study of" or "proteins that".
bool _definesSomething(String text) =>
    RegExp(
      r'^(?:an?|the|any|one of)\s|^(?:[\w-]+\s+){1,4}(?:that|which|who|where|whose)\s',
      caseSensitive: false,
    ).hasMatch(text) &&
    !RegExp(
      r'^(?:a (?:lot|bit|few|good|great|bad|big)|an (?:important|easy|interesting)|the (?:same|reason|best|worst|most|main|only|next|last|first))\b',
      caseSensitive: false,
    ).hasMatch(text);

(String, String)? _card(String rawTerm, String rawDefinition) {
  final term = rawTerm.trim();
  final definition = rawDefinition.trim();
  final words = term.toLowerCase().split(RegExp(r'\s+'));
  if (term.length < 2 ||
      term.length > 60 ||
      words.length > 6 ||
      RegExp(r'[.,;:?!"]').hasMatch(term) ||
      !RegExp(r'\p{L}', unicode: true).hasMatch(term) ||
      _vagueStarts.contains(words.first) ||
      words.any(_clauseWords.contains)) {
    return null;
  }
  if (definition.length > 300 ||
      definition.split(RegExp(r'\s+')).length < 3 ||
      definition.endsWith('?') ||
      definition.toLowerCase().startsWith('not ') ||
      // The answer would give the question away.
      _mentions(definition, term)) {
    return null;
  }
  final ended = RegExp(r'[.!…]$').hasMatch(definition);
  return (_capital(term), '${_capital(definition)}${ended ? '' : '.'}');
}

/// Whether [text] has [term] as a whole word, or as its plural. "Ion" is in
/// "ions" but not in "solution".
bool _mentions(String text, String term) => RegExp(
  '(?<![\\p{L}\\p{N}])${RegExp.escape(term)}(?:e?s)?(?![\\p{L}\\p{N}])',
  caseSensitive: false,
  unicode: true,
).hasMatch(text);

String _capital(String text) => text[0].toUpperCase() + text.substring(1);

/// Labels that introduce something other than a definition.
const _labels = {
  'answer', 'chapter', 'date', 'due', 'e.g', 'eg', 'example', 'examples', //
  'homework', 'hint', 'important', 'keywords', 'name', 'note', 'notes',
  'question', 'reminder', 'remember', 'see', 'source', 'summary', 'teacher',
  'tip', 'title', 'todo', 'topic', 'topics', 'warning',
};

/// "It is the process" means nothing without the sentence before it.
const _vagueStarts = {
  'a', 'after', 'all', 'although', 'an', 'and', 'another', 'as', 'at', //
  'because', 'before', 'both', 'but', 'by', 'during', 'each', 'every', 'for',
  'from', 'he', 'her', 'here', 'his', 'how', 'however', 'i', 'if', 'in', 'it',
  'its', 'many', 'most', 'my', 'no', 'on', 'one', 'or', 'other', 'our', 'she',
  'since', 'so', 'some', 'such', 'that', 'the', 'their', 'then', 'there',
  'these', 'they', 'this', 'those', 'to', 'we', 'what', 'when', 'where',
  'which', 'while', 'who', 'why', 'with', 'you', 'your',
};

const _clauseWords = {
  'that', 'which', 'who', 'whose', 'because', 'if', 'when', //
  'is', 'are', 'was', 'were', 'has', 'have', 'can', 'will', 'not',
};
