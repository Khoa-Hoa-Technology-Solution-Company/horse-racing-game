import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/game_bloc.dart';
import '../services/sound_service.dart';
import '../models/game_models.dart';
import '../services/race_engine.dart';
import '../widgets/running_horse.dart';

class RaceScreen extends StatefulWidget {
  const RaceScreen({super.key});

  @override
  State<RaceScreen> createState() => _RaceScreenState();
}

class _RaceScreenState extends State<RaceScreen> with TickerProviderStateMixin {
  late AnimationController _raceController;
  late AnimationController _shakeController;
  late AnimationController _atmosphereController;
  late AnimationController _flagController;
  late AnimationController _resultAnimController;
  late AnimationController _scanLineController;
  late Animation<double> _shakeAnim;
  List<RaceFrame>? _frames;
  List<int>? _finishOrder;
  bool _showCountdown = false;
  bool _raceEnded = false;
  bool _showResults = false;
  bool _resultRevealed = false;
  final _sound = SoundService();

  @override
  void initState() {
    super.initState();
    _raceController = AnimationController(vsync: this, duration: const Duration(seconds: 10));
    _shakeController = AnimationController(vsync: this, duration: const Duration(milliseconds: 80));
    _atmosphereController = AnimationController(vsync: this, duration: const Duration(seconds: 3))..repeat();
    _flagController = AnimationController(vsync: this, duration: const Duration(milliseconds: 800))..repeat(reverse: true);
    _resultAnimController = AnimationController(vsync: this, duration: const Duration(milliseconds: 600));
    _scanLineController = AnimationController(vsync: this, duration: const Duration(seconds: 3))..repeat();
    _shakeAnim = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(parent: _shakeController, curve: Curves.elasticIn),
    );
    _startCountdown();
  }

  void _startCountdown() async {
    await Future.delayed(const Duration(milliseconds: 500));
    if (!mounted) return;
    _sound.playRaceStart();
    await Future.delayed(const Duration(milliseconds: 300));
    if (!mounted) return;
    _simulateAndAnimate();
  }

  void _simulateAndAnimate() {
    final bloc = context.read<GameBloc>();
    final state = bloc.state;
    if (state.horses.isEmpty) return;

    final seed = DateTime.now().millisecondsSinceEpoch;
    final result = RaceSimulator.simulateRace(state.horses, seed);
    _frames = result.frames;
    _finishOrder = result.finishOrder;

    _raceController.addListener(_onRaceTick);
    _raceController.forward(from: 0);
  }

  void _onRaceTick() {
    if (_frames == null || _frames!.isEmpty) return;

    if ((_raceController.value * 100).round() % 8 == 0) {
      _sound.playHoofbeat();
      _shakeController.forward(from: 0).then((_) => _shakeController.reverse());
    }

    if (_raceController.isCompleted && !_raceEnded) {
      _raceEnded = true;
      final bloc = context.read<GameBloc>();
      setState(() => _showResults = true);
      _resultAnimController.forward(from: 0).then((_) {
        if (mounted) {
          if (bloc.state.hasWon) {
            _sound.playWin();
          } else {
            _sound.playLose();
          }
        }
      });
      Future.delayed(const Duration(seconds: 3), () {
        if (mounted) {
          setState(() => _resultRevealed = true);
        }
      });
    } else {
      setState(() {});
    }
  }

  double _getHorseProgress(int horseIdx) {
    if (_frames == null || _frames!.isEmpty) return 0.0;
    final totalFrames = _frames!.length;
    final currentFrame = (_raceController.value * (totalFrames - 1)).round().clamp(0, totalFrames - 1);
    return (_frames![currentFrame].positions[horseIdx] / 600.0).clamp(0.0, 1.0);
  }

  @override
  void dispose() {
    _raceController.dispose();
    _shakeController.dispose();
    _atmosphereController.dispose();
    _flagController.dispose();
    _resultAnimController.dispose();
    _scanLineController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bloc = context.watch<GameBloc>();
    final state = bloc.state;
    final screenW = MediaQuery.of(context).size.width;
    final trackWidth = screenW - 32;
    final blocState = context.watch<GameBloc>().state;
    final winnerNum = blocState.winnerNumber;

    return Scaffold(
      body: AnimatedBuilder(
        animation: _shakeAnim,
        builder: (context, child) {
          final shake = math.sin(_shakeAnim.value * math.pi * 4) * (3 * (1 - _shakeAnim.value));
          return Transform.translate(
            offset: Offset(shake, 0),
            child: child,
          );
        },
        child: Stack(
          children: [
            _buildStadiumBackground(),
            _buildScanLines(),
            SafeArea(
              child: Column(
                children: [
                  _buildHeader(state),
                  if (_showCountdown)
                    const Expanded(child: SizedBox())
                  else ...[
                    Expanded(child: _buildTrack(state, trackWidth, winnerNum)),
                    _buildFooter(state, blocState),
                  ],
                ],
              ),
            ),
            if (_showResults) _buildResultsOverlay(state, blocState),
          ],
        ),
      ),
    );
  }

  Widget _buildStadiumBackground() {
    return AnimatedBuilder(
      animation: _atmosphereController,
      builder: (context, _) {
        return CustomPaint(
          size: Size.infinite,
          painter: _StadiumBackgroundPainter(progress: _atmosphereController.value),
        );
      },
    );
  }

  Widget _buildScanLines() {
    return AnimatedBuilder(
      animation: _scanLineController,
      builder: (context, _) {
        return CustomPaint(
          size: Size.infinite,
          painter: _ScanLinePainter(progress: _scanLineController.value),
        );
      },
    );
  }

  Widget _buildHeader(GameState state) {
    final bloc = context.read<GameBloc>();
    final hasBet = bloc.state.bets.isNotEmpty;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.35),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.workspace_premium, color: Color(0xFFFFD700), size: 12),
                    const SizedBox(width: 4),
                    Text(
                      'GIẢI ĐẤU #${state.raceNumber}',
                      style: const TextStyle(color: Colors.white54, fontSize: 10, letterSpacing: 1.5, fontWeight: FontWeight.w500),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              ShaderMask(
                shaderCallback: (bounds) => const LinearGradient(
                  colors: [Color(0xFFFFD700), Color(0xFFFF8C00)],
                ).createShader(bounds),
                child: Text(
                  _showCountdown ? 'SẴN SÀNG' : 'ĐANG ĐUA!',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w900,
                    color: Colors.white,
                    letterSpacing: 2,
                  ),
                ),
              ),
            ],
          ),
          if (hasBet && !_showCountdown) ...[
            const SizedBox(height: 6),
            _buildBetIndicator(state),
          ],
        ],
      ),
    );
  }

  Widget _buildBetIndicator(GameState state) {
    final betHorseNums = state.bets.map((b) => b.horse.number).toSet();

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.35),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFFFD700).withValues(alpha: 0.25)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.vpn_key, color: Color(0xFFFFD700), size: 12),
          const SizedBox(width: 4),
          Text(
            'Cược: ',
            style: TextStyle(color: Colors.white.withValues(alpha: 0.5), fontSize: 11),
          ),
          ...betHorseNums.map((n) {
            final horse = state.horses.firstWhere((h) => h.number == n);
            return Container(
              margin: const EdgeInsets.only(left: 4),
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
              decoration: BoxDecoration(
                color: horse.color.withValues(alpha: 0.25),
                borderRadius: BorderRadius.circular(6),
                border: Border.all(color: horse.color.withValues(alpha: 0.6)),
              ),
              child: Text(
                '#$n ${horse.name}',
                style: TextStyle(color: horse.color, fontWeight: FontWeight.bold, fontSize: 10),
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget _buildTrack(GameState state, double trackWidth, int? winnerNum) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Column(
            children: [
              CustomPaint(
                size: Size(trackWidth, 12),
                painter: _TrackTopRailPainter(progress: _atmosphereController.value),
              ),
              Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFFFFD700).withValues(alpha: 0.3), width: 1.5),
                  boxShadow: [
                    BoxShadow(color: Colors.green.shade900.withValues(alpha: 0.4), blurRadius: 12, spreadRadius: 1),
                  ],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(11),
                  child: Column(
                    children: [
                      _buildFinishLine(trackWidth),
                      for (int i = 0; i < state.horses.length; i++) ...[
                        RunningHorseWidget(
                          horse: state.horses[i],
                          trackWidth: trackWidth,
                          progress: _getHorseProgress(i),
                          finishPosition: _getFinishPosition(state.horses[i].number),
                          isWinner: state.horses[i].number == winnerNum,
                        ),
                        if (i < state.horses.length - 1)
                          Container(
                            height: 1,
                            margin: const EdgeInsets.symmetric(horizontal: 12),
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                colors: [
                                  Colors.white.withValues(alpha: 0.04),
                                  Colors.white.withValues(alpha: 0.08),
                                  Colors.white.withValues(alpha: 0.04),
                                ],
                              ),
                            ),
                          ),
                      ],
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        _buildLiveLeaderboard(state),
        const SizedBox(height: 8),
      ],
    );
  }

  int? _getFinishPosition(int horseNum) {
    if (_finishOrder == null || !_showResults) return null;
    final idx = _finishOrder!.indexOf(horseNum);
    return idx >= 0 ? idx + 1 : null;
  }

  Widget _buildFinishLine(double trackWidth) {
    return SizedBox(
      height: 22,
      width: trackWidth,
      child: Stack(
        children: [
          Row(
            children: List.generate(30, (i) {
              return Expanded(
                child: Container(
                  height: 11,
                  color: i % 2 == 0 ? Colors.white : Colors.black,
                ),
              );
            }),
          ),
          Row(
            children: List.generate(30, (i) {
              return Expanded(
                child: Container(
                  height: 11,
                  color: i % 2 == 0 ? Colors.black : Colors.white,
                ),
              );
            }),
          ),
          AnimatedBuilder(
            animation: _flagController,
            builder: (context, _) {
              return Positioned(
                right: 6,
                top: 3,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFD700),
                    borderRadius: BorderRadius.circular(6),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFFFFD700).withValues(alpha: 0.5 + _flagController.value * 0.3),
                        blurRadius: 10 + _flagController.value * 8,
                      ),
                    ],
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.flag, color: const Color(0xFF0a0a1a), size: 11),
                      const SizedBox(width: 3),
                      const Text(
                        'FINISH',
                        style: TextStyle(
                          color: Color(0xFF0a0a1a),
                          fontSize: 9,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 0.5,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildLiveLeaderboard(GameState state) {
    if (_frames == null || _frames!.isEmpty) return const SizedBox();

    final totalFrames = _frames!.length;
    final currentFrame = (_raceController.value * (totalFrames - 1)).round().clamp(0, totalFrames - 1);
    final positions = List.generate(state.horses.length, (i) => (i, _frames![currentFrame].positions[i]));
    positions.sort((a, b) => b.$2.compareTo(a.$2));

    final medalColors = [
      const Color(0xFFFFD700),
      const Color(0xFFC0C0C0),
      const Color(0xFFCD7F32),
      Colors.white54,
    ];
    final labels = ['1st', '2nd', '3rd', '4th'];

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.35),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white.withValues(alpha: 0.06)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: positions.take(4).toList().asMap().entries.map((entry) {
          final idx = entry.key;
          final horseIdx = entry.value.$1;
          final horse = state.horses[horseIdx];
          final isUserBet = state.bets.any((b) => b.horse.number == horse.number);

          return Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
            decoration: BoxDecoration(
              color: isUserBet ? const Color(0xFFFFD700).withValues(alpha: 0.08) : Colors.white.withValues(alpha: 0.03),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                color: isUserBet
                    ? const Color(0xFFFFD700).withValues(alpha: 0.4)
                    : medalColors[idx.clamp(0, 3)].withValues(alpha: 0.25),
                width: isUserBet ? 1 : 0.5,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 18,
                  height: 18,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: medalColors[idx.clamp(0, 3)].withValues(alpha: 0.15),
                    border: Border.all(color: medalColors[idx.clamp(0, 3)].withValues(alpha: 0.4)),
                  ),
                  child: Center(
                    child: Text(labels[idx.clamp(0, 3)], style: TextStyle(color: medalColors[idx.clamp(0, 3)], fontWeight: FontWeight.w900, fontSize: 7)),
                  ),
                ),
                const SizedBox(width: 5),
                Container(
                  width: 18,
                  height: 18,
                  decoration: BoxDecoration(
                    color: horse.color,
                    borderRadius: BorderRadius.circular(5),
                    border: Border.all(color: horse.saddleColor, width: 1),
                  ),
                  child: Center(
                    child: Text('${horse.number}', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 10)),
                  ),
                ),
                const SizedBox(width: 3),
                Text(
                  horse.name,
                  style: TextStyle(
                    color: isUserBet ? const Color(0xFFFFD700) : Colors.white70,
                    fontSize: 9,
                    fontWeight: isUserBet ? FontWeight.bold : FontWeight.w500,
                  ),
                ),
                if (isUserBet) ...[
                  const SizedBox(width: 2),
                  Icon(Icons.star, color: const Color(0xFFFFD700), size: 9),
                ],
              ],
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildCountdown() {
    return Center(
      child: TweenAnimationBuilder<double>(
        key: const ValueKey('race_start'),
        tween: Tween(begin: 2.0, end: 0.0),
        duration: const Duration(milliseconds: 800),
        curve: Curves.easeIn,
        builder: (context, scale, _) {
          return Opacity(
            opacity: scale > 1.0 ? (2.0 - scale) : (scale < 0 ? -scale : 1.0),
            child: Transform.scale(
              scale: scale > 1.0 ? scale - 1.0 : (scale < 0 ? -scale + 1.0 : 1.0),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 48, vertical: 24),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(20),
                  gradient: const LinearGradient(
                    colors: [Color(0xFFFFD700), Color(0xFFFF8C00)],
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFFFFD700).withValues(alpha: 0.6),
                      blurRadius: 40,
                      spreadRadius: 10,
                    ),
                  ],
                ),
                child: const Text(
                  'GO!',
                  style: TextStyle(
                    fontSize: 64,
                    fontWeight: FontWeight.w900,
                    color: Colors.white,
                    letterSpacing: 8,
                    shadows: [Shadow(color: Colors.black38, blurRadius: 15)],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildFooter(GameState state, GameState blocState) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Column(
        children: [
          if (!_showResults)
            Column(
              children: [
                Container(
                  height: 6,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(3),
                    color: Colors.white.withValues(alpha: 0.08),
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(3),
                    child: AnimatedBuilder(
                      animation: _raceController,
                      builder: (context, _) {
                        return FractionallySizedBox(
                          alignment: Alignment.centerLeft,
                          widthFactor: _raceController.value,
                          child: Container(
                            decoration: const BoxDecoration(
                              gradient: LinearGradient(
                                colors: [Color(0xFFFFD700), Color(0xFFFF8C00)],
                              ),
                              borderRadius: BorderRadius.horizontal(right: Radius.circular(3)),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ),
                const SizedBox(height: 4),
                AnimatedBuilder(
                  animation: _raceController,
                  builder: (context, _) {
                    final secs = ((1 - _raceController.value) * 10).toStringAsFixed(1);
                    return Text(
                      '${secs}s',
                      style: TextStyle(color: Colors.white.withValues(alpha: 0.3), fontSize: 10),
                    );
                  },
                ),
              ],
            ),
          if (_showResults && !_resultRevealed)
            TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: 1),
              duration: const Duration(milliseconds: 500),
              curve: Curves.easeOutCubic,
              builder: (context, val, _) {
                return Opacity(
                  opacity: val,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.45),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: const Color(0xFFFFD700).withValues(alpha: 0.35)),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.hourglass_empty, color: Color(0xFFFFD700), size: 16),
                        SizedBox(width: 6),
                        Text(
                          'ĐANG XỬ LÝ KẾT QUẢ...',
                          style: TextStyle(color: Color(0xFFFFD700), fontWeight: FontWeight.bold, letterSpacing: 1, fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
        ],
      ),
    );
  }

  Widget _buildResultsOverlay(GameState state, GameState blocState) {
    final isWin = blocState.hasWon;
    final winner = state.horses.firstWhere(
      (h) => h.number == state.winnerNumber,
      orElse: () => state.horses.first,
    );

    return AnimatedBuilder(
      animation: _resultAnimController,
      builder: (context, _) {
        return Opacity(
          opacity: _resultAnimController.value,
          child: Container(
            color: Colors.black.withValues(alpha: 0.7 * _resultAnimController.value),
            child: Center(
              child: Transform.scale(
                scale: 0.8 + _resultAnimController.value * 0.2,
                child: Container(
                  margin: const EdgeInsets.all(24),
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(24),
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: isWin
                          ? [const Color(0xFF1a3a1a), const Color(0xFF0a2a0a)]
                          : [const Color(0xFF3a1a1a), const Color(0xFF2a0a0a)],
                    ),
                    border: Border.all(
                      color: isWin ? const Color(0xFFFFD700).withValues(alpha: 0.5) : Colors.red.withValues(alpha: 0.5),
                      width: 2,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: isWin ? const Color(0xFFFFD700).withValues(alpha: 0.3) : Colors.red.withValues(alpha: 0.3),
                        blurRadius: 40,
                        spreadRadius: 10,
                      ),
                    ],
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            isWin ? Icons.emoji_events : Icons.sentiment_dissatisfied,
                            color: isWin ? const Color(0xFFFFD700) : Colors.redAccent,
                            size: 28,
                          ),
                          const SizedBox(width: 10),
                          Text(
                            isWin ? 'BẠN THẮNG!' : 'BẠN THUA!',
                            style: TextStyle(
                              fontSize: 28,
                              fontWeight: FontWeight.w900,
                              color: isWin ? const Color(0xFFFFD700) : Colors.redAccent,
                              letterSpacing: 2,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.3),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: winner.color.withValues(alpha: 0.3)),
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 50,
                              height: 50,
                              decoration: BoxDecoration(
                                gradient: LinearGradient(colors: [winner.color, winner.saddleColor]),
                                borderRadius: BorderRadius.circular(14),
                                boxShadow: [BoxShadow(color: winner.color.withValues(alpha: 0.5), blurRadius: 15)],
                              ),
                              child: Stack(
                                alignment: Alignment.center,
                                children: [
                                  Text('${winner.number}', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 22)),
                                  Positioned(
                                    bottom: 3,
                                    child: Icon(Icons.pets, size: 10, color: Colors.white.withValues(alpha: 0.5)),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text('NGỰA VỀ ĐÍCH ĐẦU TIÊN', style: TextStyle(color: Colors.white38, fontSize: 10, letterSpacing: 1)),
                                  const SizedBox(height: 2),
                                  Text(winner.name, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.white)),
                                  Text('Tỷ lệ: ${winner.odds}x', style: const TextStyle(color: Colors.white54, fontSize: 13)),
                                ],
                              ),
                            ),
                            const Icon(Icons.emoji_events, color: Color(0xFFFFD700), size: 32),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),
                      _buildAllResultsList(state),
                      const SizedBox(height: 14),
                      _buildSummary(state, isWin),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton(
                              onPressed: () {
                                final bloc = context.read<GameBloc>();
                                bloc.goHome();
                                Navigator.of(context).pushNamedAndRemoveUntil('/', (_) => false);
                              },
                              style: OutlinedButton.styleFrom(
                                side: BorderSide(color: Colors.white.withValues(alpha: 0.15)),
                                padding: const EdgeInsets.symmetric(vertical: 14),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                              ),
                              child: const Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(Icons.home_outlined, size: 18, color: Colors.white60),
                                  SizedBox(width: 6),
                                  Text('VỀ NHÀ', style: TextStyle(color: Colors.white60, letterSpacing: 1, fontWeight: FontWeight.w600)),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            flex: 2,
                            child: ElevatedButton(
                              onPressed: () {
                                _sound.playClick();
                                final bloc = context.read<GameBloc>();
                                bloc.goToBetting();
                                Navigator.of(context).pushNamedAndRemoveUntil('/', (_) => false);
                              },
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFFFFD700),
                                foregroundColor: const Color(0xFF0a0a1a),
                                padding: const EdgeInsets.symmetric(vertical: 14),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                                elevation: 8,
                                shadowColor: const Color(0xFFFFD700).withValues(alpha: 0.5),
                              ),
                              child: const Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(Icons.refresh, size: 20),
                                  SizedBox(width: 6),
                                  Text('ĐUA TIẾP', style: TextStyle(fontWeight: FontWeight.w900, letterSpacing: 2, fontSize: 15)),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildAllResultsList(GameState state) {
    if (_finishOrder == null) return const SizedBox();

    final medalColors = [const Color(0xFFFFD700), const Color(0xFFC0C0C0), const Color(0xFFCD7F32), Colors.white54];
    final labels = ['1st', '2nd', '3rd', '4th'];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('BẢNG XẾP HẠNG', style: TextStyle(color: Colors.white38, fontSize: 10, letterSpacing: 2)),
        const SizedBox(height: 8),
        ...List.generate(_finishOrder!.length, (pos) {
          final horseNum = _finishOrder![pos];
          final horse = state.horses.firstWhere((h) => h.number == horseNum);
          final userBetOnThis = state.bets.any((b) => b.horse.number == horseNum);

          return Container(
            margin: const EdgeInsets.only(bottom: 6),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
            decoration: BoxDecoration(
              color: userBetOnThis ? const Color(0xFFFFD700).withValues(alpha: 0.08) : Colors.white.withValues(alpha: 0.03),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: userBetOnThis ? const Color(0xFFFFD700).withValues(alpha: 0.3) : Colors.white.withValues(alpha: 0.05),
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 28,
                  height: 28,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: medalColors[pos.clamp(0, 3)].withValues(alpha: 0.2),
                    border: Border.all(color: medalColors[pos.clamp(0, 3)].withValues(alpha: 0.5)),
                  ),
                  child: Center(
                    child: pos < 3
                        ? Icon(Icons.emoji_events, color: medalColors[pos], size: 14)
                        : Text('${pos + 1}', style: TextStyle(color: medalColors[pos.clamp(0, 3)], fontWeight: FontWeight.bold, fontSize: 10)),
                  ),
                ),
                const SizedBox(width: 10),
                Container(
                  width: 26,
                  height: 26,
                  decoration: BoxDecoration(
                    color: horse.color,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: horse.saddleColor, width: 1.5),
                  ),
                  child: Center(
                    child: Text('${horse.number}', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12)),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        horse.name,
                        style: TextStyle(
                          color: userBetOnThis ? const Color(0xFFFFD700) : Colors.white,
                          fontWeight: FontWeight.w600,
                          fontSize: 13,
                        ),
                      ),
                      Text('Tỷ lệ: ${horse.odds}x', style: const TextStyle(color: Colors.white38, fontSize: 10)),
                    ],
                  ),
                ),
                Text(
                  labels[pos.clamp(0, 3)],
                  style: TextStyle(
                    color: medalColors[pos.clamp(0, 3)],
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                  ),
                ),
                if (userBetOnThis) ...[
                  const SizedBox(width: 4),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFD700).withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: const Text('CƯỢC', style: TextStyle(color: Color(0xFFFFD700), fontSize: 8, fontWeight: FontWeight.bold)),
                  ),
                ],
              ],
            ),
          );
        }),
      ],
    );
  }

  Widget _buildSummary(GameState state, bool hasWon) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.3),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          _buildStatChip('TỔNG CƯỢC', '${state.totalStake}', Colors.white),
          Container(width: 1, height: 30, color: Colors.white12),
          _buildStatChip(
            'SỐ DƯ',
            '${state.balance}',
            hasWon ? const Color(0xFFFFD700) : Colors.white,
          ),
          Container(width: 1, height: 30, color: Colors.white12),
          _buildStatChip('GIẢI', '#${state.raceNumber}', Colors.white),
        ],
      ),
    );
  }

  Widget _buildStatChip(String label, String value, Color color) {
    return Column(
      children: [
        Text(label, style: const TextStyle(color: Colors.white38, fontSize: 9, letterSpacing: 1)),
        const SizedBox(height: 2),
        Text(value, style: TextStyle(color: color, fontSize: 16, fontWeight: FontWeight.bold)),
      ],
    );
  }
}

class _StadiumBackgroundPainter extends CustomPainter {
  final double progress;
  _StadiumBackgroundPainter({required this.progress});

  @override
  void paint(Canvas canvas, Size size) {
    final bgPaint = Paint()..style = PaintingStyle.fill;
    bgPaint.shader = LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [
        Color.lerp(const Color(0xFF0a1628), const Color(0xFF0d2010), progress)!,
        Color.lerp(const Color(0xFF0d1f12), const Color(0xFF0d2818), progress)!,
        Color.lerp(const Color(0xFF0d2818), const Color(0xFF1a2a1a), progress)!,
      ],
    ).createShader(Rect.fromLTWH(0, 0, size.width, size.height));
    canvas.drawRect(Rect.fromLTWH(0, 0, size.width, size.height), bgPaint);

    final crowdPaint = Paint()..style = PaintingStyle.fill;
    crowdPaint.shader = LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [
        Colors.grey.shade800.withValues(alpha: 0.3),
        Colors.grey.shade900.withValues(alpha: 0.15),
        Colors.transparent,
      ],
    ).createShader(Rect.fromLTWH(0, 0, size.width, size.height * 0.12));
    canvas.drawRect(Rect.fromLTWH(0, 0, size.width, size.height * 0.12), crowdPaint);

    for (int i = 0; i < 15; i++) {
      final x = (i / 15) * size.width + math.sin(progress * math.pi * 2 + i * 0.5) * 2;
      final y = 5 + math.sin(progress * math.pi * 2 + i * 0.3) * 3;
      canvas.drawCircle(Offset(x, y), 1.5, Paint()..color = Colors.grey.shade700.withValues(alpha: 0.4));
    }
  }

  @override
  bool shouldRepaint(_StadiumBackgroundPainter old) => old.progress != progress;
}

class _ScanLinePainter extends CustomPainter {
  final double progress;
  _ScanLinePainter({required this.progress});

  @override
  void paint(Canvas canvas, Size size) {
    final linePaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.015)
      ..strokeWidth = 1;
    final y = progress * size.height;
    canvas.drawLine(Offset(0, y), Offset(size.width, y), linePaint);
  }

  @override
  bool shouldRepaint(_ScanLinePainter old) => old.progress != progress;
}

class _TrackTopRailPainter extends CustomPainter {
  final double progress;
  _TrackTopRailPainter({required this.progress});

  @override
  void paint(Canvas canvas, Size size) {
    final railPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.06)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    for (int i = 0; i < 3; i++) {
      final y = size.height * (i + 1) / 4;
      final dashWidth = 12.0 + math.sin(progress * math.pi * 2 + i) * 6;
      final dashGap = 8.0 + math.cos(progress * math.pi * 2 + i) * 3;
      double x = 0;
      while (x < size.width) {
        canvas.drawLine(Offset(x, y), Offset((x + dashWidth).clamp(0, size.width), y), railPaint);
        x += dashWidth + dashGap;
      }
    }
  }

  @override
  bool shouldRepaint(_TrackTopRailPainter old) => old.progress != progress;
}

class AnimatedBuilder extends AnimatedWidget {
  final Widget Function(BuildContext context, Widget? child) builder;
  final Widget? child;

  const AnimatedBuilder({
    super.key,
    required Animation<double> animation,
    required this.builder,
    this.child,
  }) : super(listenable: animation);

  @override
  Widget build(BuildContext context) => builder(context, child);
}
