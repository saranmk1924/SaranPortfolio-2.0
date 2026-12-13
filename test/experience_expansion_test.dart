import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:saran_portfolio/core/widgets/viewport_reveals.dart';
import 'package:saran_portfolio/features/experience/presentation/experience_section.dart';
import 'package:saran_portfolio/core/di/dependencies.dart';
import 'package:saran_portfolio/portfolio_app.dart';

void main() {
  testWidgets('full portfolio scrolls past experience with motion enabled', (
    tester,
  ) async {
    initDependencies();
    addTearDown(() => dependencies.reset());
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(1440, 900);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(const PortfolioApp());
    await tester.pump(const Duration(seconds: 4));
    for (var i = 0; i < 20; i++) {
      await tester.drag(find.byType(Scrollable).first, const Offset(0, -400));
      await tester.pump(const Duration(seconds: 1));
      expect(tester.takeException(), isNull);
    }
  });
  for (final width in [390.0, 1440.0]) {
    testWidgets('professional contributions expand with motion at $width', (
      tester,
    ) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = Size(width, 900);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: ViewportReveals(
              child: SingleChildScrollView(child: ExperienceSection()),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final expanders = find.text('Contributions & implementation');
      for (var i = 0; i < 5; i++) {
        await tester.ensureVisible(expanders.at(i));
        await tester.pumpAndSettle();
        await tester.tap(expanders.at(i));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      }
    });
  }
}
