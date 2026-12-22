import 'dart:math';

import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../models/deck.dart';
import '../theme.dart';
import 'mastered_badge.dart';

class FlipCard extends StatelessWidget {
  const FlipCard({
    super.key,
    required this.card,
    required this.flipped,
    required this.onFlip,
    required this.onSpeak,
  });

  final Flashcard card;
  final bool flipped;
  final VoidCallback onFlip;
  final VoidCallback onSpeak;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    // A new card appears face up at once instead of turning over.
    key: ValueKey(card.id),
    tween: Tween(end: flipped ? 1 : 0),
    duration: MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 380),
    curve: Curves.easeInOut,
    builder: (context, turn, _) {
      final showBack = turn > 0.5;
      // The back is drawn already mirrored, so turning it makes it readable.
      final angle = (showBack ? turn - 1 : turn) * pi;
      return Transform(
        alignment: Alignment.center,
        transform: Matrix4.identity()
          ..setEntry(3, 2, 0.0008)
          ..rotateY(angle),
        child: _face(context, back: showBack),
      );
    },
  );

  Widget _face(BuildContext context, {required bool back}) {
    final wide = hasWidth(context, 720);
    final tall = isTallTablet(context);
    final other = back ? 'term' : 'definition';
    return Container(
      height: tall ? 460 : 350,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
        boxShadow: const [
          BoxShadow(
            color: Color(0x1A000000),
            blurRadius: 6,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          hoverColor: Colors.transparent,
          onTap: onFlip,
          child: Padding(
            padding: wide
                ? const EdgeInsets.fromLTRB(42, 38, 42, 34)
                : const EdgeInsets.all(20),
            child: Column(
              children: [
                Row(
                  children: [
                    _SideLabel(back ? 'BACK • DEFINITION' : 'FRONT • KEY TERM'),
                    const Spacer(),
                    if (card.mastered) const MasteredBadge('Mastered'),
                    const SizedBox(width: 4),
                    IconButton(
                      tooltip: 'Read aloud',
                      onPressed: onSpeak,
                      visualDensity: VisualDensity.compact,
                      icon: const Icon(
                        LucideIcons.volume2,
                        size: 17,
                        color: AppColors.muted,
                      ),
                    ),
                  ],
                ),
                Expanded(
                  child: Center(
                    child: SingleChildScrollView(
                      child: Text(
                        back ? card.definition : card.term,
                        textAlign: TextAlign.center,
                        style: back
                            ? TextStyle(
                                fontSize: tall ? 23 : (wide ? 20 : 17),
                                height: 1.55,
                                fontWeight: FontWeight.w400,
                              )
                            : TextStyle(
                                fontSize: tall ? 38 : (wide ? 32 : 26),
                                height: 1.2,
                                letterSpacing: -0.8,
                                fontWeight: FontWeight.w600,
                              ),
                      ),
                    ),
                  ),
                ),
                const Divider(),
                const SizedBox(height: 14),
                Row(
                  children: [
                    const Icon(
                      LucideIcons.rotateCw,
                      size: 13,
                      color: AppColors.muted,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        wide && !isTouch
                            ? 'Click or press Space to reveal $other'
                            : 'Tap to reveal $other',
                        style: const TextStyle(
                          fontSize: 13,
                          color: AppColors.muted,
                        ),
                      ),
                    ),
                    if (wide && !isTouch)
                      const Text(
                        'Space / Click to Flip',
                        style: TextStyle(fontSize: 12, color: AppColors.faint),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SideLabel extends StatelessWidget {
  const _SideLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
    decoration: BoxDecoration(
      color: AppColors.page,
      borderRadius: BorderRadius.circular(6),
      border: Border.all(color: AppColors.border),
    ),
    child: Text(
      text,
      style: const TextStyle(
        fontSize: 10.5,
        letterSpacing: 1,
        fontWeight: FontWeight.w500,
        color: AppColors.muted,
      ),
    ),
  );
}
