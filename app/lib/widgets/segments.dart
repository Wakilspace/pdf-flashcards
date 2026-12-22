import 'package:material_ui/material_ui.dart';

import '../theme.dart';

typedef Segment = ({String label, IconData? icon});

/// The grey pill with one white, selected segment.
class Segments extends StatelessWidget {
  const Segments({
    super.key,
    required this.segments,
    required this.selected,
    required this.onSelect,
  });

  final List<Segment> segments;
  final int selected;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(4),
    decoration: BoxDecoration(
      color: AppColors.fill,
      borderRadius: BorderRadius.circular(10),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final (i, segment) in segments.indexed)
          Flexible(child: _segment(segment, i == selected, () => onSelect(i))),
      ],
    ),
  );

  Widget _segment(Segment segment, bool active, VoidCallback onTap) {
    final color = active ? AppColors.ink : AppColors.muted;
    return Semantics(
      button: true,
      selected: active,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: active ? Colors.white : null,
          borderRadius: BorderRadius.circular(7),
          boxShadow: [
            if (active)
              const BoxShadow(
                color: Color(0x14000000),
                blurRadius: 3,
                offset: Offset(0, 1),
              ),
          ],
        ),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            borderRadius: BorderRadius.circular(7),
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (segment.icon case final icon?) ...[
                    Icon(icon, size: 15, color: color),
                    const SizedBox(width: 7),
                  ],
                  Flexible(
                    child: Text(
                      segment.label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: active ? FontWeight.w600 : FontWeight.w500,
                        color: color,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
