import 'package:flutter/widgets.dart';

import 'core/di/dependencies.dart';
import 'core/routing/url_strategy.dart'
    if (dart.library.js_interop) 'core/routing/url_strategy_web.dart';
import 'portfolio_app.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  configureUrlStrategy();
  initDependencies();
  runApp(const PortfolioApp());
}
