import 'dart:math';

enum ObstacleKind { low, high }

enum RunPhase { ready, playing, paused, gameOver }

class Obstacle {
  Obstacle(this.lane, this.kind, this.z);
  final int lane;
  final ObstacleKind kind;
  double z;
  bool passed = false;
}

/// Simulation coordinates are independent of screen size and frame rate.
class SkateGame {
  SkateGame({Random? random}) : _random = random ?? Random();
  final Random _random;
  final List<Obstacle> obstacles = [];
  RunPhase phase = RunPhase.ready;
  int targetLane = 1;
  double lane = 1;
  double jumpTime = 0;
  double crouchTime = 0;
  double distance = 0;
  double speed = 18;
  double _nextRow = 62;
  int cleared = 0;
  static const jumpDuration = .86;
  static const crouchDuration = 1.0;

  double get jumpHeight => jumpTime > 0
      ? sin(pi * (1 - jumpTime / jumpDuration)).clamp(0.0, 1.0)
      : 0;
  double get crouchAmount => crouchTime > 0
      ? min(1.0, min((crouchDuration - crouchTime) * 10, crouchTime * 7))
      : 0;
  int get score => (distance * 2).floor() + cleared * 25;

  void start() {
    obstacles.clear();
    targetLane = 1;
    lane = 1;
    jumpTime = crouchTime = distance = 0;
    speed = 18;
    cleared = 0;
    _nextRow = 42;
    phase = RunPhase.playing;
    _spawnRows();
  }

  void pause() {
    if (phase == RunPhase.playing) phase = RunPhase.paused;
  }

  void resume() {
    if (phase == RunPhase.paused) phase = RunPhase.playing;
  }

  void move(int direction) {
    if (phase != RunPhase.playing) return;
    targetLane = (targetLane + direction).clamp(0, 2);
  }

  void ollie() {
    if (phase != RunPhase.playing || jumpTime > 0) return;
    crouchTime = 0;
    jumpTime = jumpDuration;
  }

  void crouch() {
    if (phase != RunPhase.playing || jumpTime > 0) return;
    crouchTime = crouchDuration;
  }

  void _spawnRows() {
    while (_nextRow < 110) {
      final lanes = [0, 1, 2]..shuffle(_random);
      // At most two lanes are blocked. Rows are spaced beyond the time
      // needed to switch across both lanes at maximum speed.
      final count = distance > 100 && _random.nextDouble() < .52 ? 2 : 1;
      for (final l in lanes.take(count)) {
        obstacles.add(
          Obstacle(
            l,
            _random.nextBool() ? ObstacleKind.low : ObstacleKind.high,
            _nextRow,
          ),
        );
      }
      _nextRow += max(29.0, speed * 1.05) + _random.nextDouble() * 7;
    }
  }

  void update(double dt) {
    if (phase != RunPhase.playing) return;
    // Substeps keep collision checks reliable after a slow frame.
    var remaining = dt.clamp(0.0, .1);
    while (remaining > 0 && phase == RunPhase.playing) {
      final step = min(remaining, .01);
      _step(step);
      remaining -= step;
    }
  }

  void _step(double dt) {
    final delta = targetLane - lane;
    lane += delta.clamp(-dt * 5.5, dt * 5.5);
    jumpTime = max(0, jumpTime - dt);
    crouchTime = max(0, crouchTime - dt);
    speed = min(36, 18 + distance / 95);
    final travel = speed * dt;
    distance += travel;
    _nextRow -= travel;
    for (final o in obstacles) {
      o.z -= travel;
      if (!o.passed && o.z < -1.7) {
        o.passed = true;
        cleared++;
      }
      if (o.z.abs() <= 1.7 && (lane - o.lane).abs() < .36) {
        final safe = o.kind == ObstacleKind.low
            ? jumpHeight > .48
            : crouchAmount > .72;
        if (!safe) {
          phase = RunPhase.gameOver;
          return;
        }
      }
    }
    obstacles.removeWhere((o) => o.z < -12);
    _spawnRows();
  }
}
