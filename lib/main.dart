import 'package:material_ui/material_ui.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';

import 'game.dart';
import 'scene.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const SkateRushApp());
}

class SkateRushApp extends StatelessWidget {
  const SkateRushApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Skate Rush',
    debugShowCheckedModeBanner: false,
    theme: ThemeData(
      brightness: Brightness.dark,
      scaffoldBackgroundColor: ink,
      colorScheme: ColorScheme.fromSeed(
        seedColor: mint,
        brightness: Brightness.dark,
      ),
      useMaterial3: true,
    ),
    home: const GameScreen(),
  );
}

class GameScreen extends StatefulWidget {
  const GameScreen({super.key});

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  final game = SkateGame();
  late final Ticker ticker;
  Duration? last;
  double visualTime = 0;
  Offset? dragStart;
  int best = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    ticker = createTicker(tick)..start();
  }

  void tick(Duration elapsed) {
    final previous = last;
    last = elapsed;
    if (previous == null) return;
    final dt = ((elapsed - previous).inMicroseconds / 1000000).clamp(0.0, .1);
    if (game.phase == RunPhase.paused) return;
    setState(() {
      visualTime += dt;
      final wasPlaying = game.phase == RunPhase.playing;
      game.update(dt);
      if (wasPlaying && game.phase == RunPhase.gameOver && game.score > best) {
        best = game.score;
      }
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed && game.phase == RunPhase.playing) {
      setState(game.pause);
    }
    last = null;
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    ticker.dispose();
    super.dispose();
  }

  void start() => setState(game.start);
  void togglePause() => setState(() {
    if (game.phase == RunPhase.playing) {
      game.pause();
    } else if (game.phase == RunPhase.paused) {
      game.resume();
      last = null;
    }
  });

  KeyEventResult handleKey(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent) return KeyEventResult.ignored;
    final key = event.logicalKey;
    if (key == LogicalKeyboardKey.enter && game.phase != RunPhase.playing) {
      if (game.phase == RunPhase.paused) {
        togglePause();
      } else {
        start();
      }
    } else if (key == LogicalKeyboardKey.escape ||
        key == LogicalKeyboardKey.keyP) {
      togglePause();
    } else if (key == LogicalKeyboardKey.arrowLeft ||
        key == LogicalKeyboardKey.keyA) {
      game.move(-1);
    } else if (key == LogicalKeyboardKey.arrowRight ||
        key == LogicalKeyboardKey.keyD) {
      game.move(1);
    } else if (key == LogicalKeyboardKey.arrowUp ||
        key == LogicalKeyboardKey.space) {
      game.ollie();
    } else if (key == LogicalKeyboardKey.arrowDown ||
        key == LogicalKeyboardKey.keyS) {
      game.crouch();
    } else {
      return KeyEventResult.ignored;
    }
    return KeyEventResult.handled;
  }

  void finishDrag(DragEndDetails details) {
    final start = dragStart;
    dragStart = null;
    if (start == null) return;
    // Pan end reports velocity only, so the last position is tracked below.
    final delta = dragDelta;
    if (delta.distance < 22) return;
    if (delta.dy.abs() > delta.dx.abs()) {
      if (delta.dy < 0) {
        game.ollie();
      } else {
        game.crouch();
      }
    } else {
      game.move(delta.dx < 0 ? -1 : 1);
    }
  }

  Offset dragDelta = Offset.zero;

  @override
  Widget build(BuildContext context) {
    final phase = game.phase;
    return Focus(
      autofocus: true,
      onKeyEvent: handleKey,
      child: Scaffold(
        body: LayoutBuilder(
          builder: (context, constraints) {
            final compact = constraints.maxHeight < 500;
            return Stack(
              fit: StackFit.expand,
              children: [
                GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTapUp: (d) => game.move(
                    d.localPosition.dx < constraints.maxWidth / 2 ? -1 : 1,
                  ),
                  onPanStart: (d) {
                    dragStart = d.localPosition;
                    dragDelta = Offset.zero;
                  },
                  onPanUpdate: (d) {
                    if (dragStart != null) {
                      dragDelta = d.localPosition - dragStart!;
                    }
                  },
                  onPanEnd: finishDrag,
                  onPanCancel: () => dragStart = null,
                  child: CustomPaint(painter: SkateScene(game, visualTime)),
                ),
                SafeArea(
                  child: Column(
                    children: [
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 10,
                        ),
                        child: Row(
                          children: [
                            const _BrandMark(),
                            const SizedBox(width: 9),
                            const Text(
                              'SKATE RUSH',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 17,
                                fontWeight: FontWeight.w900,
                                fontStyle: FontStyle.italic,
                                letterSpacing: -.7,
                              ),
                            ),
                            const Spacer(),
                            _Score(score: game.score),
                            if (phase == RunPhase.playing ||
                                phase == RunPhase.paused) ...[
                              const SizedBox(width: 8),
                              IconButton.filled(
                                tooltip: phase == RunPhase.paused
                                    ? 'Resume'
                                    : 'Pause',
                                onPressed: togglePause,
                                style: IconButton.styleFrom(
                                  backgroundColor: ink.withValues(alpha: .82),
                                ),
                                icon: Icon(
                                  phase == RunPhase.paused
                                      ? Icons.play_arrow
                                      : Icons.pause,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      const Spacer(),
                      if (phase == RunPhase.playing)
                        Padding(
                          padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                          child: _Controls(
                            onLeft: () => game.move(-1),
                            onRight: () => game.move(1),
                            onJump: game.ollie,
                            onCrouch: game.crouch,
                          ),
                        )
                      else
                        const Padding(
                          padding: EdgeInsets.all(12),
                          child: Text(
                            'TAP TO STEER  •  SWIPE UP / DOWN',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: cream,
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 1.1,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                if (phase != RunPhase.playing)
                  Align(
                    alignment: const Alignment(0, -.18),
                    child: SingleChildScrollView(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 350),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          child: _Menu(
                            phase: phase,
                            score: game.score,
                            best: best,
                            compact: compact,
                            onAction: phase == RunPhase.paused
                                ? togglePause
                                : start,
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _BrandMark extends StatelessWidget {
  const _BrandMark();

  @override
  Widget build(BuildContext context) => Container(
    width: 35,
    height: 35,
    decoration: BoxDecoration(
      color: mint,
      borderRadius: BorderRadius.circular(11),
    ),
    child: const Icon(Icons.bolt_rounded, color: ink, size: 26),
  );
}

class _Score extends StatelessWidget {
  const _Score({required this.score});
  final int score;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 7),
    decoration: BoxDecoration(
      color: ink.withValues(alpha: .82),
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: Colors.white24),
    ),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Text(
          'SCORE',
          style: TextStyle(
            color: mint,
            fontSize: 9,
            fontWeight: FontWeight.w800,
            letterSpacing: 1.2,
          ),
        ),
        Text(
          score.toString(),
          style: const TextStyle(
            fontSize: 19,
            fontWeight: FontWeight.w900,
            height: 1.1,
          ),
        ),
      ],
    ),
  );
}

class _Menu extends StatelessWidget {
  const _Menu({
    required this.phase,
    required this.score,
    required this.best,
    required this.compact,
    required this.onAction,
  });
  final RunPhase phase;
  final int score;
  final int best;
  final bool compact;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) {
    final ready = phase == RunPhase.ready;
    final paused = phase == RunPhase.paused;
    return Container(
      padding: EdgeInsets.all(compact ? 14 : 22),
      decoration: BoxDecoration(
        color: ink.withValues(alpha: .94),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Colors.white24),
        boxShadow: const [
          BoxShadow(
            color: Colors.black38,
            blurRadius: 24,
            offset: Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            ready
                ? 'CITY CIRCUIT'
                : paused
                ? 'RUN PAUSED'
                : 'RUN ENDED',
            style: const TextStyle(
              color: mint,
              fontSize: 11,
              fontWeight: FontWeight.w900,
              letterSpacing: 2,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            ready
                ? 'SKATE RUSH'
                : paused
                ? 'PAUSED'
                : 'WIPEOUT',
            style: TextStyle(
              color: cream,
              fontSize: compact ? 29 : 38,
              height: 1,
              fontStyle: FontStyle.italic,
              fontWeight: FontWeight.w900,
              letterSpacing: -2,
            ),
          ),
          SizedBox(height: compact ? 7 : 12),
          Text(
            ready
                ? 'Change lanes. Ollie over crates. Duck under gates.'
                : paused
                ? 'Your run is waiting.'
                : 'Score $score  •  Best $best',
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: Colors.white70,
              fontSize: 14,
              height: 1.35,
            ),
          ),
          SizedBox(height: compact ? 9 : 16),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: onAction,
              style: FilledButton.styleFrom(
                backgroundColor: mint,
                foregroundColor: ink,
                padding: const EdgeInsets.symmetric(vertical: 13),
              ),
              icon: const Icon(Icons.play_arrow_rounded),
              label: Text(
                ready
                    ? 'START RUN'
                    : paused
                    ? 'RESUME'
                    : 'RIDE AGAIN',
                style: const TextStyle(
                  fontWeight: FontWeight.w900,
                  letterSpacing: .8,
                ),
              ),
            ),
          ),
          if (ready && !compact) ...[
            const SizedBox(height: 8),
            const Text(
              'Keyboard  ← → ↑ ↓  /  WASD',
              style: TextStyle(color: Colors.white54, fontSize: 11),
            ),
          ],
        ],
      ),
    );
  }
}

class _Controls extends StatelessWidget {
  const _Controls({
    required this.onLeft,
    required this.onRight,
    required this.onJump,
    required this.onCrouch,
  });
  final VoidCallback onLeft, onRight, onJump, onCrouch;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisAlignment: MainAxisAlignment.center,
    children: [
      _button(Icons.chevron_left_rounded, 'Left', onLeft),
      _button(Icons.keyboard_arrow_up_rounded, 'Ollie', onJump),
      _button(Icons.keyboard_arrow_down_rounded, 'Crouch', onCrouch),
      _button(Icons.chevron_right_rounded, 'Right', onRight),
    ],
  );

  Widget _button(IconData icon, String label, VoidCallback action) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 4),
    child: Tooltip(
      message: label,
      child: IconButton.filled(
        onPressed: action,
        style: IconButton.styleFrom(
          backgroundColor: ink.withValues(alpha: .78),
          foregroundColor: mint,
          minimumSize: const Size(48, 48),
        ),
        icon: Icon(icon),
      ),
    ),
  );
}
