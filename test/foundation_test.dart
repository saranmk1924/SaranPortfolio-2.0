import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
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

  final heroName = find.descendant(
    of: find.byWidgetPredicate(
      (widget) => widget is Semantics && widget.properties.headingLevel == 1,
    ),
    matching: find.text('Saran M K'),
  );
  setUp(initDependencies);
  tearDown(() => dependencies.reset());

  for (final width in [390.0, 768.0, 1440.0, 1920.0]) {
    testWidgets('renders the shell and toggles theme at ${width.toInt()} px', (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(Size(width, 900));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(const PortfolioApp());
      await tester.pumpAndSettle();
      expect(heroName, findsOneWidget);
      expect(find.text('Flutter Developer'), findsOneWidget);
      expect(tester.takeException(), isNull);

      await tester.tap(find.byTooltip('Switch to light theme'));
      await tester.pumpAndSettle();
      expect(find.byTooltip('Switch to dark theme'), findsOneWidget);
      expect(Theme.of(tester.element(heroName)).brightness, Brightness.light);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('unknown routes provide a way home', (tester) async {
    await tester.pumpWidget(const PortfolioApp());
    dependencies<GoRouter>().go('/not-a-page');
    await tester.pumpAndSettle();

    expect(find.text('Page not found'), findsOneWidget);
    await tester.tap(find.text('Back to portfolio'));
    await tester.pumpAndSettle();
    expect(heroName, findsOneWidget);
  });
}
