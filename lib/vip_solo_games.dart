import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'vip_pk_games.dart';
import 'vip_solo_logic.dart';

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
  String game = 'xo';

  @override
  Widget build(BuildContext context) => Center(
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 560),
      child: ListView(
        padding: const EdgeInsets.all(14),
        children: [
          const Text('ساحة اللعب الفردي', textAlign: TextAlign.center,
            style: TextStyle(fontSize: 25, fontWeight: FontWeight.bold, color: _gold)),
          const SizedBox(height: 6),
          const Text('العب فوراً • مجاناً • دون انتظار لاعب آخر',
            textAlign: TextAlign.center),
          const SizedBox(height: 16),
          Wrap(
            spacing: 8, runSpacing: 8, alignment: WrapAlignment.center,
            children: [
              for (final entry in const {'xo':'❎ XO', 'rps':'✊ حجر ورقة مقص', 'fish':'🎣 صيد السمك'}.entries)
                ChoiceChip(
                  key: ValueKey('solo-tab-${entry.key}'),
                  selected: game == entry.key,
                  label: Text(entry.value),
                  onSelected: (_) => setState(() => game = entry.key),
                ),
            ],
          ),
          const SizedBox(height: 16),
          Card(
            color: _panel,
            shape: RoundedRectangleBorder(
              side: const BorderSide(color: _gold, width: .7),
              borderRadius: BorderRadius.circular(22)),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: switch (game) {
                'rps' => const _SoloRps(),
                'fish' => const _SoloFish(),
                _ => const _SoloXo(),
              },
            ),
          ),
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
