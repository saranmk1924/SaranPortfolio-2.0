import 'package:material_ui/material_ui.dart';

import '../../core/widgets/hover_lift.dart';
import '../../core/widgets/viewport_reveals.dart';

class SectionFrame extends StatelessWidget {
  const SectionFrame({
    super.key,
    required this.title,
    required this.child,
    this.compact = false,
    this.bottomSpacing,
  });

  final String title;
  final Widget child;
  final bool compact;
  final double? bottomSpacing;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Divider(height: 1, color: theme.colorScheme.outlineVariant),
        SizedBox(height: compact ? 20 : 27),
        RevealOnEntry(
          child: HoverLift(
            distance: 2,
            child: Semantics(
              headingLevel: 2,
              child: Text(
                title,
                style:
                    (compact
                            ? theme.textTheme.headlineSmall
                            : theme.textTheme.headlineLarge)
                        ?.copyWith(
                          fontWeight: FontWeight.w700,
                          letterSpacing: -1,
                        ),
              ),
            ),
          ),
        ),
        SizedBox(height: compact ? 12 : 16),
        child,
        SizedBox(height: bottomSpacing ?? (compact ? 22 : 36)),
      ],
    );
  }
}
