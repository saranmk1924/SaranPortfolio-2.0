import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' show ImageFilter;

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/widgets/motion_preferences.dart';
import '../../../shared/content/portfolio_content.dart';
import '../../../shared/widgets/external_link.dart';
import '../data/assistant_catalog.dart';
import 'assistant_bloc.dart';

class AssistantLauncher extends StatefulWidget {
  const AssistantLauncher({super.key});

  @override
  State<AssistantLauncher> createState() => _AssistantLauncherState();
}

class _AssistantLauncherState extends State<AssistantLauncher>
    with SingleTickerProviderStateMixin {
  late final _orbit = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2300),
  )..addStatusListener(_continueOrbit);
  Timer? _nextOrbit;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (prefersReducedMotion(context)) {
      _nextOrbit?.cancel();
      _nextOrbit = null;
      _orbit.reset();
    } else if (!_orbit.isAnimating && _nextOrbit == null) {
      _orbit.forward(from: 0);
    }
  }

  void _continueOrbit(AnimationStatus status) {
    if (status != AnimationStatus.completed) return;
    _nextOrbit = Timer(const Duration(milliseconds: 350), () {
      _nextOrbit = null;
      if (mounted && !prefersReducedMotion(context)) _orbit.forward(from: 0);
    });
  }

  @override
  void dispose() {
    _nextOrbit?.cancel();
    _orbit.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final reduceMotion = prefersReducedMotion(context);
    return SizedBox.square(
      dimension: 82,
      child: Stack(
        fit: StackFit.expand,
        children: [
          Center(
            child: FloatingActionButton(
              heroTag: null,
              tooltip: 'Ask my portfolio',
              shape: const CircleBorder(),
              clipBehavior: Clip.antiAlias,
              onPressed: () => showDialog<void>(
                context: context,
                animationStyle: reduceMotion
                    ? AnimationStyle.noAnimation
                    : null,
                barrierColor: const Color(0x9905101B),
                builder: (dialogContext) => BackdropFilter(
                  // This filter exists only while the modal route is open.
                  filter: ImageFilter.blur(
                    sigmaX: MediaQuery.sizeOf(dialogContext).width < 640
                        ? 5
                        : 7,
                    sigmaY: MediaQuery.sizeOf(dialogContext).width < 640
                        ? 5
                        : 7,
                  ),
                  child: const _AssistantDialog(),
                ),
              ),
              child: Image.asset(
                'assets/agent_logo_button.png',
                width: 56,
                height: 56,
                fit: BoxFit.cover,
                excludeFromSemantics: true,
              ),
            ),
          ),
          if (!reduceMotion)
            IgnorePointer(
              child: RepaintBoundary(
                child: CustomPaint(
                  painter: _SparkleOrbit(
                    _orbit,
                    colors.brightness == Brightness.light
                        ? const Color(0xff00698f)
                        : const Color(0xff48d9ff),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _SparkleOrbit extends CustomPainter {
  _SparkleOrbit(this.animation, this.color) : super(repaint: animation);

  final Animation<double> animation;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final t = animation.value;

    final center = size.center(Offset.zero);
    final fade = math.sin(t * math.pi).abs();
    canvas.clipPath(
      Path()
        ..fillType = PathFillType.evenOdd
        ..addRect(Offset.zero & size)
        ..addOval(Rect.fromCircle(center: center, radius: 28.5)),
    );
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 7
      ..color = color.withValues(alpha: 0.32 + fade * 0.30);
    canvas.drawCircle(center, 33, paint);
    paint
      ..strokeWidth = 2
      ..color = color.withValues(alpha: 0.80 + fade * 0.20);
    canvas.drawCircle(center, 33, paint);
    paint.style = PaintingStyle.fill;
    for (var star = 0; star < 3; star++) {
      final angle = (t + star / 3) * math.pi * 2 - math.pi / 2;
      final origin = center + Offset(math.cos(angle), math.sin(angle)) * 33;
      final radius = star == 0 ? 5.8 : 4.1;
      final shimmer = 0.60 + 0.40 * math.pow(math.sin(angle * 2 + star), 2);
      paint.color = color.withValues(alpha: (0.38 + fade * 0.62) * shimmer);
      final path = Path();
      for (var point = 0; point < 8; point++) {
        final arm = point * math.pi / 4;
        final length = point.isEven ? radius : radius * 0.30;
        final position = origin + Offset(math.cos(arm), math.sin(arm)) * length;
        if (point == 0) {
          path.moveTo(position.dx, position.dy);
        } else {
          path.lineTo(position.dx, position.dy);
        }
      }
      canvas.drawPath(path..close(), paint);
    }
  }

  @override
  bool shouldRepaint(covariant _SparkleOrbit oldDelegate) =>
      color != oldDelegate.color || animation != oldDelegate.animation;
}

class _AssistantDialog extends StatefulWidget {
  const _AssistantDialog();

  @override
  State<_AssistantDialog> createState() => _AssistantDialogState();
}

class _AssistantDialogState extends State<_AssistantDialog> {
  final _input = TextEditingController();
  final _scroll = ScrollController();

  @override
  void dispose() {
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _send(String text) {
    final bloc = context.read<AssistantBloc>();
    if (text.trim().isEmpty || bloc.state.busy) return;
    bloc.add(AskAssistant(text));
    _input.clear();
  }

  void _followLatest(AssistantState state) {
    final atEnd = !_scroll.hasClients || _scroll.position.extentAfter < 80;
    if (!atEnd && !state.busy) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _scroll.hasClients) {
        _scroll.jumpTo(_scroll.position.maxScrollExtent);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final isLive = context.read<AssistantBloc>().isLive;
    return Dialog(
      backgroundColor: colors.surface,
      insetPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      constraints: const BoxConstraints(maxWidth: 470, maxHeight: 620),
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  Expanded(
                    child: Semantics(
                      container: true,
                      namesRoute: true,
                      headingLevel: 2,
                      child: Text(
                        'Ask my portfolio',
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Close assistant',
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Semantics(
                container: true,
                child: Text(
                  isLive
                      ? 'Answers are grounded in this portfolio.'
                      : 'Curated answers only. Live AI is not configured.',
                ),
              ),
            ),
            const SizedBox(height: 10),
            const Divider(height: 1, indent: 16, endIndent: 16),
            Expanded(
              child: BlocConsumer<AssistantBloc, AssistantState>(
                listener: (_, state) => _followLatest(state),
                builder: (context, state) {
                  if (state.turns.isEmpty) {
                    return ListView(
                      controller: _scroll,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 12,
                      ),
                      children: [
                        for (final question in suggestedQuestions.keys)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: Align(
                              alignment: Alignment.centerLeft,
                              child: OutlinedButton(
                                style: OutlinedButton.styleFrom(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 14,
                                    vertical: 12,
                                  ),
                                  minimumSize: const Size(48, 44),
                                ),
                                onPressed: () => _send(question),
                                child: Text(question),
                              ),
                            ),
                          ),
                      ],
                    );
                  }
                  return ListView.builder(
                    controller: _scroll,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                    itemCount: state.turns.length + 1,
                    itemBuilder: (context, index) {
                      if (index < state.turns.length) {
                        return _TranscriptTurn(turn: state.turns[index]);
                      }
                      if (state.busy) {
                        return Semantics(
                          liveRegion: true,
                          child: const Padding(
                            padding: EdgeInsets.all(10),
                            child: Text('Preparing an answer…'),
                          ),
                        );
                      }
                      final error = state.error;
                      if (error == null) return const SizedBox.shrink();
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Semantics(liveRegion: true, child: Text(error)),
                          TextButton(
                            onPressed: () => context.read<AssistantBloc>().add(
                              const RetryAssistant(),
                            ),
                            child: const Text('Retry'),
                          ),
                        ],
                      );
                    },
                  );
                },
              ),
            ),
            const Divider(height: 1, indent: 16, endIndent: 16),
            const SizedBox(height: 10),
            if (isLive)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: BlocSelector<AssistantBloc, AssistantState, bool>(
                  selector: (state) => state.busy,
                  builder: (context, busy) => Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _input,
                          maxLength: assistantQuestionLimit,
                          textInputAction: TextInputAction.send,
                          decoration: const InputDecoration(
                            labelText: 'Your question',
                            border: OutlineInputBorder(),
                            counterText: '',
                          ),
                          onSubmitted: _send,
                        ),
                      ),
                      const SizedBox(width: 6),
                      IconButton(
                        tooltip: 'Send question',
                        onPressed: busy ? null : () => _send(_input.text),
                        icon: const Icon(Icons.send_outlined),
                      ),
                    ],
                  ),
                ),
              )
            else
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: BlocSelector<AssistantBloc, AssistantState, bool>(
                  selector: (state) => state.turns.isNotEmpty,
                  builder: (context, hasTurns) => hasTurns
                      ? PopupMenuButton<String>(
                          tooltip: 'Choose another question',
                          onSelected: _send,
                          itemBuilder: (_) => [
                            for (final question in suggestedQuestions.keys)
                              PopupMenuItem(
                                value: question,
                                child: Text(question),
                              ),
                          ],
                          child: const Padding(
                            padding: EdgeInsets.all(12),
                            child: Text('Choose another question'),
                          ),
                        )
                      : const SizedBox.shrink(),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _TranscriptTurn extends StatelessWidget {
  const _TranscriptTurn({required this.turn});
  final ChatTurn turn;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final sources = turn.parts
        .map((part) => part.sourceId)
        .whereType<String>()
        .toSet();
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Align(
            alignment: Alignment.centerRight,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: colors.surfaceContainerHigh,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Text(turn.question),
              ),
            ),
          ),
          for (final part in turn.parts)
            Padding(
              padding: const EdgeInsets.only(top: 9),
              child: Text(part.text),
            ),
          if (sources.isNotEmpty)
            Wrap(
              children: [
                if (sources.contains('contact')) ...[
                  ExternalLink(
                    label: portfolioContact.email,
                    copyText: portfolioContact.email,
                    icon: Icons.email_outlined,
                  ),
                  if (portfolioContact.phone case final phone?)
                    ExternalLink(
                      label: phone,
                      copyText: phone,
                      icon: Icons.phone_outlined,
                    ),
                  ExternalLink(
                    label: 'GitHub',
                    url: portfolioIdentity.githubUrl,
                  ),
                  if (portfolioContact.linkedinUrl case final linkedinUrl?)
                    ExternalLink(label: 'LinkedIn', url: linkedinUrl),
                ],
                for (final project in personalProjects)
                  if (sources.contains(project.slug) ||
                      sources.contains('work'))
                    TextButton(
                      onPressed: () {
                        final router = GoRouter.of(context);
                        Navigator.of(context).pop();
                        router.goNamed(
                          'project',
                          pathParameters: {'slug': project.slug},
                        );
                      },
                      child: Text(project.name),
                    ),
              ],
            ),
        ],
      ),
    );
  }
}
