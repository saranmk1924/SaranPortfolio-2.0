import '../../../core/widgets/motion_preferences.dart';
import '../../../core/widgets/theme_sweep.dart';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/theme_bloc.dart';
import '../../../core/widgets/portfolio_layout.dart';
import '../../../core/widgets/viewport_reveals.dart';
import '../../assistant/presentation/assistant_dialog.dart';
import '../../about/presentation/about_section.dart';
import '../../contact/presentation/contact_section.dart';
import '../../contact/presentation/portfolio_footer.dart';
import '../../experience/presentation/experience_section.dart';
import '../../projects/presentation/projects_section.dart';
import '../../skills/presentation/skills_section.dart';
import 'portfolio_hero.dart';

class FoundationPage extends StatefulWidget {
  const FoundationPage({super.key});

  @override
  State<FoundationPage> createState() => _FoundationPageState();
}

class _FoundationPageState extends State<FoundationPage> {
  final _home = GlobalKey();
  static const _sectionViews = <String, Widget>{
    'About': AboutSection(),
    'Experience': ExperienceSection(),
    'Projects': ProjectsSection(),
    'Skills': SkillsSection(),
    'Contact': ContactSection(),
  };
  final _sections = {
    for (final section in _sectionViews.keys) section: GlobalKey(),
  };

  void _jump(String section) {
    final target =
        (section == 'Home' ? _home : _sections[section])?.currentContext;
    if (target == null) return;
    Scrollable.ensureVisible(
      target,
      duration: prefersReducedMotion(context)
          ? Duration.zero
          : const Duration(milliseconds: 320),
      curve: Curves.easeOutCubic,
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      floatingActionButton: const AssistantLauncher(),
      body: SafeArea(
        child: Column(
          children: [
            PortfolioHeader(
              sections: _sections.keys.toList(),
              onNavigate: _jump,
            ),
            Divider(height: 1, color: theme.colorScheme.outlineVariant),
            Expanded(
              child: ViewportReveals(
                child: SingleChildScrollView(
                  key: const PageStorageKey('portfolio-home'),
                  child: PortfolioContainer(
                    child: Column(
                      key: _home,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        PortfolioHero(
                          onWork: () => _jump('Projects'),
                          onContact: () => _jump('Contact'),
                        ),
                        for (final entry in _sectionViews.entries)
                          KeyedSubtree(
                            key: _sections[entry.key],
                            child: entry.value,
                          ),
                        const PortfolioFooter(),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class PortfolioHeader extends StatelessWidget {
  const PortfolioHeader({
    super.key,
    required this.sections,
    required this.onNavigate,
  });

  final List<String> sections;
  final ValueChanged<String> onNavigate;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final showLinks =
        PortfolioWidth.of(context) == PortfolioWidth.expanded &&
        MediaQuery.textScalerOf(context).scale(14) <= 20;
    return PortfolioContainer(
      child: SizedBox(
        height: 68,
        child: Row(
          children: [
            IconButton(
              tooltip: 'Home',
              onPressed: () => onNavigate('Home'),
              icon: const Icon(Icons.home),
            ),
            const Spacer(),
            if (showLinks)
              for (final section in sections)
                TextButton(
                  onPressed: () => onNavigate(section),
                  child: Text(section),
                ),
            if (!showLinks)
              PopupMenuButton<String>(
                tooltip: 'Open navigation',
                popUpAnimationStyle: prefersReducedMotion(context)
                    ? AnimationStyle.noAnimation
                    : null,
                onSelected: onNavigate,
                itemBuilder: (_) => [
                  for (final section in sections)
                    PopupMenuItem(value: section, child: Text(section)),
                ],
              ),
            Builder(
              builder: (buttonContext) => IconButton(
                tooltip: dark
                    ? 'Switch to light theme'
                    : 'Switch to dark theme',
                onPressed: () => ThemeSweep.change(
                  buttonContext,
                  () => context.read<ThemeBloc>().add(ThemeEvent.toggle),
                ),
                icon: Icon(
                  dark ? Icons.light_mode_outlined : Icons.dark_mode_outlined,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
