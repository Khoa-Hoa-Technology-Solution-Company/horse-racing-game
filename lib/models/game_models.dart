import 'dart:math';
import 'package:flutter/material.dart';

enum GamePhase {
  home,
  betting,
  racing,
  result,
}

class Horse {
  final int number;
  final String name;
  final double odds;
  final Color color;
  final Color saddleColor;

  const Horse({
    required this.number,
    required this.name,
    required this.odds,
    required this.color,
    required this.saddleColor,
  });

  double get payout => odds;

  static List<Horse> generateRaceHorses(int seed) {
    final rng = _SeededRandom(seed);
    final horseNames = [
      'Tia Sét',
      'Mây Bạc',
      'Gió Nâu',
      'Nắng Vàng',
      'Sấm Đỏ',
      'Trăng Trắng',
      'Bão Xanh',
      'Lửa Hồng',
    ];

    final baseColors = [
      [Colors.brown.shade700, Colors.brown.shade900],
      [Colors.grey.shade400, Colors.grey.shade600],
      [Colors.brown.shade400, Colors.brown.shade600],
      [Colors.amber.shade700, Colors.amber.shade900],
      [Colors.red.shade700, Colors.red.shade900],
      [Colors.blueGrey.shade300, Colors.blueGrey.shade500],
      [Colors.teal.shade600, Colors.teal.shade800],
      [Colors.deepOrange.shade400, Colors.deepOrange.shade600],
    ];

    final shuffledNames = List<String>.from(horseNames)..shuffle(rng);
    final shuffledColors = List<List<Color>>.from(baseColors)..shuffle(rng);

    final oddsPool = [1.5, 2.0, 2.5, 3.0, 3.5, 4.0, 5.0, 6.0];
    oddsPool.shuffle(rng);

    return List.generate(6, (i) {
      return Horse(
        number: i + 1,
        name: shuffledNames[i],
        odds: oddsPool[i],
        color: shuffledColors[i][0],
        saddleColor: shuffledColors[i][1],
      );
    });
  }
}

class Bet {
  final Horse horse;
  int stake;

  Bet({required this.horse, required this.stake});

  double get potentialWin => horse.odds * stake;
}

class RaceRecord {
  final int raceNumber;
  final List<int> finishOrder;
  final int? winningHorse;
  final int totalStake;
  final int winAmount;
  final bool hasWon;
  final DateTime playedAt;

  RaceRecord({
    required this.raceNumber,
    required this.finishOrder,
    this.winningHorse,
    required this.totalStake,
    required this.winAmount,
    required this.hasWon,
    required this.playedAt,
  });
}

class GameState {
  int balance;
  int raceNumber;
  GamePhase phase;
  List<Horse> horses;
  List<Bet> bets;
  int? winnerNumber;
  int winAmount;
  bool hasWon;
  List<RaceRecord> history;

  GameState({
    this.balance = 1000,
    this.raceNumber = 1,
    this.phase = GamePhase.home,
    List<Horse>? horses,
    List<Bet>? bets,
    this.winnerNumber,
    this.winAmount = 0,
    this.hasWon = false,
    List<RaceRecord>? history,
  })  : horses = horses ?? [],
        bets = bets ?? [],
        history = history ?? [];

  int get totalStake => bets.fold(0, (sum, b) => sum + b.stake);

  bool get canPlaceBet => balance > 0 && phase == GamePhase.betting;

  GameState copyWith({
    int? balance,
    int? raceNumber,
    GamePhase? phase,
    List<Horse>? horses,
    List<Bet>? bets,
    int? winnerNumber,
    int? winAmount,
    bool? hasWon,
    List<RaceRecord>? history,
  }) {
    return GameState(
      balance: balance ?? this.balance,
      raceNumber: raceNumber ?? this.raceNumber,
      phase: phase ?? this.phase,
      horses: horses ?? this.horses,
      bets: bets ?? this.bets,
      winnerNumber: winnerNumber,
      winAmount: winAmount ?? this.winAmount,
      hasWon: hasWon ?? this.hasWon,
      history: history ?? this.history,
    );
  }
}

class _SeededRandom implements Random {
  int _state;

  _SeededRandom(int seed) : _state = seed;

  @override
  int nextInt(int max) {
    _state = (_state * 1103515245 + 12345) & 0x7FFFFFFF;
    return _state % max;
  }

  @override
  double nextDouble() {
    return nextInt(1 << 32) / (1 << 32);
  }

  @override
  bool nextBool() => nextInt(2) == 0;
}
