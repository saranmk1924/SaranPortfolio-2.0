import 'core/widgets/glacier_snow_trail.dart';
import 'core/widgets/theme_sweep.dart';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import 'core/di/dependencies.dart';
import 'features/assistant/presentation/assistant_bloc.dart';
import 'core/theme/glacier_theme.dart';
import 'core/theme/theme_bloc.dart';

class PortfolioApp extends StatelessWidget {
  const PortfolioApp({super.key});

  static final _lightTheme = GlacierTheme.build(GlacierTheme.light);
  static final _darkTheme = GlacierTheme.build(GlacierTheme.dark);

  @override
  Widget build(BuildContext context) => MultiBlocProvider(
    providers: [
      BlocProvider(create: (_) => dependencies<ThemeBloc>()),
      BlocProvider(create: (_) => dependencies<AssistantBloc>()),
    ],
    child: BlocBuilder<ThemeBloc, ThemeMode>(
      builder: (context, mode) => MaterialApp.router(
        title: 'Saran M K · Flutter Developer',
        debugShowCheckedModeBanner: false,
        theme: _lightTheme,
        darkTheme: _darkTheme,
        themeMode: mode,
        themeAnimationDuration: Duration.zero,
        routerConfig: dependencies<GoRouter>(),
        builder: (context, child) {
          final colors = Theme.of(context).colorScheme;
          return GlacierSnowTrail(
            color: colors.primary,
            child: ThemeSweep(
              dark: mode == ThemeMode.dark,
              color: colors.primary,
              child: child!,
            ),
          );
        },
      ),
    ),
  );
}
