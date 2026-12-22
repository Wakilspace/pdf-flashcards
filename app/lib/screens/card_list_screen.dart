import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../app_state.dart';
import '../models/deck.dart';
import '../theme.dart';
import '../widgets/dialogs.dart';
import '../widgets/empty_message.dart';

class CardListScreen extends StatefulWidget {
  const CardListScreen({super.key, required this.state});

  final AppState state;

  @override
  State<CardListScreen> createState() => _CardListScreenState();
}

class _CardListScreenState extends State<CardListScreen> {
  String _query = '';

  Future<void> _edit([Flashcard? card]) async {
    final values = await showTextForm(
      context,
      title: card == null ? 'Add card' : 'Edit card',
      fields: [
        (label: 'Term', initial: card?.term ?? '', lines: 1),
        (label: 'Definition', initial: card?.definition ?? '', lines: 4),
      ],
    );
    if (values == null) return;
    final [term, definition] = values;
    if (card == null) {
      widget.state.addCard(term, definition);
    } else {
      widget.state.editCard(card.id, term, definition);
    }
  }

  Future<void> _delete(Flashcard card) async {
    final sure = await confirmDelete(
      context,
      title: 'Delete this card?',
      body: '"${card.term}" will be removed from the deck.',
    );
    if (sure) widget.state.deleteCard(card.id);
  }

  @override
  Widget build(BuildContext context) {
    final deck = widget.state.deck;
    if (deck == null) {
      return const EmptyMessage(
        icon: LucideIcons.layers,
        title: 'No deck open',
        body: 'Make a deck first and its cards will be listed here.',
      );
    }

    final query = _query.trim().toLowerCase();
    final cards = [
      for (final card in deck.cards)
        if ('${card.term}\n${card.definition}'.toLowerCase().contains(query))
          card,
    ];

    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: TextField(
                onChanged: (value) => setState(() => _query = value),
                decoration: const InputDecoration(
                  hintText: 'Search cards',
                  isDense: true,
                  prefixIcon: Icon(LucideIcons.search, size: 16),
                ),
              ),
            ),
            const SizedBox(width: 10),
            OutlinedButton.icon(
              onPressed: _edit,
              icon: const Icon(LucideIcons.plus, size: 16),
              label: const Text('Add card'),
            ),
          ],
        ),
        const SizedBox(height: 16),
        if (cards.isEmpty)
          EmptyMessage(
            icon: LucideIcons.search,
            title: deck.cards.isEmpty ? 'This deck is empty' : 'No matches',
            body: deck.cards.isEmpty
                ? 'Add a card to get started.'
                : 'Try a different word.',
          ),
        for (final card in cards) _row(card),
      ],
    );
  }

  Widget _row(Flashcard card) => Container(
    margin: const EdgeInsets.only(bottom: 10),
    padding: const EdgeInsets.fromLTRB(6, 12, 6, 14),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: AppColors.border),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        IconButton(
          tooltip: card.mastered ? 'Mark for review' : 'Mark as mastered',
          onPressed: () => widget.state.setMastered(card.id, !card.mastered),
          icon: Icon(
            card.mastered ? LucideIcons.circleCheck : LucideIcons.circle,
            size: 18,
            color: card.mastered ? AppColors.green : AppColors.faint,
          ),
        ),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      card.term,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      card.difficulty.name,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.muted,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  card.definition,
                  style: const TextStyle(
                    fontSize: 14,
                    height: 1.5,
                    color: AppColors.muted,
                  ),
                ),
              ],
            ),
          ),
        ),
        IconButton(
          tooltip: 'Edit card',
          onPressed: () => _edit(card),
          icon: const Icon(
            LucideIcons.pencil,
            size: 16,
            color: AppColors.muted,
          ),
        ),
        IconButton(
          tooltip: 'Delete card',
          onPressed: () => _delete(card),
          icon: const Icon(
            LucideIcons.trash2,
            size: 16,
            color: AppColors.muted,
          ),
        ),
      ],
    ),
  );
}
