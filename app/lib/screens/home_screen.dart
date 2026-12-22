import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../app_state.dart';
import '../models/deck.dart';
import '../theme.dart';
import '../widgets/segments.dart';
import 'card_list_screen.dart';
import 'decks_screen.dart';
import 'new_deck_dialog.dart';
import 'study_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, required this.state});

  final AppState state;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _tab = 0;

  AppState get _state => widget.state;

  Future<void> _newDeck() async {
    final deck = await showDialog<Deck>(
      context: context,
      barrierDismissible: false,
      builder: (_) => const NewDeckDialog(),
    );
    if (deck == null || !mounted) return;
    _state.addDeck(deck);
    setState(() => _tab = 0);
  }

  @override
  Widget build(BuildContext context) {
    if (!_state.loaded) return const Scaffold();

    final wide = hasWidth(context, 860);
    final tabs = <Segment>[
      (label: 'Study', icon: LucideIcons.bookOpen),
      (label: 'Card List', icon: LucideIcons.list),
      (label: 'Decks (${_state.decks.length})', icon: LucideIcons.layers),
    ];
    void select(int tab) => setState(() => _tab = tab);

    return CallbackShortcuts(
      bindings: {
        if (_tab == 0) ...{
          const SingleActivator(LogicalKeyboardKey.space): _state.flip,
          const SingleActivator(LogicalKeyboardKey.arrowLeft): _state.previous,
          const SingleActivator(LogicalKeyboardKey.arrowRight): _state.next,
          const SingleActivator(LogicalKeyboardKey.keyM): _state.toggleMastered,
        },
      },
      child: Focus(
        autofocus: true,
        child: Scaffold(
          body: SafeArea(
            child: Column(
              children: [
                _Header(
                  state: _state,
                  onNew: _newDeck,
                  tabs: wide
                      ? Segments(
                          segments: tabs,
                          selected: _tab,
                          onSelect: select,
                        )
                      : null,
                ),
                Expanded(
                  child: SingleChildScrollView(
                    key: ValueKey(_tab),
                    padding: const EdgeInsets.fromLTRB(16, 20, 16, 32),
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 670),
                        child: switch (_tab) {
                          0 => StudyScreen(state: _state, onNewDeck: _newDeck),
                          1 => CardListScreen(state: _state),
                          _ => DecksScreen(
                            state: _state,
                            onNewDeck: _newDeck,
                            onOpen: (id) {
                              _state.openDeck(id);
                              select(0);
                            },
                          ),
                        },
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          bottomNavigationBar: wide
              ? null
              : NavigationBar(
                  height: 64,
                  backgroundColor: Colors.white,
                  indicatorColor: AppColors.fill,
                  selectedIndex: _tab,
                  onDestinationSelected: select,
                  destinations: [
                    for (final tab in tabs)
                      NavigationDestination(
                        icon: Icon(tab.icon, size: 20),
                        label: tab.label,
                      ),
                  ],
                ),
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.state, required this.onNew, this.tabs});

  final AppState state;
  final VoidCallback onNew;

  /// Null on narrow screens, where the tabs sit at the bottom.
  final Widget? tabs;

  @override
  Widget build(BuildContext context) {
    final wide = tabs != null;
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(bottom: BorderSide(color: AppColors.border)),
      ),
      padding: EdgeInsets.symmetric(horizontal: wide ? 24 : 16, vertical: 12),
      child: Center(
        heightFactor: 1,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 964),
          child: Row(
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: AppColors.ink,
                  borderRadius: BorderRadius.circular(9),
                ),
                child: const Icon(
                  LucideIcons.sparkles,
                  size: 16,
                  color: Colors.white,
                ),
              ),
              const SizedBox(width: 10),
              if (wide) ...[
                const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'PDF Flashcards',
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      'Note to Deck AI',
                      style: TextStyle(fontSize: 11, color: AppColors.muted),
                    ),
                  ],
                ),
                const SizedBox(width: 14),
              ],
              Expanded(
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: _DeckPicker(state: state),
                ),
              ),
              const SizedBox(width: 10),
              if (tabs case final tabs?) ...[tabs, const SizedBox(width: 10)],
              FilledButton.icon(
                onPressed: onNew,
                icon: const Icon(LucideIcons.upload, size: 15),
                label: const Text('New'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DeckPicker extends StatelessWidget {
  const _DeckPicker({required this.state});

  final AppState state;

  @override
  Widget build(BuildContext context) {
    final deck = state.deck;
    if (deck == null) return const SizedBox.shrink();
    return PopupMenuButton<String>(
      tooltip: 'Switch deck',
      color: Colors.white,
      position: PopupMenuPosition.under,
      initialValue: deck.id,
      onSelected: state.openDeck,
      itemBuilder: (_) => [
        for (final deck in state.decks)
          PopupMenuItem(value: deck.id, child: Text(deck.title)),
      ],
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
        decoration: BoxDecoration(
          color: AppColors.page,
          borderRadius: BorderRadius.circular(9),
          border: Border.all(color: AppColors.border),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Flexible(
              child: Text(
                deck.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
            const SizedBox(width: 7),
            const Icon(
              LucideIcons.chevronDown,
              size: 14,
              color: AppColors.faint,
            ),
          ],
        ),
      ),
    );
  }
}
