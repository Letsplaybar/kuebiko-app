import 'package:material_ui/material_ui.dart';

import '../../l10n.dart';
import '../../theme/brand.dart';
import '../../theme/kuebiko_colors.dart';
import 'setup_step.dart';

/// The steps on a phone.
class SetupStepBar extends StatelessWidget {
  const SetupStepBar({required this.current});

  final SetupStep current;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      color: KuebikoColors.of(context).sidebar,
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            context.l10n.setupStep(current.index + 1, SetupStep.values.length),
            style: const TextStyle(color: Brand.background, fontWeight: FontWeight.w500),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              for (final step in SetupStep.values)
                Expanded(
                  child: Container(
                    height: 4,
                    margin: EdgeInsets.only(right: step == SetupStep.finish ? 0 : 6),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(2),
                      color: step.index <= current.index ? Brand.background : Brand.shadow,
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
