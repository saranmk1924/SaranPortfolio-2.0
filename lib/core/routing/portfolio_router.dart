import '../widgets/motion_preferences.dart';

import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../../features/home/presentation/foundation_page.dart';
import '../../features/projects/presentation/project_page.dart';
import '../../shared/content/portfolio_content.dart';

GoRouter createPortfolioRouter() => GoRouter(
  routes: [
    GoRoute(
      path: '/',
      name: 'home',
      pageBuilder: (context, state) =>
          const NoTransitionPage(child: FoundationPage()),
      routes: [
        GoRoute(
          path: 'projects/:slug',
          name: 'project',
          redirect: (context, state) {
            final slug = state.pathParameters['slug'];
            return personalProjects.any((project) => project.slug == slug)
                ? null
                : '/not-found';
          },
          pageBuilder: (context, state) {
            final project = personalProjects.firstWhere(
              (project) => project.slug == state.pathParameters['slug'],
            );
            final child = ProjectPage(project: project);
            final reduceMotion = prefersReducedMotion(context);
            return CustomTransitionPage<void>(
              key: state.pageKey,
              child: child,
              transitionDuration: reduceMotion
                  ? Duration.zero
                  : const Duration(milliseconds: 210),
              reverseTransitionDuration: reduceMotion
                  ? Duration.zero
                  : const Duration(milliseconds: 160),
              transitionsBuilder: (context, animation, _, child) {
                if (prefersReducedMotion(context)) return child;
                return _CaseStudyEntrance(animation: animation, child: child);
              },
            );
          },
        ),
      ],
    ),
  ],
  errorBuilder: (context, state) => Scaffold(
    body: SafeArea(
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Page not found',
              style: Theme.of(context).textTheme.headlineMedium,
            ),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: () => context.goNamed('home'),
              child: const Text('Back to portfolio'),
            ),
          ],
        ),
      ),
    ),
  ),
);

class _CaseStudyEntrance extends StatelessWidget {
  const _CaseStudyEntrance({required this.animation, required this.child});

  final Animation<double> animation;
  final Widget child;

  static final _offset = Tween(
    begin: const Offset(0, 0.015),
    end: Offset.zero,
  ).chain(CurveTween(curve: Curves.easeOutCubic));
  static final _opacity = Tween(begin: 0.92, end: 1.0);

  @override
  Widget build(BuildContext context) => SlideTransition(
    position: animation.drive(_offset),
    child: FadeTransition(opacity: animation.drive(_opacity), child: child),
  );
}
