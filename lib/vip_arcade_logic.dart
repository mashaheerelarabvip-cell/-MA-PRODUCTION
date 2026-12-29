import 'dart:math';

enum ArcadeDirection { up, down, left, right }

int? gridDestination(int cell, ArcadeDirection direction, int width, int height, [int distance = 1]) {
  final x = cell % width, y = cell ~/ width;
  final nx = x + (direction == ArcadeDirection.left ? -distance : direction == ArcadeDirection.right ? distance : 0);
  final ny = y + (direction == ArcadeDirection.up ? -distance : direction == ArcadeDirection.down ? distance : 0);
  if (nx < 0 || nx >= width || ny < 0 || ny >= height) return null;
  return ny * width + nx;
}

bool opposite(ArcadeDirection a, ArcadeDirection b) =>
    (a == ArcadeDirection.up && b == ArcadeDirection.down) ||
    (a == ArcadeDirection.down && b == ArcadeDirection.up) ||
    (a == ArcadeDirection.left && b == ArcadeDirection.right) ||
    (a == ArcadeDirection.right && b == ArcadeDirection.left);

class ArcadeMemory {
  static List<int> deck(Random random) => [for (int i = 0; i < 6; i++) ...[i, i]]..shuffle(random);
  static bool match(List<int> deck, int a, int b) =>
      a >= 0 && b >= 0 && a < deck.length && b < deck.length && a != b && deck[a] == deck[b];
}

class ArcadePuzzle {
  static const goal = [1, 2, 3, 4, 5, 6, 7, 8, 0];
  static bool solved(List<int> tiles) => tiles.length == 9 && List.generate(9, (i) => tiles[i] == goal[i]).every((v) => v);
  static bool adjacent(int a, int b) => a >= 0 && a < 9 && b >= 0 && b < 9 &&
      ((a % 3 - b % 3).abs() + (a ~/ 3 - b ~/ 3).abs() == 1);
  static List<int>? move(List<int> tiles, int tile) {
    if (tiles.length != 9 || tile < 0 || tile >= 9) return null;
    final blank = tiles.indexOf(0);
    if (!adjacent(tile, blank)) return null;
    final next = List<int>.of(tiles);
    next[blank] = tiles[tile];
    next[tile] = 0;
    return next;
  }
  static List<int> shuffle(Random random) {
    var tiles = List<int>.of(goal);
    int previous = -1;
    for (int i = 0; i < 36; i++) {
      final blank = tiles.indexOf(0);
      final options = [for (int j = 0; j < 9; j++) if (adjacent(j, blank) && j != previous) j];
      final chosen = options[random.nextInt(options.length)];
      tiles = move(tiles, chosen)!;
      previous = blank;
    }
    if (solved(tiles)) tiles = move(tiles, 7)!;
    return tiles;
  }
}

class ArcadeSnake {
  static const size = 10;
  final List<int> body;
  final int? food;
  final ArcadeDirection direction;
  final int score;
  final bool ended;
  const ArcadeSnake({required this.body, required this.food, required this.direction, this.score = 0, this.ended = false});
  factory ArcadeSnake.start(Random random) {
    const body = [54, 53, 52];
    return ArcadeSnake(body: body, food: foodFor(body, random), direction: ArcadeDirection.right);
  }
  static int? foodFor(List<int> body, Random random) {
    final free = [for (int i = 0; i < size * size; i++) if (!body.contains(i)) i];
    return free.isEmpty ? null : free[random.nextInt(free.length)];
  }
  ArcadeSnake step(ArcadeDirection requested, Random random) {
    if (ended) return this;
    final nextDirection = opposite(direction, requested) ? direction : requested;
    final head = gridDestination(body.first, nextDirection, size, size);
    final grow = head != null && head == food;
    final occupied = grow ? body : body.take(body.length - 1);
    if (head == null || occupied.contains(head)) {
      return ArcadeSnake(body: body, food: food, direction: nextDirection, score: score, ended: true);
    }
    final nextBody = [head, ...body.take(grow ? body.length : body.length - 1)];
    final nextFood = grow ? foodFor(nextBody, random) : food;
    return ArcadeSnake(body: nextBody, food: nextFood, direction: nextDirection,
      score: score + (grow ? 1 : 0), ended: nextFood == null);
  }
}

class ArcadeRace {
  static const rows = 7;
  static const finish = 28;
  final int lane, ticks;
  final List<int> obstacles;
  final bool crashed;
  const ArcadeRace({this.lane = 1, this.ticks = 0, this.obstacles = const [], this.crashed = false});
  bool get ended => crashed || ticks >= finish;
  ArcadeRace steer(int delta) {
    if (ended) return this;
    final next = (lane + delta).clamp(0, 2).toInt();
    return ArcadeRace(lane: next, ticks: ticks, obstacles: obstacles,
      crashed: obstacles.contains((rows - 1) * 3 + next));
  }
  ArcadeRace step(Random random) {
    if (ended) return this;
    final next = [for (final p in obstacles) if (p ~/ 3 < rows - 1) p + 3];
    // Spawn at most one obstacle per tick; there is always an open lane.
    if (ticks % 2 == 0) next.add(random.nextInt(3));
    return ArcadeRace(lane: lane, ticks: ticks + 1, obstacles: next,
      crashed: next.contains((rows - 1) * 3 + lane));
  }
}

class ArcadeSports {
  static bool basketHit(double power, double target) =>
      power >= 0 && power <= 1 && target >= 0 && target <= 1 && (power - target).abs() <= .11;
  static bool penaltyGoal(int shot, int keeper) =>
      shot >= 0 && shot < 3 && keeper >= 0 && keeper < 3 && shot != keeper;
}

class ArcadeAdventure {
  static const size = 5;
  static const walls = {3, 7, 11, 13, 16, 23};
  static const treasures = {10, 12, 19};
  static const exit = 4;
  static const maxMoves = 40;
  final int position, moves;
  final Set<int> collected;
  const ArcadeAdventure({this.position = 20, this.moves = 0, this.collected = const {}});
  bool get won => position == exit && collected.length == treasures.length;
  bool get ended => won || moves >= maxMoves;
  ArcadeAdventure move(ArcadeDirection direction, {bool jump = false}) {
    if (ended) return this;
    final adjacent = gridDestination(position, direction, size, size);
    if (adjacent == null) return this;
    final int? next;
    if (jump) {
      if (!walls.contains(adjacent)) return this;
      next = gridDestination(position, direction, size, size, 2);
    } else {
      next = adjacent;
    }
    if (next == null || walls.contains(next)) return this;
    return ArcadeAdventure(position: next, moves: moves + 1,
      collected: {...collected, if (treasures.contains(next)) next});
  }
}
