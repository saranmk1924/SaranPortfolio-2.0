import 'dart:ui' show PointerDeviceKind;

import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:saran_portfolio/core/di/dependencies.dart';
import 'package:saran_portfolio/core/widgets/hover_lift.dart';
import 'package:saran_portfolio/core/widgets/glacier_snow_trail.dart';
import 'package:saran_portfolio/core/widgets/viewport_reveals.dart';
import 'package:saran_portfolio/features/projects/presentation/project_page.dart';
import 'package:saran_portfolio/portfolio_app.dart';

void main() {
  for (final reduced in [false, true]) {
    testWidgets('snow stops when idle and honors reduced motion: $reduced', (
      tester,
    ) async {
      tester.binding.platformDispatcher.accessibilityFeaturesTestValue =
          FakeAccessibilityFeatures(reduceMotion: reduced);
      addTearDown(
        tester.binding.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
      await tester.pumpWidget(
        const MaterialApp(
          home: GlacierSnowTrail(
            color: Color(0xff8dddf5),
            child: ColoredBox(color: Color(0xff102439)),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
      await mouse.addPointer(location: const Offset(30, 30));
      addTearDown(mouse.removePointer);
      await mouse.moveTo(const Offset(100, 100));
      await tester.pump();
      expect(tester.binding.transientCallbackCount > 0, !reduced);
      await tester.pump(const Duration(milliseconds: 800));
      expect(tester.binding.transientCallbackCount, 0);
      expect(tester.takeException(), isNull);
    });
  }
  testWidgets('hover raises the painted card and returns it on exit', (
    tester,
  ) async {
    const card = ValueKey('hover-card');
    await tester.pumpWidget(
      const MaterialApp(
        home: Center(
          child: HoverLift(
            child: ColoredBox(
              key: card,
              color: Color(0xff112633),
              child: SizedBox(width: 140, height: 80),
            ),
          ),
        ),
      ),
    );
    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await mouse.addPointer(location: Offset.zero);
    addTearDown(mouse.removePointer);
    await tester.pumpAndSettle();
    final resting = tester.getTopLeft(find.byKey(card));

    await mouse.moveTo(tester.getCenter(find.byKey(card)));
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(find.byKey(card)).dy, resting.dy - 4);
    await mouse.moveTo(Offset.zero);
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(find.byKey(card)), resting);
  });

  testWidgets('a reveal only animates on its first viewport entry', (
    tester,
  ) async {
    final scroll = ScrollController();
    addTearDown(scroll.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Align(
            alignment: Alignment.topLeft,
            child: SizedBox(
              height: 200,
              child: ViewportReveals(
                child: SingleChildScrollView(
                  controller: scroll,
                  child: const Column(
                    children: [
                      SizedBox(height: 300),
                      RevealOnEntry(
                        delay: Duration(milliseconds: 34),
                        child: SizedBox(height: 70, width: 100),
                      ),
                      SizedBox(height: 300),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    final animation = find.byType(TweenAnimationBuilder<double>);
    expect(animation, findsNothing);
    scroll.jumpTo(280);
    await tester.pump();
    await tester.pump();
    expect(animation, findsOneWidget);
    await tester.pumpAndSettle();
    expect(animation, findsNothing);
    scroll.jumpTo(0);
    await tester.pumpAndSettle();
    scroll.jumpTo(280);
    await tester.pumpAndSettle();
    expect(animation, findsNothing);
  });

  for (final reduced in [false, true]) {
    testWidgets('case study honors reduceMotion: $reduced', (tester) async {
      tester.binding.platformDispatcher.accessibilityFeaturesTestValue =
          FakeAccessibilityFeatures(reduceMotion: reduced);
      addTearDown(
        tester.binding.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
      initDependencies();
      addTearDown(() => dependencies.reset());
      await tester.pumpWidget(const PortfolioApp());
      await tester.pump(const Duration(milliseconds: 300));

      dependencies<GoRouter>().go('/projects/crypto-research-app');
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 250));
      final route = ModalRoute.of(tester.element(find.byType(ProjectPage)))!;
      expect(route.transitionDuration.inMilliseconds, reduced ? 0 : 210);
      expect(route.reverseTransitionDuration.inMilliseconds, reduced ? 0 : 160);
    });
  }
}
