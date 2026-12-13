import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' show ImageFilter;

import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/widgets/motion_preferences.dart';
import '../../../shared/content/portfolio_content.dart';
import '../../../shared/widgets/copy_to_clipboard.dart';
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
  static const _teaserDuration = Duration(seconds: 8);
  static const _teaserInterval = Duration(minutes: 1);

  late final _orbit = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 5),
  );
  Timer? _teaserTimer;
  bool _showTeaser = false;
  bool _hasShownTeaser = false;
  bool _routeVisible = false;

  void _scheduleTeaser(Duration delay) {
    _teaserTimer = Timer(delay, () {
      _hasShownTeaser = true;
      setState(() => _showTeaser = true);
      _teaserTimer = Timer(_teaserDuration, () {
        setState(() => _showTeaser = false);
        _scheduleTeaser(_teaserInterval - _teaserDuration);
      });
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final routeVisible = ModalRoute.isCurrentOf(context) ?? true;
    if (routeVisible != _routeVisible) {
      _routeVisible = routeVisible;
      _teaserTimer?.cancel();
      _showTeaser = false;
      if (routeVisible && !context.read<AssistantBloc>().hasOpenedChat) {
        _scheduleTeaser(
          _hasShownTeaser ? _teaserInterval : const Duration(seconds: 6),
        );
      }
    }
    if (prefersReducedMotion(context)) {
      _orbit.reset();
    } else if (!_orbit.isAnimating) {
      _orbit.repeat();
    }
  }

  @override
  void dispose() {
    _teaserTimer?.cancel();
    _orbit.dispose();
    super.dispose();
  }

  void _openChat(bool reduceMotion) {
    context.read<AssistantBloc>().markChatOpened();
    _teaserTimer?.cancel();
    if (_showTeaser) setState(() => _showTeaser = false);
    showDialog<void>(
      context: context,
      animationStyle: reduceMotion ? AnimationStyle.noAnimation : null,
      barrierColor: const Color(0x9905101B),
      builder: (dialogContext) {
        final blur = MediaQuery.sizeOf(dialogContext).width < 640 ? 5.0 : 7.0;
        return BackdropFilter(
          filter: ImageFilter.blur(sigmaX: blur, sigmaY: blur),
          child: const _AssistantDialog(),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final reduceMotion = prefersReducedMotion(context);
    return SizedBox.square(
      dimension: 92,
      child: Stack(
        fit: StackFit.expand,
        clipBehavior: Clip.none,
        children: [
          Center(
            child: FloatingActionButton(
              heroTag: null,
              tooltip: 'Ask Saro',
              shape: const CircleBorder(),
              clipBehavior: Clip.antiAlias,
              onPressed: () => _openChat(reduceMotion),
              child: Image.asset(
                'assets/agent_logo_button.png',
                width: 56,
                height: 56,
                fit: BoxFit.cover,
                excludeFromSemantics: true,
              ),
            ),
          ),
          IgnorePointer(
            child: RepaintBoundary(
              child: CustomPaint(
                painter: _SparkleOrbit(
                  reduceMotion ? const AlwaysStoppedAnimation(0.0) : _orbit,
                  colors.brightness == Brightness.light
                      ? const Color(0xff00698f)
                      : const Color(0xff48d9ff),
                ),
              ),
            ),
          ),
          if (_showTeaser)
            Positioned(
              bottom: 77,
              right: 3,
              width: math.min(234, MediaQuery.sizeOf(context).width - 40),
              child: const IgnorePointer(child: _SaroTeaser()),
            ),
        ],
      ),
    );
  }
}

class _SaroTeaser extends StatelessWidget {
  const _SaroTeaser();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final outline = colors.primary.withValues(alpha: 0.55);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Material(
          color: colors.surfaceContainerHigh,
          elevation: 5,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(22),
            side: BorderSide(color: outline),
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(13, 11, 14, 12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.auto_awesome, color: colors.primary, size: 17),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Hi, I’m Saro!', style: theme.textTheme.titleSmall),
                      const SizedBox(height: 3),
                      Text(
                        'Curious about Saran’s work? Ask me what he built and why.',
                        style: theme.textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        for (final (size, inset) in [(12.0, 30.0), (8.0, 39.0)])
          Padding(
            padding: EdgeInsets.only(top: 2, right: inset),
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: colors.primary,
                shape: BoxShape.circle,
                border: Border.all(color: colors.surfaceContainerHigh),
              ),
              child: SizedBox.square(dimension: size),
            ),
          ),
      ],
    );
  }
}

class _SparkleOrbit extends CustomPainter {
  _SparkleOrbit(this.animation, this.color) : super(repaint: animation);

  final Animation<double> animation;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final accent = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 2.4;
    final paint = Paint();
    const radius = 5.0;
    final glint = Path()
      ..moveTo(radius, 0)
      ..quadraticBezierTo(1.0, 1.0, 0, radius)
      ..quadraticBezierTo(-1.0, 1.0, -radius, 0)
      ..quadraticBezierTo(-1.0, -1.0, 0, -radius)
      ..quadraticBezierTo(1.0, -1.0, radius, 0)
      ..close();
    const turn = 2 * math.pi;

    void drawRing(double orbitRadius, int stars, double rotation) {
      final orbit = Rect.fromCircle(center: center, radius: orbitRadius);
      accent.color = color.withValues(alpha: 0.56);
      canvas.drawCircle(center, orbitRadius, accent);
      for (var i = 0; i < stars; i++) {
        final angle = rotation + i * turn / stars;
        final origin =
            center + Offset(math.cos(angle), math.sin(angle)) * orbitRadius;
        accent.color = color.withValues(alpha: 0.72);
        canvas.drawArc(orbit, angle - 0.25, 0.50, false, accent);
        paint.color = color.withValues(alpha: 0.16);
        canvas.drawCircle(origin, radius * 0.70, paint);
        paint.color = color;
        canvas.save();
        canvas.translate(origin.dx, origin.dy);
        canvas.drawPath(glint, paint);
        paint.color = const Color(0xffe8faff);
        canvas.drawCircle(Offset.zero, radius * 0.15, paint);
        canvas.restore();
      }
    }

    drawRing(28.5, 2, -animation.value * turn);
    drawRing(32.5, 3, animation.value * turn - math.pi / 2);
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
  late final _input = TextEditingController()..addListener(_followComposerEnd);
  final _inputFocus = FocusNode();
  final _inputScroll = ScrollController();
  final _scroll = ScrollController();

  bool get _caretAtComposerEnd {
    final value = _input.value;
    return _inputFocus.hasFocus &&
        value.text.isNotEmpty &&
        value.selection.isCollapsed &&
        value.selection.extentOffset == value.text.length &&
        value.composing.isCollapsed;
  }

  void _followComposerEnd() {
    if (!_caretAtComposerEnd) return;
    // Wait for EditableText to lay out the wrapped lines and update its extent.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_inputScroll.hasClients || !_caretAtComposerEnd) return;
      final position = _inputScroll.position;
      if (position.haveDimensions && position.extentAfter > 0) {
        _inputScroll.jumpTo(position.maxScrollExtent);
      }
    });
  }

  @override
  void dispose() {
    _input.dispose();
    _inputFocus.dispose();
    _inputScroll.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _send(String text) {
    final bloc = context.read<AssistantBloc>();
    if (text.trim().isEmpty ||
        text.trim().length > assistantQuestionLimit ||
        bloc.state.busy) {
      return;
    }
    bloc.add(AskAssistant(text));
    _input.clear();
  }

  void _followLatest(AssistantState state) {
    final atEnd = !_scroll.hasClients || _scroll.position.extentAfter < 80;
    if (!atEnd || state.turns.isEmpty) return;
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
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(28),
        side: BorderSide(
          color: colors.primary.withValues(alpha: 0.65),
          width: 2,
        ),
      ),
      insetPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      constraints: const BoxConstraints(maxWidth: 580, maxHeight: 680),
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
                  CircleAvatar(
                    radius: 18,
                    backgroundColor: colors.surfaceContainerHighest,
                    foregroundImage: const AssetImage(
                      'assets/agent_logo_button.png',
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Semantics(
                      container: true,
                      namesRoute: true,
                      headingLevel: 2,
                      child: Text(
                        'Saro',
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                    ),
                  ),
                  BlocSelector<AssistantBloc, AssistantState, bool>(
                    selector: (state) => state.turns.isNotEmpty && !state.busy,
                    builder: (context, showSuggestions) {
                      if (!showSuggestions) return const SizedBox.shrink();
                      return PopupMenuButton<String>(
                        tooltip: 'Suggested questions',
                        icon: const Icon(Icons.tips_and_updates_outlined),
                        onSelected: _send,
                        itemBuilder: (_) => [
                          for (final question in suggestedQuestions.keys)
                            PopupMenuItem(
                              value: question,
                              child: Text(question),
                            ),
                        ],
                      );
                    },
                  ),
                  IconButton(
                    tooltip: 'New conversation',
                    onPressed: () {
                      _input.clear();
                      context.read<AssistantBloc>().add(const ResetAssistant());
                    },
                    icon: const Icon(Icons.add_comment_outlined),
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
                      ? 'AI mode · Answers use verified portfolio facts'
                      : 'Offline mode · Saved portfolio answers',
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
                        const SizedBox(height: 16),
                        Text(
                          'Hi, I’m Saro.',
                          style: Theme.of(context).textTheme.headlineSmall,
                        ),
                        const Padding(
                          padding: EdgeInsets.only(top: 8, bottom: 20),
                          child: Text(
                            'Explore Saran’s projects, Flutter experience, or ways to get in touch. Type a question or start here.',
                          ),
                        ),
                        for (final question in suggestedQuestions.keys.take(4))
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
                          if (isLive)
                            TextButton(
                              onPressed: () => context
                                  .read<AssistantBloc>()
                                  .add(const RetryAssistant(offline: true)),
                              child: const Text('Try offline'),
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
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: BlocSelector<AssistantBloc, AssistantState, bool>(
                selector: (state) => state.busy,
                builder: (context, busy) => Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Expanded(
                      child: Focus(
                        onKeyEvent: (_, event) {
                          final keyboard = HardwareKeyboard.instance;
                          if (event is! KeyDownEvent ||
                              (event.logicalKey != LogicalKeyboardKey.enter &&
                                  event.logicalKey !=
                                      LogicalKeyboardKey.numpadEnter) ||
                              keyboard.isShiftPressed ||
                              (_input.value.composing.isValid &&
                                  !_input.value.composing.isCollapsed)) {
                            return KeyEventResult.ignored;
                          }
                          _send(_input.text);
                          return KeyEventResult.handled;
                        },
                        child: ScrollConfiguration(
                          behavior: const _ComposerScrollBehavior(),
                          child: TextField(
                            controller: _input,
                            scrollController: _inputScroll,
                            focusNode: _inputFocus,
                            minLines: 1,
                            maxLines: 3,
                            maxLength: assistantQuestionLimit,
                            textInputAction: TextInputAction.newline,
                            decoration: const InputDecoration(
                              labelText: 'Ask Saro',
                              border: OutlineInputBorder(),
                              counterText: '',
                              contentPadding: EdgeInsets.fromLTRB(12, 12, 2, 2),
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    ValueListenableBuilder(
                      valueListenable: _input,
                      builder: (context, value, _) => IconButton.filled(
                        tooltip: 'Send question',
                        onPressed: busy || _input.text.trim().isEmpty
                            ? null
                            : () {
                                _send(_input.text);
                                _inputFocus.unfocus();
                              },
                        icon: const Icon(Icons.send_outlined),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ComposerScrollBehavior extends MaterialScrollBehavior {
  const _ComposerScrollBehavior();

  @override
  Widget buildScrollbar(
    BuildContext context,
    Widget child,
    ScrollableDetails details,
  ) => Scrollbar(
    controller: details.controller,
    child: Padding(padding: const EdgeInsets.only(right: 8), child: child),
  );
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
          if (turn.parts.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Text(
                turn.offline ? 'Saro · Offline answer' : 'Saro',
                style: Theme.of(context).textTheme.labelLarge,
              ),
            ),
          for (final part in turn.parts)
            Padding(
              padding: const EdgeInsets.only(top: 9),
              child: SelectableText(part.text),
            ),
          if (turn.completed)
            Align(
              alignment: Alignment.centerLeft,
              child: _CopyAnswer(
                key: ObjectKey(turn.parts),
                text: turn.parts.map((part) => part.text).join('\n\n'),
              ),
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

class _CopyAnswer extends StatefulWidget {
  const _CopyAnswer({super.key, required this.text});

  final String text;

  @override
  State<_CopyAnswer> createState() => _CopyAnswerState();
}

class _CopyAnswerState extends State<_CopyAnswer> {
  String? _feedback;

  Future<void> _copy() async {
    final copied = await copyToClipboard(widget.text);
    final feedback = copied
        ? 'Answer copied'
        : 'Select the answer text to copy it manually.';
    if (mounted) setState(() => _feedback = feedback);
  }

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      IconButton(
        tooltip: 'Copy answer',
        onPressed: _copy,
        icon: const Icon(Icons.copy_outlined, size: 18),
      ),
      if (_feedback case final feedback?)
        Flexible(child: Semantics(liveRegion: true, child: Text(feedback))),
    ],
  );
}
