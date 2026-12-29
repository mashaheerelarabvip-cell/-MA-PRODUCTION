import 'dart:math';
import 'vip_pk_games.dart';

/// Local-only opponents and practice games. Nothing here grants server scores.
class VipSoloLogic {
  static const rpsChoices = ['rock', 'paper', 'scissors'];

  /// The computer takes an immediate win, blocks an immediate loss, then
  /// prefers the centre or an open corner. Never changes the supplied board.
  static int? xoComputerMove(List<String> board, Random random) {
    if (board.length != 9 ||
        board.any((v) => !['', 'X', 'O'].contains(v)) ||
        VipPkGames.xoResult(board) != null) {
      return null;
    }
    final free = [for (var i = 0; i < 9; i++) if (board[i].isEmpty) i];
    if (free.isEmpty) return null;
    for (final mark in ['O', 'X']) {
      for (final i in free) {
        final next = VipPkGames.xoMove(board, mark, i)!;
        if (VipPkGames.xoResult(next) == mark) return i;
      }
    }
    if (free.contains(4)) return 4;
    final corners = free.where((i) => [0, 2, 6, 8].contains(i)).toList();
    final picks = corners.isEmpty ? free : corners;
    return picks[random.nextInt(picks.length)];
  }

  static String rpsComputer(Random random) =>
      rpsChoices[random.nextInt(rpsChoices.length)];

  /// Move the fish to a different cell after a catch.
  static int nextFish(int? previous, Random random) {
    if (previous == null || previous < 0 || previous > 8) {
      return random.nextInt(9);
    }
    final next = random.nextInt(8);
    return next >= previous ? next + 1 : next;
  }
}
