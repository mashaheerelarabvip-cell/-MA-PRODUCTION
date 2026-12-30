import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'vip_pk_games.dart';
import 'vip_solo_logic.dart';
import 'vip_arcade_games.dart';
import 'vip_board_games.dart';
import 'vip_batch_four_games.dart';
import 'vip_batch_five_games.dart';
import 'vip_batch_six_games.dart';
import 'vip_batch_seven_games.dart';

const _gold = Color(0xffe5c477);
const _panel = Color(0xff260d15);
const _rpsLabels = {'rock': '🪨 حجر', 'paper': '📄 ورقة', 'scissors': '✂️ مقص'};

/// No Firebase writes, online rewards, wagering, or paid content.
class VipSoloGames extends StatefulWidget {
  const VipSoloGames({super.key});
  @override
  State<VipSoloGames> createState() => _VipSoloGamesState();
}

class _VipSoloGamesState extends State<VipSoloGames> {
  String? game;
  static const games = [
    ('xo','❎','XO','ضد الكمبيوتر'),
    ('rps','✊','حجر ورقة مقص','ضد الكمبيوتر'),
    ('fish','🎣','صيد السمك','تحدّي السرعة'),
    ('memory','🧠','الذاكرة','طابق البطاقات'),
    ('puzzle','🧩','ترتيب الأرقام','حلّ اللغز'),
    ('snake','🐍','الثعبان','تحكّم بالأسهم'),
    ('race','🏎️','سباق السيارات','تجنّب الاصطدام'),
    ('basket','🏀','كرة السلة','تحدّي التصويب'),
    ('penalty','⚽','ضربات الجزاء','واجه الحارس'),
    ('adventure','💎','رحلة الكنز','مغامرة وقفز'),
    ('chess','♟️','الشطرنج','ضد الكمبيوتر'),
    ('table','🎲','طاولة الزهر','ضد الكمبيوتر'),
    ('pool','🎱','البلياردو','تدريب فردي'),
    ('draughts','⚪','الداما','ضد الكمبيوتر'),
    ('four','🔴','أربعة على خط','ضد الكمبيوتر'),
    ('domino','🁫','الدومينو','ضد الكمبيوتر'),
    ('sudoku','🔢','سودوكو','لغز الأرقام'),
    ('mines','🧩','كشف الألغام','لغز ومنطق'),
    ('bricks','🧱','تكسير المكعبات','تحكّم بالكرة'),
    ('bowling','🎳','البولينغ','تحدّي التصويب'),
    ('solitaire','🃏','سوليتير','رتّب الورق'),
    ('hockey','🏒','هوكي الطاولة','ضد الكمبيوتر'),
    ('words','🔎','البحث عن الكلمات','لغز عربي'),
    ('match','🎨','مطابقة الألوان','تحدّي التطابق'),
    ('pipes','🔧','توصيل الأنابيب','لغز ومنطق'),
    ('paddle','🏓','تنس الطاولة','ضد الكمبيوتر'),
    ('space','🚀','مغامرة الفضاء','تجنّب الصخور'),
    ('blocks','🧩','ترتيب المكعبات','رتّب القطع'),
    ('bike','🏍️','سباق الدراجات','تحدّي المنعطفات'),
    ('brain','🧠','تحدّي الذكاء','مسائل حسابية'),
    ('mini-golf','⛳','ميني غولف','تحكّم بالاتجاه والقوة'),
    ('light-maze','💡','متاهة الضوء','اعثر على المخرج'),
    ('ring-toss','⭕','رمي الحلقات','تحدّي التوقيت'),
    ('word-build','🔤','تركيب الكلمات','رتّب الحروف العربية'),
    ('sequence','✨','ذاكرة التسلسل','احفظ ترتيب الأضواء'),
  ];

  Widget gameWidget(String id) => switch (id) {
    'rps' => const _SoloRps(),
    'fish' => const _SoloFish(),
    'memory' => const ArcadeMemoryGame(),
    'puzzle' => const ArcadePuzzleGame(),
    'snake' => const ArcadeSnakeGame(),
    'race' => const ArcadeRaceGame(),
    'basket' => const ArcadeBasketGame(),
    'penalty' => const ArcadePenaltyGame(),
    'adventure' => const ArcadeAdventureGame(),
    'chess' => const VipChessGame(),
    'table' => const VipTableGame(),
    'pool' => const VipPoolGame(),
    'draughts' => const VipDraughtsGame(),
    'four' => const VipFourGame(),
    'domino' => const VipDominoGame(),
    'sudoku' => const VipSudokuGame(),
    'mines' => const VipMinesGame(),
    'bricks' => const VipBricksGame(),
    'bowling' => const VipBowlingGame(),
    'solitaire' => const VipSolitaireGame(),
    'hockey' => const VipHockeyGame(),
    'words' => const VipWordsGame(),
    'match' => const VipMatchGame(),
    'pipes' => const VipPipesGame(),
    'paddle' => const VipPaddleGame(),
    'space' => const VipSpaceGame(),
    'blocks' => const VipBlocksGame(),
    'bike' => const VipBikeGame(),
    'brain' => const VipBrainGame(),
    'mini-golf' => const VipMiniGolfGame(),
    'light-maze' => const VipLightMazeGame(),
    'ring-toss' => const VipRingTossGame(),
    'word-build' => const VipWordBuildGame(),
    'sequence' => const VipSequenceGame(),
    _ => const _SoloXo(),
  };

  @override Widget build(BuildContext context) => Center(
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 620),
      child: ListView(
        key: ValueKey(game ?? 'solo-library-grid'),
        padding: const EdgeInsets.all(14),
        children: [
          if (game == null) ...[
            const Text('🎮 مكتبة الألعاب الفردية', textAlign: TextAlign.center,
              style: TextStyle(fontSize: 25, fontWeight: FontWeight.bold, color: _gold)),
            const SizedBox(height: 8),
            Text('${games.length} ألعاب مجانية • العب فوراً', textAlign: TextAlign.center),
            const SizedBox(height: 18),
            LayoutBuilder(builder: (context, constraints) => Wrap(
              spacing: 10, runSpacing: 10,
              children: [for (final entry in games)
                SizedBox(width: (constraints.maxWidth-10)/2,
                  child: AspectRatio(aspectRatio: 1.2, child: Material(
                  color: _panel,
                  shape: RoundedRectangleBorder(side: const BorderSide(color: _gold, width: .7), borderRadius: BorderRadius.circular(16)),
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    key: ValueKey('solo-tab-${entry.$1}'),
                    onTap: () => setState(() => game = entry.$1),
                    child: Padding(
                      padding: const EdgeInsets.all(8),
                      child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                        Text(entry.$2, style: const TextStyle(fontSize: 28)),
                        const SizedBox(height: 4),
                        Text(entry.$3, textAlign: TextAlign.center, maxLines: 2, overflow: TextOverflow.ellipsis,
                          style: const TextStyle(color: _gold, fontWeight: FontWeight.bold, fontSize: 15)),
                        Text(entry.$4, textAlign: TextAlign.center, maxLines: 1,
                          overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 11)),
                      ]),
                    ),
                  ),
                ))),
              ],
            )),
          ] else ...[
            Align(alignment: AlignmentDirectional.centerStart, child: OutlinedButton.icon(
              key: const ValueKey('solo-library'),
              onPressed: () => setState(() => game = null),
              icon: const Icon(Icons.grid_view_rounded), label: const Text('العودة إلى الألعاب'),
            )),
            const SizedBox(height: 8),
            Card(
              color: _panel,
              shape: RoundedRectangleBorder(
                side: const BorderSide(color: _gold, width: .7), borderRadius: BorderRadius.circular(22)),
              child: Padding(padding: const EdgeInsets.all(16), child: gameWidget(game!)),
            ),
          ],
          const SizedBox(height: 10),
          const Text('النتائج للتسلية على جهازك فقط؛ لا جوائز مالية أو مشتريات.',
            textAlign: TextAlign.center, style: TextStyle(color: Colors.white70, fontSize: 12)),
        ],
      ),
    ),
  );
}

class _SoloXo extends StatefulWidget {
  const _SoloXo();
  @override
  State<_SoloXo> createState() => _SoloXoState();
}
class _SoloXoState extends State<_SoloXo> {
  final random = Random();
  List<String> board = List.filled(9, '');
  int wins = 0, losses = 0, draws = 0;

  void play(int index) {
    final mine = VipPkGames.xoMove(board, 'X', index);
    if (mine == null) return;
    final move = VipSoloLogic.xoComputerMove(mine, random);
    final next = move == null ? mine : VipPkGames.xoMove(mine, 'O', move)!;
    final result = VipPkGames.xoResult(next);
    setState(() {
      board = next;
      if (result == 'X') wins++;
      if (result == 'O') losses++;
      if (result == 'draw') draws++;
    });
  }

  @override
  Widget build(BuildContext context) {
    final result = VipPkGames.xoResult(board);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Text('XO ضد الكمبيوتر', style: TextStyle(color: _gold, fontSize: 22, fontWeight: FontWeight.bold)),
        const Text('أنت X • الكمبيوتر O'),
        const SizedBox(height: 12),
        _Score(wins: wins, losses: losses, draws: draws),
        const SizedBox(height: 12),
        Text(switch (result) {
          'X' => '🏆 ربحت!',
          'O' => 'فاز الكمبيوتر',
          'draw' => 'تعادل!',
          _ => 'دورك: اختر مربعاً فارغاً',
        }, key: const ValueKey('solo-xo-status'), textAlign: TextAlign.center,
          style: const TextStyle(color: _gold, fontSize: 19)),
        const SizedBox(height: 12),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 300),
          child: GridView.count(
            crossAxisCount: 3, shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 6, crossAxisSpacing: 6,
            children: [
              for (int i = 0; i < 9; i++)
                OutlinedButton(
                  key: ValueKey('solo-xo-cell-$i'),
                  onPressed: result == null && board[i].isEmpty ? () => play(i) : null,
                  style: OutlinedButton.styleFrom(
                    padding: EdgeInsets.zero,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                  child: Text(board[i], style: TextStyle(
                    fontSize: 35, color: board[i] == 'X' ? _gold : Colors.lightBlueAccent,
                    fontWeight: FontWeight.bold)),
                ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        FilledButton.icon(
          key: const ValueKey('solo-xo-reset'),
          onPressed: () => setState(() => board = List.filled(9, '')),
          icon: const Icon(Icons.refresh), label: const Text('جولة جديدة')),
      ],
    );
  }
}

class _SoloRps extends StatefulWidget {
  const _SoloRps();
  @override
  State<_SoloRps> createState() => _SoloRpsState();
}
class _SoloRpsState extends State<_SoloRps> {
  final random = Random();
  String? myChoice, opponent, result;
  int wins = 0, losses = 0, draws = 0;

  void play(String choice) {
    final other = VipSoloLogic.rpsComputer(random);
    final next = VipPkGames.rpsResult(choice, other);
    setState(() {
      myChoice = choice;
      opponent = other;
      result = next;
      if (result == 'a') wins++;
      if (result == 'b') losses++;
      if (result == 'draw') draws++;
    });
  }

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      const Text('حجر ورقة مقص', style: TextStyle(color: _gold, fontSize: 22, fontWeight: FontWeight.bold)),
      const Text('الكمبيوتر يختار عشوائياً في كل جولة.'),
      const SizedBox(height: 12),
      _Score(wins: wins, losses: losses, draws: draws),
      const SizedBox(height: 18),
      if (result != null) ...[
        Text('أنت: ${_rpsLabels[myChoice]}', key: const ValueKey('solo-rps-player')),
        Text('الكمبيوتر: ${_rpsLabels[opponent]}', key: const ValueKey('solo-rps-opponent')),
        Text(result == 'a' ? '🏆 ربحت!' : result == 'b' ? 'فاز الكمبيوتر' : 'تعادل!',
          style: const TextStyle(color: _gold, fontSize: 21)),
      ] else const Text('اختر حركتك لبدء اللعب.'),
      const SizedBox(height: 16),
      Wrap(alignment: WrapAlignment.center, spacing: 8, runSpacing: 8, children: [
        for (final entry in _rpsLabels.entries)
          FilledButton(key: ValueKey('solo-rps-${entry.key}'), onPressed: () => play(entry.key), child: Text(entry.value)),
      ]),
      const SizedBox(height: 12),
      TextButton(onPressed: () => setState(() {
        myChoice = null; opponent = null; result = null;
        wins = 0; losses = 0; draws = 0;
      }), child: const Text('إعادة النتائج')),
    ],
  );
}

class _SoloFish extends StatefulWidget {
  const _SoloFish();
  @override
  State<_SoloFish> createState() => _SoloFishState();
}
class _SoloFishState extends State<_SoloFish> {
  final random = Random();
  Timer? timer;
  static const duration = 20;
  int seconds = duration, score = 0, best = 0;
  int? target;
  bool started = false;
  bool get playing => started && seconds > 0;

  void start() {
    timer?.cancel();
    setState(() {
      started = true; seconds = duration; score = 0;
      target = VipSoloLogic.nextFish(null, random);
    });
    timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) { t.cancel(); return; }
      setState(() {
        seconds--;
        if (seconds <= 0) { target = null; t.cancel(); }
      });
    });
  }
  void catchFish(int index) {
    if (!playing || index != target) return;
    setState(() {
      score++;
      if (score > best) best = score;
      target = VipSoloLogic.nextFish(target, random);
    });
  }
  @override
  void dispose() { timer?.cancel(); super.dispose(); }

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      const Text('🎣 صيد السمك', style: TextStyle(color: _gold, fontSize: 22, fontWeight: FontWeight.bold)),
      const Text('المس السمكة كلّما ظهرت في البركة. لديك 20 ثانية.', textAlign: TextAlign.center),
      const SizedBox(height: 14),
      Wrap(alignment: WrapAlignment.center, spacing: 18, runSpacing: 6, children: [
        Text('الوقت: $seconds', key: const ValueKey('solo-fish-time')),
        Text('الصيد: $score', key: const ValueKey('solo-fish-score')),
        Text('أفضل نتيجة: $best'),
      ]),
      const SizedBox(height: 14),
      ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 300),
        child: GridView.count(
          crossAxisCount: 3, shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 6, crossAxisSpacing: 6,
          children: [
            for (int i = 0; i < 9; i++)
              FilledButton(
                key: ValueKey('solo-fish-cell-$i'),
                onPressed: playing ? () => catchFish(i) : null,
                style: FilledButton.styleFrom(
                  padding: EdgeInsets.zero,
                  foregroundColor: Colors.white,
                  backgroundColor: const Color(0xff07566d),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(13))),
                child: Text(target == i ? '🐟' : '🌊', style: const TextStyle(fontSize: 32)),
              ),
          ],
        ),
      ),
      const SizedBox(height: 14),
      if (started && !playing)
        Text('انتهى الوقت! اصطدت $score سمكة.', key: const ValueKey('solo-fish-finished'),
          textAlign: TextAlign.center, style: const TextStyle(color: _gold, fontSize: 18)),
      FilledButton.icon(
        key: const ValueKey('solo-fish-start'),
        onPressed: playing ? null : start, icon: const Icon(Icons.play_arrow),
        label: Text(started ? 'العب مجدداً' : 'ابدأ الصيد')),
    ],
  );
}

class _Score extends StatelessWidget {
  final int wins, losses, draws;
  const _Score({required this.wins, required this.losses, required this.draws});
  @override
  Widget build(BuildContext context) => Wrap(
    alignment: WrapAlignment.center, spacing: 14, runSpacing: 6,
    children: [Text('🏆 فوز $wins'), Text('خسارة $losses'), Text('تعادل $draws')],
  );
}


