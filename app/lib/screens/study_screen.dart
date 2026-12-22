import 'package:flutter_tts/flutter_tts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../app_state.dart';
import '../models/deck.dart';
import '../theme.dart';
import '../widgets/empty_message.dart';
import '../widgets/flip_card.dart';
import '../widgets/mastered_badge.dart';
import '../widgets/segments.dart';

class StudyScreen extends StatelessWidget {
  const StudyScreen({super.key, required this.state, required this.onNewDeck});

  final AppState state;
  final VoidCallback onNewDeck;

  static final _tts = FlutterTts();

  Future<void> _speak(BuildContext context, Flashcard card) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      await _tts.stop();
      await _tts.speak(state.flipped ? card.definition : card.term);
    } catch (_) {
      messenger.showSnackBar(
        const SnackBar(content: Text("This device can't read cards aloud.")),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final deck = state.deck;
    if (deck == null) {
      return EmptyMessage(
        icon: LucideIcons.layers,
        title: 'No decks yet',
        body: 'Upload a PDF or paste your notes to make your first one.',
        action: FilledButton(
          onPressed: onNewDeck,
          child: const Text('Make a deck'),
        ),
      );
    }

    final wide = hasWidth(context, 720);
    final cards = state.studyCards;
    final card = state.card;

    return Column(
      children: [
        SizedBox(width: double.infinity, child: _toolbar(deck, cards.length)),
        const SizedBox(height: 16),
        ClipRRect(
          borderRadius: BorderRadius.circular(3),
          child: LinearProgressIndicator(
            value: cards.isEmpty ? 0 : (state.index + 1) / cards.length,
            minHeight: 5,
            color: AppColors.ink,
            backgroundColor: AppColors.fill,
            semanticsLabel: 'Progress through the deck',
          ),
        ),
        const SizedBox(height: 22),
        if (card == null)
          _nothingLeft(deck)
        else ...[
          FlipCard(
            card: card,
            flipped: state.flipped,
            onFlip: state.flip,
            onSpeak: () => _speak(context, card),
          ),
          const SizedBox(height: 22),
          if (wide) ..._wideControls(card) else ..._narrowControls(card),
        ],
      ],
    );
  }

  Widget _toolbar(Deck deck, int shown) => Wrap(
    alignment: WrapAlignment.spaceBetween,
    crossAxisAlignment: WrapCrossAlignment.center,
    runSpacing: 10,
    children: [
      Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Flexible(
            child: Segments(
              segments: [
                (label: 'All Cards (${deck.cards.length})', icon: null),
                (label: 'Needs Review (${deck.reviewCount})', icon: null),
              ],
              selected: state.reviewOnly ? 1 : 0,
              onSelect: (i) => state.setReviewOnly(i == 1),
            ),
          ),
          const SizedBox(width: 4),
          IconButton(
            tooltip: state.shuffled ? 'Back to original order' : 'Shuffle',
            isSelected: state.shuffled,
            onPressed: state.toggleShuffle,
            style: IconButton.styleFrom(
              backgroundColor: state.shuffled ? AppColors.fill : null,
            ),
            icon: Icon(
              LucideIcons.shuffle,
              size: 16,
              color: state.shuffled ? AppColors.ink : AppColors.muted,
            ),
          ),
        ],
      ),
      Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (shown > 0)
            Text(
              '${state.index + 1} of $shown',
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500),
            ),
          const SizedBox(width: 10),
          MasteredBadge('${deck.masteredCount}/${deck.cards.length} mastered'),
        ],
      ),
    ],
  );

  Widget _nothingLeft(Deck deck) => deck.cards.isEmpty
      ? const EmptyMessage(
          icon: LucideIcons.layers,
          title: 'This deck is empty',
          body: 'Add cards to it from the Card List.',
        )
      : EmptyMessage(
          icon: LucideIcons.circleCheck,
          title: 'All mastered',
          body: "You've mastered every card in this deck.",
          action: OutlinedButton(
            onPressed: () => state.setReviewOnly(false),
            child: const Text('Go through all cards'),
          ),
        );

  List<Widget> _wideControls(Flashcard card) => [
    Row(
      children: [
        _previous(),
        const Spacer(),
        _review(card),
        const SizedBox(width: 8),
        _flip(),
        const SizedBox(width: 8),
        _mastered(card),
        const Spacer(),
        _next(),
      ],
    ),
    // The shortcuts work with a tablet keyboard too, but most have none.
    if (!isTouch) ...const [
      SizedBox(height: 26),
      Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          _Key('Space'),
          _KeyLabel('Flip Card'),
          SizedBox(width: 14),
          _Key('←'),
          SizedBox(width: 4),
          _Key('→'),
          _KeyLabel('Navigate'),
          SizedBox(width: 14),
          _Key('M'),
          _KeyLabel('Toggle Mastery'),
        ],
      ),
    ],
  ];

  List<Widget> _narrowControls(Flashcard card) => [
    SizedBox(width: double.infinity, child: _flip()),
    const SizedBox(height: 10),
    Row(
      children: [
        Expanded(child: _review(card)),
        const SizedBox(width: 10),
        Expanded(child: _mastered(card)),
      ],
    ),
    const SizedBox(height: 10),
    Row(
      children: [
        Expanded(child: _previous()),
        const SizedBox(width: 10),
        Expanded(child: _next()),
      ],
    ),
  ];

  Widget _previous() => OutlinedButton.icon(
    onPressed: state.hasPrevious ? state.previous : null,
    icon: const Icon(LucideIcons.chevronLeft, size: 16),
    label: const Text('Previous'),
  );

  Widget _next() => OutlinedButton.icon(
    onPressed: state.hasNext ? state.next : null,
    iconAlignment: IconAlignment.end,
    icon: const Icon(LucideIcons.chevronRight, size: 16),
    label: const Text('Next'),
  );

  Widget _flip() => FilledButton.icon(
    onPressed: state.flip,
    icon: const Icon(LucideIcons.rotateCw, size: 15),
    label: const Text('Flip Card'),
  );

  Widget _review(Flashcard card) => OutlinedButton.icon(
    onPressed: () => state.setMastered(card.id, false),
    icon: const Icon(
      LucideIcons.circleQuestionMark,
      size: 16,
      color: AppColors.amber,
    ),
    label: const Text('Review'),
  );

  Widget _mastered(Flashcard card) => OutlinedButton.icon(
    onPressed: state.toggleMastered,
    style: card.mastered
        ? OutlinedButton.styleFrom(
            backgroundColor: AppColors.greenFill,
            foregroundColor: AppColors.green,
            side: const BorderSide(color: AppColors.greenBorder),
          )
        : null,
    icon: const Icon(LucideIcons.circleCheck, size: 16, color: AppColors.green),
    label: const Text('Mastered'),
  );
}

class _Key extends StatelessWidget {
  const _Key(this.label);

  final String label;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
    decoration: BoxDecoration(
      color: AppColors.fill,
      borderRadius: BorderRadius.circular(4),
      border: Border.all(color: AppColors.border),
    ),
    child: Text(
      label,
      style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w500),
    ),
  );
}

class _KeyLabel extends StatelessWidget {
  const _KeyLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(left: 6),
    child: Text(
      text,
      style: const TextStyle(fontSize: 12, color: AppColors.muted),
    ),
  );
}
