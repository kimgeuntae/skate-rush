import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:skate_rush/game.dart';

void main() {
  test('movement is smooth and bounded to three lanes', () {
    final game = SkateGame(random: Random(1))..start();
    game.move(-1);
    expect(game.targetLane, 0);
    expect(game.lane, 1);
    game.update(.05);
    expect(game.lane, inExclusiveRange(0, 1));
    game.move(-1);
    expect(game.targetLane, 0);
    for (int i = 0; i < 20; i++) {
      game.update(.05);
    }
    expect(game.lane, 0);
  });

  test('low boxes require an ollie and high boxes require a crouch', () {
    for (final kind in ObstacleKind.values) {
      final hit = SkateGame()..start();
      hit.obstacles
        ..clear()
        ..add(Obstacle(1, kind, 0));
      hit.update(.01);
      expect(hit.phase, RunPhase.gameOver);

      final safe = SkateGame(random: Random(1))..start();
      final box = Obstacle(1, kind, 0);
      safe.obstacles
        ..clear()
        ..add(box);
      if (kind == ObstacleKind.low) {
        safe.ollie();
      } else {
        safe.crouch();
      }
      // Put the action in its effective interval.
      for (int i = 0; i < 20; i++) {
        box.z = 50;
        safe.update(.01);
      }
      box.z = 0;
      safe.update(.01);
      expect(safe.phase, RunPhase.playing);
    }
  });

  test('rows leave an open lane and speed rises over time', () {
    final game = SkateGame(random: Random(9))..start();
    // Keep the player in an unused lane as the simulation advances.
    for (int i = 0; i < 2000 && game.phase == RunPhase.playing; i++) {
      final rows = <double, Set<int>>{};
      for (final obstacle in game.obstacles) {
        rows.putIfAbsent(obstacle.z, () => <int>{}).add(obstacle.lane);
      }
      expect(rows.values.every((lanes) => lanes.length <= 2), isTrue);
      // Isolate generation from collisions.
      game.obstacles.removeWhere((o) => o.z.abs() < 4);
      game.update(.05);
    }
    expect(game.speed, greaterThan(18));
    expect(game.speed, lessThanOrEqualTo(36));
  });

  test('pause freezes simulation and restart clears state', () {
    final game = SkateGame()..start();
    game.update(.1);
    game.pause();
    final distance = game.distance;
    game.update(1);
    expect(game.distance, distance);
    game.resume();
    game.update(.1);
    expect(game.distance, greaterThan(distance));
    game.start();
    expect(game.distance, 0);
    expect(game.targetLane, 1);
  });
}
