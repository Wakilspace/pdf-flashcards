import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../app_state.dart';
import '../models/deck.dart';
import '../theme.dart';
import '../widgets/dialogs.dart';
import '../widgets/empty_message.dart';

class DecksScreen extends StatelessWidget {
  const DecksScreen({
    super.key,
    required this.state,
    required this.onNewDeck,
    required this.onOpen,
  });

  final AppState state;
  final VoidCallback onNewDeck;
  final ValueChanged<String> onOpen;

  Future<void> _rename(BuildContext context, Deck deck) async {
    final values = await showTextForm(
      context,
      title: 'Rename deck',
      fields: [(label: 'Name', initial: deck.title, lines: 1)],
    );
    if (values != null) state.renameDeck(deck.id, values.single);
  }

  Future<void> _delete(BuildContext context, Deck deck) async {
    final sure = await confirmDelete(
      context,
      title: 'Delete this deck?',
      body: '"${deck.title}" and its ${deck.cards.length} cards will be gone.',
    );
    if (sure) state.deleteDeck(deck.id);
  }

  @override
  Widget build(BuildContext context) {
    if (state.decks.isEmpty) {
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
    return Column(
      children: [for (final deck in state.decks) _row(context, deck)],
    );
  }

  Widget _row(BuildContext context, Deck deck) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Material(
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(
          color: deck.id == state.deck?.id ? AppColors.ink : AppColors.border,
        ),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => onOpen(deck.id),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 14, 8, 16),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      deck.title,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '${deck.cards.length} cards, ${deck.masteredCount} mastered',
                      style: const TextStyle(
                        fontSize: 13,
                        color: AppColors.muted,
                      ),
                    ),
                    const SizedBox(height: 10),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(2),
                      child: LinearProgressIndicator(
                        value: deck.cards.isEmpty
                            ? 0
                            : deck.masteredCount / deck.cards.length,
                        minHeight: 4,
                        color: AppColors.green,
                        backgroundColor: AppColors.fill,
                        semanticsLabel: 'Mastered',
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              IconButton(
                tooltip: 'Rename deck',
                onPressed: () => _rename(context, deck),
                icon: const Icon(
                  LucideIcons.pencil,
                  size: 16,
                  color: AppColors.muted,
                ),
              ),
              IconButton(
                tooltip: 'Delete deck',
                onPressed: () => _delete(context, deck),
                icon: const Icon(
                  LucideIcons.trash2,
                  size: 16,
                  color: AppColors.muted,
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
