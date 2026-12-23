import 'package:material_ui/material_ui.dart';

import '../../l10n.dart';
import '../../theme/brand.dart';
import '../../theme/kuebiko_colors.dart';
import 'setup_step.dart';

class SetupStepList extends StatelessWidget {
  const SetupStepList({required this.current});

  final SetupStep current;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: KuebikoColors.of(context).sidebar,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(32, 56, 24, 32),
        children: [
          Text(
            context.l10n.setupKuebiko,
            style: const TextStyle(
              fontFamily: 'Roboto Condensed',
              fontWeight: FontWeight.w700,
              fontSize: 26,
              color: Brand.background,
            ),
          ),
          const SizedBox(height: 32),
          for (final step in SetupStep.values)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: Row(
                children: [
                  _StepMark(step: step, current: current),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Text(
                      describeSetupStep(context.l10n, step).$1,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: step == current ? FontWeight.w700 : FontWeight.w400,
                        color: step.index <= current.index ? Brand.background : Brand.shadow2,
                      ),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _StepMark extends StatelessWidget {
  const _StepMark({required this.step, required this.current});

  final SetupStep step;
  final SetupStep current;

  @override
  Widget build(BuildContext context) {
    final done = step.index < current.index;
    final active = step == current;
    return Container(
      width: 30,
      height: 30,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: active
            ? Brand.background
            : done
            ? Brand.highlight
            : Colors.transparent,
        border: Border.all(color: active || done ? Colors.transparent : Brand.shadow2),
      ),
      child: done
          ? const Icon(Icons.check, size: 18, color: Brand.background)
          : Text(
              '${step.index + 1}',
              style: TextStyle(fontWeight: FontWeight.w700, color: active ? Brand.font : Brand.shadow2),
            ),
    );
  }
}
