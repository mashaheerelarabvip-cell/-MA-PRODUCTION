import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'vip_arcade_logic.dart';

const _gold = Color(0xffe5c477);
const _board = Color(0xff381b24);
const _teal = Color(0xff087b80);

Widget _heading(String name, String instruction) => Column(children: [
  Text(name, textAlign: TextAlign.center, style: const TextStyle(color: _gold, fontSize: 22, fontWeight: FontWeight.bold)),
  const SizedBox(height: 5),
  Text(instruction, textAlign: TextAlign.center),
  const SizedBox(height: 16),
]);
Widget _status(String value, {Key? key}) => Padding(
  padding: const EdgeInsets.symmetric(vertical: 10),
  child: Text(value, key: key, textAlign: TextAlign.center,
    style: const TextStyle(color: _gold, fontSize: 17, fontWeight: FontWeight.w600)),
);
Widget _play(String label, VoidCallback? onPressed, {Key? key}) => FilledButton.icon(
  key: key, onPressed: onPressed, icon: const Icon(Icons.play_arrow), label: Text(label),
);
Widget _grid(int columns, List<Widget> children, {double maxWidth = 310, double ratio = 1}) => Directionality(
  textDirection: TextDirection.ltr,
  child: ConstrainedBox(
    constraints: BoxConstraints(maxWidth: maxWidth),
    child: GridView.count(crossAxisCount: columns, shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(), crossAxisSpacing: 4, mainAxisSpacing: 4,
      childAspectRatio: ratio, children: children),
  ),
);
Widget _cell(String value, Color color, {Key? key, VoidCallback? tap, double font = 22, String? label}) =>
  Semantics(label: label, child: Material(
    key: key, color: color, borderRadius: BorderRadius.circular(8),
    child: InkWell(onTap: tap, borderRadius: BorderRadius.circular(8), child: Center(
      child: Text(value, style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: font)),
    )),
  ));
Widget _directionPad(void Function(ArcadeDirection)? act) {
  Widget button(ArcadeDirection d, IconData icon, String label) => IconButton.filledTonal(
    key: ValueKey('arcade-dir-${d.name}'), tooltip: label, icon: Icon(icon),
    onPressed: act == null ? null : () => act(d));
  return Directionality(textDirection: TextDirection.ltr, child: Column(children: [
    button(ArcadeDirection.up, Icons.keyboard_arrow_up, 'فوق'),
    Row(mainAxisAlignment: MainAxisAlignment.center, children: [
      button(ArcadeDirection.left, Icons.keyboard_arrow_left, 'يسار'),
      const SizedBox(width: 30),
      button(ArcadeDirection.right, Icons.keyboard_arrow_right, 'يمين'),
    ]),
    button(ArcadeDirection.down, Icons.keyboard_arrow_down, 'تحت'),
  ]));
}

class ArcadeMemoryGame extends StatefulWidget {
  const ArcadeMemoryGame({super.key});
  @override State<ArcadeMemoryGame> createState() => _ArcadeMemoryGameState();
}
class _ArcadeMemoryGameState extends State<ArcadeMemoryGame> {
  final random = Random();
  static const icons = ['🎵', '⭐', '🎭', '🎬', '🎸', '💎'];
  late List<int> cards = ArcadeMemory.deck(random);
  final Set<int> found = {};
  int? first, second;
  int moves = 0;
  Timer? timer;
  void flip(int i) {
    if (second != null || found.contains(i) || first == i) return;
    setState(() {
      if (first == null) { first = i; return; }
      moves++;
      second = i;
      if (ArcadeMemory.match(cards, first!, i)) {
        found.addAll([first!, i]); first = null; second = null;
      } else {
        timer = Timer(const Duration(milliseconds: 700), () {
          if (mounted) setState(() { first = null; second = null; });
        });
      }
    });
  }
  void reset() {
    timer?.cancel();
    setState(() { cards = ArcadeMemory.deck(random); found.clear(); first = null; second = null; moves = 0; });
  }
  @override void dispose() { timer?.cancel(); super.dispose(); }
  @override Widget build(BuildContext context) => Column(children: [
    _heading('🧠 الذاكرة', 'اقلب بطاقتين وابحث عن الستة أزواج المتطابقة.'),
    _status(found.length == 12 ? 'رائع! أنهيت اللعبة في $moves محاولة.' : 'الأزواج: ${found.length ~/ 2}/6  •  المحاولات: $moves',
      key: const ValueKey('memory-status')),
    _grid(4, [for (var i = 0; i < cards.length; i++)
      _cell(found.contains(i) || first == i || second == i ? icons[cards[i]] : '؟',
        found.contains(i) ? _teal : first == i || second == i ? const Color(0xff845425) : _board,
        key: ValueKey('memory-cell-$i'), label: 'بطاقة ${i+1}',
        tap: found.length == 12 || second != null || found.contains(i) || first == i ? null : () => flip(i), font: 28),
    ]),
    const SizedBox(height: 12),
    _play('جولة جديدة', reset, key: const ValueKey('memory-reset')),
  ]);
}

class ArcadePuzzleGame extends StatefulWidget {
  const ArcadePuzzleGame({super.key});
  @override State<ArcadePuzzleGame> createState() => _ArcadePuzzleGameState();
}
class _ArcadePuzzleGameState extends State<ArcadePuzzleGame> {
  final random = Random();
  late List<int> tiles = ArcadePuzzle.shuffle(random);
  int moves = 0;
  void move(int i) {
    if (ArcadePuzzle.solved(tiles)) return;
    final next = ArcadePuzzle.move(tiles, i);
    if (next != null) setState(() { tiles = next; moves++; });
  }
  @override Widget build(BuildContext context) => Column(children: [
    _heading('🧩 ترتيب الأرقام', 'حرّك المربعات المجاورة للمكان الفارغ حتى تصبح الأرقام من 1 إلى 8 بالترتيب.'),
    _status(ArcadePuzzle.solved(tiles) ? 'أحسنت! حُلّ اللغز في $moves حركة.' : 'الحركات: $moves',
      key: const ValueKey('puzzle-status')),
    _grid(3, [for (var i = 0; i < 9; i++)
      _cell(tiles[i] == 0 ? '' : '${tiles[i]}',
        tiles[i] == 0 ? const Color(0xff190d12) : tiles[i] == i + 1 ? _teal : _board,
        key: ValueKey('puzzle-cell-$i'), label: tiles[i] == 0 ? 'فارغ' : 'رقم ${tiles[i]}',
        tap: !ArcadePuzzle.solved(tiles) && ArcadePuzzle.adjacent(i, tiles.indexOf(0)) ? () => move(i) : null, font: 32),
    ]),
    const SizedBox(height: 12),
    _play('لغز جديد', () => setState(() { tiles = ArcadePuzzle.shuffle(random); moves = 0; }), key: const ValueKey('puzzle-reset')),
  ]);
}

class ArcadeSnakeGame extends StatefulWidget {
  const ArcadeSnakeGame({super.key});
  @override State<ArcadeSnakeGame> createState() => _ArcadeSnakeGameState();
}
class _ArcadeSnakeGameState extends State<ArcadeSnakeGame> {
  final random = Random();
  late ArcadeSnake round = ArcadeSnake.start(random);
  ArcadeDirection desired = ArcadeDirection.right;
  Timer? timer;
  bool active = false;
  void start() {
    timer?.cancel();
    setState(() { round = ArcadeSnake.start(random); desired = round.direction; active = true; });
    run();
  }
  void run() {
    timer?.cancel();
    timer = Timer.periodic(const Duration(milliseconds: 420), (t) {
      if (!mounted) { t.cancel(); return; }
      setState(() {
        round = round.step(desired, random);
        desired = round.direction;
        if (round.ended) { active = false; t.cancel(); }
      });
    });
  }
  void pause() {
    if (active) { timer?.cancel(); setState(() => active = false); }
    else if (!round.ended) { setState(() => active = true); run(); }
  }
  @override void dispose() { timer?.cancel(); super.dispose(); }
  @override Widget build(BuildContext context) => Column(children: [
    _heading('🐍 الثعبان', 'وجّه الثعبان بالأسهم واجمع الثمار دون لمس الجدار أو جسمك.'),
    _status(round.ended ? 'انتهت الجولة • النقاط: ${round.score}' : 'النقاط: ${round.score}',
      key: const ValueKey('snake-status')),
    _grid(10, [for (var i = 0; i < 100; i++)
      Container(key: ValueKey('snake-cell-$i'), decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(4),
        color: round.body.first == i ? _gold : round.body.contains(i) ? _teal : round.food == i ? Colors.redAccent : _board),
        child: round.food == i ? const Center(child: Text('●', style: TextStyle(color: Colors.white, fontSize: 13))) : null),
    ], maxWidth: 290),
    _directionPad(active ? (d) { if (!opposite(round.direction,d)) desired = d; } : null),
    Wrap(alignment: WrapAlignment.center, spacing: 8, children: [
      _play('ابدأ / جولة جديدة', start, key: const ValueKey('snake-start')),
      if (!round.ended && (active || timer != null))
        OutlinedButton(onPressed: pause, child: Text(active ? 'إيقاف مؤقت' : 'متابعة')),
    ]),
  ]);
}

class ArcadeRaceGame extends StatefulWidget {
  const ArcadeRaceGame({super.key});
  @override State<ArcadeRaceGame> createState() => _ArcadeRaceGameState();
}
class _ArcadeRaceGameState extends State<ArcadeRaceGame> {
  final random = Random();
  ArcadeRace round = const ArcadeRace();
  Timer? timer;
  bool active = false;
  void start() {
    timer?.cancel();
    setState(() { round = const ArcadeRace(); active = true; });
    timer = Timer.periodic(const Duration(milliseconds: 600), (t) {
      if (!mounted) { t.cancel(); return; }
      setState(() {
        round = round.step(random);
        if (round.ended) { active = false; t.cancel(); }
      });
    });
  }
  void steer(int delta) {
    if (!active) return;
    setState(() {
      round = round.steer(delta);
      if (round.ended) { active = false; timer?.cancel(); }
    });
  }
  @override void dispose() { timer?.cancel(); super.dispose(); }
  @override Widget build(BuildContext context) => Column(children: [
    _heading('🏎️ سباق المسارات', 'تجنّب السيارات في المسارات الثلاثة حتى تصل إلى خط النهاية.'),
    _status(round.crashed ? 'اصطدام! حاول مجدداً.' : round.ended ? '🏁 وصلت إلى النهاية!' : 'الطريق: ${round.ticks}/${ArcadeRace.finish}',
      key: const ValueKey('race-status')),
    Directionality(textDirection: TextDirection.ltr, child: SizedBox(
      width: 240, height: 245,
      child: Column(children: [
        for (var y = 0; y < ArcadeRace.rows; y++)
          Expanded(child: Row(children: [
            for (var x = 0; x < 3; x++)
              Expanded(child: Container(
                key: ValueKey('race-cell-${y*3+x}'),
                margin: const EdgeInsets.all(1),
                decoration: BoxDecoration(color: const Color(0xff34404b), borderRadius: BorderRadius.circular(5)),
                child: Center(child: Text(
                  y == ArcadeRace.rows - 1 && x == round.lane ? round.crashed ? '💥' : '🏎️' : round.obstacles.contains(y*3+x) ? '🚗' : '│',
                  style: TextStyle(fontSize: 23, color: Colors.white.withValues(alpha: .5)))),
              )),
          ])),
      ]),
    )),
    const SizedBox(height: 10),
    Directionality(textDirection: TextDirection.ltr, child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
      IconButton.filledTonal(key: const ValueKey('race-left'), tooltip: 'يسار', onPressed: active ? () => steer(-1) : null, icon: const Icon(Icons.arrow_back)),
      const SizedBox(width: 20),
      IconButton.filledTonal(key: const ValueKey('race-right'), tooltip: 'يمين', onPressed: active ? () => steer(1) : null, icon: const Icon(Icons.arrow_forward)),
    ])),
    const SizedBox(height: 10),
    _play('ابدأ السباق', start, key: const ValueKey('race-start')),
  ]);
}

class ArcadeBasketGame extends StatefulWidget {
  const ArcadeBasketGame({super.key});
  @override State<ArcadeBasketGame> createState() => _ArcadeBasketGameState();
}
class _ArcadeBasketGameState extends State<ArcadeBasketGame> {
  final random = Random();
  Timer? timer;
  bool playing = false;
  int shots = 0, score = 0;
  double power = 0, target = .5, step = .045;
  String answer = '';
  void start() {
    timer?.cancel();
    setState(() { playing = true; shots = 0; score = 0; power = 0; target = .35 + random.nextDouble()*.30; step = .045; answer = ''; });
    timer = Timer.periodic(const Duration(milliseconds: 55), (t) {
      if (!mounted) { t.cancel(); return; }
      setState(() {
        power = (power + step).clamp(0.0, 1.0).toDouble();
        if (power >= 1.0 || power <= 0.0) step = -step;
      });
    });
  }
  void shoot() {
    if (!playing) return;
    setState(() {
      shots++;
      final hit = ArcadeSports.basketHit(power, target);
      if (hit) score++;
      answer = hit ? '🏀 سلّة ناجحة!' : 'لم تصب السلّة، حاول ثانية.';
      if (shots >= 10) { playing = false; timer?.cancel(); }
      else target = .23 + random.nextDouble()*.54;
    });
  }
  @override void dispose() { timer?.cancel(); super.dispose(); }
  @override Widget build(BuildContext context) => Column(children: [
    _heading('🏀 تصويب السلة', 'اضغط تصويب عندما يدخل المؤشر في المنطقة الخضراء. لديك 10 رميات.'),
    const Text('🏀        ⛹️        🏀', style: TextStyle(fontSize: 36)),
    _status('السلال: $score  •  الرميات: $shots/10', key: const ValueKey('basket-status')),
    Directionality(textDirection: TextDirection.ltr, child: LayoutBuilder(builder: (context, c) {
      final w = c.maxWidth;
      return SizedBox(height: 30, child: Stack(children: [
        Positioned.fill(child: Container(decoration: BoxDecoration(color: _board, borderRadius: BorderRadius.circular(8)))),
        Positioned(left: (target-.11)*w, width: .22*w, top: 0, bottom: 0,
          child: Container(decoration: BoxDecoration(color: _teal, borderRadius: BorderRadius.circular(6)))),
        Positioned(left: (power*(w-5)), width: 5, top: 0, bottom: 0, child: Container(color: _gold)),
      ]));
    })),
    const SizedBox(height: 10),
    if (answer.isNotEmpty) Text(answer),
    if (shots == 10) _status('انتهت المباراة: $score من 10'),
    const SizedBox(height: 10),
    Wrap(alignment: WrapAlignment.center, spacing: 8, children: [
      if (!playing) _play('ابدأ الرميات', start, key: const ValueKey('basket-start')),
      FilledButton(key: const ValueKey('basket-shoot'), onPressed: playing ? shoot : null, child: const Text('تصويب')),
    ]),
  ]);
}

class ArcadePenaltyGame extends StatefulWidget {
  const ArcadePenaltyGame({super.key});
  @override State<ArcadePenaltyGame> createState() => _ArcadePenaltyGameState();
}
class _ArcadePenaltyGameState extends State<ArcadePenaltyGame> {
  final random = Random();
  int shots = 0, goals = 0;
  int? keeper, kick;
  void shoot(int zone) {
    if (shots >= 5) return;
    setState(() {
      kick = zone; keeper = random.nextInt(3); shots++;
      if (ArcadeSports.penaltyGoal(zone, keeper!)) goals++;
    });
  }
  @override Widget build(BuildContext context) => Column(children: [
    _heading('⚽ ضربات الجزاء', 'اختر زاوية التسديد. يحاول حارس الكمبيوتر التصدي. خمس ضربات لكل جولة.'),
    _status('الأهداف: $goals  •  التسديدات: $shots/5', key: const ValueKey('penalty-status')),
    Directionality(textDirection: TextDirection.ltr, child: Container(
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(border: Border.all(color: _gold, width: 3), borderRadius: BorderRadius.circular(8)),
      child: Row(children: [
        for (var i=0; i<3; i++) Expanded(child: Container(
          margin: const EdgeInsets.all(2), height: 65, color: const Color(0xff286749),
          child: Center(child: Text(keeper == i && kick == i ? '🧤⚽' : keeper == i ? '🧤' : kick == i ? '⚽' : '·', style: const TextStyle(fontSize: 28))),
        )),
      ]),
    )),
    const SizedBox(height: 12),
    if (kick != null) _status(kick == keeper ? 'تصدّى الحارس!' : '⚽ هدف!'),
    Directionality(textDirection: TextDirection.ltr, child: Wrap(alignment: WrapAlignment.center, spacing: 6, runSpacing: 8, children: [
      for (var i=0; i<3; i++)
        FilledButton(key: ValueKey('penalty-shot-$i'), onPressed: shots < 5 ? () => shoot(i) : null,
          child: Text(const ['يسار','وسط','يمين'][i])),
    ])),
    if (shots == 5) _status('نتيجتك النهائية: $goals من 5'),
    const SizedBox(height: 10),
    _play('جولة جديدة', () => setState(() { shots = 0; goals = 0; kick = null; keeper = null; }), key: const ValueKey('penalty-reset')),
  ]);
}

class ArcadeAdventureGame extends StatefulWidget {
  const ArcadeAdventureGame({super.key});
  @override State<ArcadeAdventureGame> createState() => _ArcadeAdventureGameState();
}
class _ArcadeAdventureGameState extends State<ArcadeAdventureGame> {
  ArcadeAdventure round = const ArcadeAdventure();
  bool jump = false;
  void move(ArcadeDirection d) => setState(() {
    round = round.move(d, jump: jump); jump = false;
  });
  @override Widget build(BuildContext context) => Column(children: [
    _heading('💎 رحلة الكنز', 'اجمع 3 جواهر واذهب إلى الباب. استخدم القفز لتجاوز حاجز واحد. لديك 40 حركة.'),
    _status(round.won ? '🏆 وجدت الكنز!' : round.ended ? 'انتهت الحركات.' :
      'الجواهر: ${round.collected.length}/3  •  الحركات: ${round.moves}/40', key: const ValueKey('adventure-status')),
    _grid(5, [for (var i=0; i<25; i++)
      _cell(round.position == i ? '🧭' : ArcadeAdventure.walls.contains(i) ? '🪨' :
        i == ArcadeAdventure.exit ? '🚪' : ArcadeAdventure.treasures.contains(i) && !round.collected.contains(i) ? '💎' : '·',
        round.position == i ? _teal : ArcadeAdventure.walls.contains(i) ? const Color(0xff5a4141) : _board,
        key: ValueKey('adventure-cell-$i'), font: 21),
    ]),
    const SizedBox(height: 8),
    FilterChip(label: Text(jump ? 'القفز مفعّل • اختر الاتجاه' : 'قفز فوق حاجز'), selected: jump,
      key: const ValueKey('adventure-jump'), onSelected: round.ended ? null : (v) => setState(() => jump=v)),
    _directionPad(round.ended ? null : move),
    _play('رحلة جديدة', () => setState(() { round = const ArcadeAdventure(); jump = false; }), key: const ValueKey('adventure-reset')),
  ]);
}
