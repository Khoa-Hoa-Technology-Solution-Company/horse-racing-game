import '../models/game_models.dart';

class RaceSimulator {
  static RaceResult simulateRace(List<Horse> horses, int seed) {
    final seededRng = _SeededRaceRandom(seed);
    final positions = List<double>.filled(horses.length, 0.0);
    final frames = <RaceFrame>[];
    const trackLength = 600.0;
    const fps = 60;
    // ignore: unused_local_variable
    final frameInterval = Duration(milliseconds: 1000 ~/ fps);
    int framesCount = 0;
    int winnerIndex = 0;

    final equalPhaseEnd = (trackLength * 0.7).toInt();
    final sprintPhaseStart = (trackLength * 0.85).toInt();

    while (true) {
      framesCount++;
      frames.add(RaceFrame(List.from(positions)));

      final fastest = positions.reduce((a, b) => a > b ? a : b);

      if (fastest >= trackLength) {
        winnerIndex = _findWinnerIdx(positions, horses, seededRng);
        break;
      }

      for (int i = 0; i < horses.length; i++) {
        double speed;
        if (fastest < equalPhaseEnd) {
          speed = 3.0 + seededRng.nextDouble() * 5.0;
        } else if (fastest >= sprintPhaseStart) {
          final chance = 1.0 / horses[i].odds;
          final baseSpeed = 5.0 + (chance * 12.0);
          speed = baseSpeed + seededRng.nextDouble() * 3.0;
        } else {
          final chance = 1.0 / horses[i].odds;
          final baseSpeed = 3.0 + (chance * 5.0);
          speed = baseSpeed + seededRng.nextDouble() * 4.0;
        }
        positions[i] += speed;
      }

      if (framesCount > 1200) {
        winnerIndex = _findWinnerIdx(positions, horses, seededRng);
        break;
      }
    }

    return RaceResult(
      winnerNumber: horses[winnerIndex].number,
      seed: seed,
      frames: frames,
      finishOrder: _computeFinishOrder(positions, horses),
    );
  }

  static int _findWinnerIdx(List<double> positions, List<Horse> horses, _SeededRaceRandom rng) {
    final maxPos = positions.reduce((a, b) => a > b ? a : b);
    final winners = <int>[];
    for (int i = 0; i < positions.length; i++) {
      if (positions[i] >= maxPos - 0.1) winners.add(i);
    }
    if (winners.length == 1) return winners[0];
    return winners[rng.nextInt(winners.length)];
  }

  static List<int> _computeFinishOrder(List<double> positions, List<Horse> horses) {
    final indexed = List.generate(positions.length, (i) => (i, positions[i]));
    indexed.sort((a, b) => b.$2.compareTo(a.$2));
    return indexed.map((e) => horses[e.$1].number).toList();
  }
}

class RaceResult {
  final int winnerNumber;
  final int seed;
  final List<RaceFrame> frames;
  final List<int> finishOrder;

  RaceResult({
    required this.winnerNumber,
    required this.seed,
    required this.frames,
    required this.finishOrder,
  });
}

class RaceFrame {
  final List<double> positions;

  RaceFrame(this.positions);
}

class _SeededRaceRandom {
  int _seed;

  _SeededRaceRandom(this._seed);

  double nextDouble() {
    _seed = (_seed * 1103515245 + 12345) & 0x7FFFFFFF;
    return _seed / 0x7FFFFFFF;
  }

  int nextInt(int max) {
    return (nextDouble() * max).floor();
  }
}
