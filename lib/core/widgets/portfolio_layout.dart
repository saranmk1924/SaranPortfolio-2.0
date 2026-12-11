import 'package:flutter/widgets.dart';

enum PortfolioWidth {
  compact(24),
  medium(40),
  expanded(64);

  const PortfolioWidth(this.gutter);

  final double gutter;

  static PortfolioWidth of(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    if (width >= 1100) return expanded;
    if (width >= 640) return medium;
    return compact;
  }
}

class PortfolioContainer extends StatelessWidget {
  const PortfolioContainer({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.topCenter,
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 1392),
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: PortfolioWidth.of(context).gutter,
        ),
        child: SizedBox(width: double.infinity, child: child),
      ),
    ),
  );
}
