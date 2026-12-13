import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:saran_portfolio/core/di/dependencies.dart';
import 'package:saran_portfolio/portfolio_app.dart';

void main() {
  setUp(() {
    final dispatcher =
        TestWidgetsFlutterBinding.ensureInitialized().platformDispatcher;
    dispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(
      reduceMotion: true,
    );
    addTearDown(dispatcher.clearAccessibilityFeaturesTestValue);
  });

  setUp(initDependencies);
  tearDown(() => dependencies.reset());

  for (final width in [390.0, 768.0, 1440.0, 1920.0]) {
    testWidgets('sections, navigation and details fit at ${width.toInt()} px', (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(Size(width, 900));
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = Size(width, 900);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(const PortfolioApp());
      await tester.pumpAndSettle();

      final portrait = find.byWidgetPredicate(
        (widget) =>
            widget is Image && widget.semanticLabel == 'Portrait of Saran M K',
      );
      final size = tester.getSize(portrait);
      expect(tester.widget<Image>(portrait).fit, BoxFit.contain);
      expect(size.aspectRatio, closeTo(1442 / 1294, 0.001));
      expect(size.width, lessThanOrEqualTo(width >= 1100 ? 520 : 480));
      if (width >= 1100) {
        final heights = [
          for (final name in [
            'Crypto Research App',
            'Saran AI Assistant',
            'Offline Notes App',
          ])
            tester
                .getSize(
                  find.byWidgetPredicate(
                    (widget) =>
                        widget is Semantics &&
                        widget.properties.label == 'Open $name',
                  ),
                )
                .height,
        ];
        expect(heights[1], closeTo(heights[0], 0.01));
        expect(heights[2], closeTo(heights[0], 0.01));
      }

      for (final entry in {
        'About': 'About Me',
        'Experience': 'Professional Experience',
        'Projects': 'Personal Projects',
        'Skills': 'Technical Skills',
        'Contact': 'Contact',
      }.entries) {
        if (width < 1100) {
          await tester.tap(find.byTooltip('Open navigation'));
          await tester.pumpAndSettle();
          await tester.tap(
            find.widgetWithText(PopupMenuItem<String>, entry.key),
          );
        } else {
          await tester.tap(find.widgetWithText(TextButton, entry.key));
        }
        await tester.pumpAndSettle();
        final heading = find.descendant(
          of: find.byWidgetPredicate(
            (widget) =>
                widget is Semantics && widget.properties.headingLevel == 2,
          ),
          matching: find.text(entry.value),
        );
        expect(heading.hitTestable(), findsOneWidget);
        expect(tester.takeException(), isNull);
      }

      final send = tester.widget<FilledButton>(
        find.widgetWithText(FilledButton, 'Send message'),
      );
      expect(send.onPressed, isNull);
      await tester.tap(find.byTooltip('Home'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Explore My Work'));
      await tester.pumpAndSettle();
      final project = find.text('Saran AI Assistant');
      await tester.ensureVisible(project);
      await tester.pumpAndSettle();
      await tester.tap(project);
      await tester.pumpAndSettle();

      expect(find.text('Implemented functionality'), findsOneWidget);
      expect(find.text('Planned, not implemented'), findsOneWidget);
      expect(find.text('On this page'), findsNothing);
      expect(find.text('Back to top'), findsNothing);
      expect(find.text('Explore other projects'), findsOneWidget);
      await tester.tap(find.text('Back to portfolio'));
      await tester.pumpAndSettle();
      expect(project.hitTestable(), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
