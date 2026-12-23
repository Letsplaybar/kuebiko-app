import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n.dart';
import '../../theme/dimens.dart';
import '../../theme/kuebiko_colors.dart';
import 'letter_grid_utils.dart';

/// `#` and A to Z beside the list. Letters without entries are pale; a tap or a finger moving along jumps.
class LetterBar extends StatelessWidget {
  const LetterBar({super.key, required this.current, required this.present, required this.onLetter});

  final ValueListenable<String?> current;
  final Set<String> present;
  final ValueChanged<String> onLetter;

  @override
  Widget build(BuildContext context) {
    final colors = KuebikoColors.of(context);
    final scheme = Theme.of(context).colorScheme;
    final compact = Dimens.isCompact(context);
    return Semantics(
      label: context.l10n.letterBar,
      container: true,
      child: SizedBox(
        width: compact ? 22 : 28,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: LayoutBuilder(
            builder: (context, box) {
              final cell = box.maxHeight / letters.length;
              void at(double dy) {
                final letter = letters[(dy / cell).floor().clamp(0, letters.length - 1)];
                if (present.contains(letter)) onLetter(letter);
              }

              return GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTapUp: (details) => at(details.localPosition.dy),
                onVerticalDragUpdate: (details) => at(details.localPosition.dy),
                child: ValueListenableBuilder<String?>(
                  valueListenable: current,
                  builder: (context, now, _) => Column(
                    children: [
                      for (final letter in letters)
                        SizedBox(
                          height: cell,
                          child: Center(
                            child: Semantics(
                              button: present.contains(letter),
                              selected: letter == now,
                              child: Text(
                                letter,
                                style: TextStyle(
                                  fontSize: min(12, cell * .8),
                                  height: 1,
                                  fontWeight: letter == now ? FontWeight.w800 : FontWeight.w500,
                                  color: letter == now
                                      ? colors.accentText
                                      : present.contains(letter)
                                      ? scheme.onSurface
                                      : colors.muted.withValues(alpha: .35),
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}
