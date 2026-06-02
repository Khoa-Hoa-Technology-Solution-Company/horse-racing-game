import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../services/game_bloc.dart';
import '../models/game_models.dart';
import '../services/sound_service.dart';
import 'home_screen.dart';

class ResultScreen extends StatefulWidget {
  const ResultScreen({super.key});

  @override
  State<ResultScreen> createState() => _ResultScreenState();
}

class _ResultScreenState extends State<ResultScreen>
    with TickerProviderStateMixin {
  late AnimationController _scaleController;
  late AnimationController _slideController;
  late AnimationController _pulseController;
  late AnimationController _confettiController;
  late AnimationController _burstController;
  late Animation<double> _scaleAnim;
  late Animation<Offset> _slideAnim;
  late Animation<double> _pulseAnim;
  late Animation<double> _burstAnim;
  final _sound = SoundService();

  @override
  void initState() {
    super.initState();

    _scaleController = AnimationController(
      duration: const Duration(milliseconds: 700),
      vsync: this,
    );
    _slideController = AnimationController(
      duration: const Duration(milliseconds: 500),
      vsync: this,
    );
    _pulseController = AnimationController(
      duration: const Duration(milliseconds: 1200),
      vsync: this,
    );
    _confettiController = AnimationController(
      duration: const Duration(seconds: 4),
      vsync: this,
    );
    _burstController = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    );

    _scaleAnim = CurvedAnimation(
      parent: _scaleController,
      curve: Curves.elasticOut,
    );
    _slideAnim = Tween<Offset>(
      begin: const Offset(0, 1),
      end: Offset.zero,
    ).animate(CurvedAnimation(
      parent: _slideController,
      curve: Curves.easeOutCubic,
    ));
    _pulseAnim = Tween<double>(begin: 1.0, end: 1.12).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );
    _burstAnim = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _burstController, curve: Curves.easeOut),
    );

    _scaleController.forward();
    Future.delayed(const Duration(milliseconds: 200), () {
      if (mounted) {
        _slideController.forward();
        _pulseController.repeat(reverse: true);
        if (mounted) {
          final bloc = context.read<GameBloc>();
          if (bloc.state.hasWon) {
            _confettiController.repeat();
            _burstController.forward();
          }
        }
      }
    });
  }

  @override
  void dispose() {
    _scaleController.dispose();
    _slideController.dispose();
    _pulseController.dispose();
    _confettiController.dispose();
    _burstController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bloc = context.watch<GameBloc>();
    final state = bloc.state;
    final isWin = state.hasWon;

    return Scaffold(
      body: Stack(
        children: [
          Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: isWin
                    ? [const Color(0xFF0a0a1a), const Color(0xFF0d2d0d), const Color(0xFF1a4a1a)]
                    : [const Color(0xFF0a0a1a), const Color(0xFF2e0a0a), const Color(0xFF3a1a1a)],
              ),
            ),
          ),
          if (isWin)
            AnimatedBuilder(
              animation: _confettiController,
              builder: (context, _) {
                return CustomPaint(
                  size: Size.infinite,
                  painter: _ConfettiPainter(progress: _confettiController.value),
                );
              },
            ),
          if (isWin)
            AnimatedBuilder(
              animation: _burstAnim,
              builder: (context, _) {
                return CustomPaint(
                  size: Size.infinite,
                  painter: _BurstPainter(progress: _burstAnim.value),
                );
              },
            ),
          if (isWin)
            Positioned.fill(
              child: IgnorePointer(
                child: AnimatedBuilder(
                  animation: _burstAnim,
                  builder: (context, _) {
                    return Container(
                      decoration: BoxDecoration(
                        gradient: RadialGradient(
                          center: Alignment.topCenter,
                          radius: 1.2,
                          colors: [
                            const Color(0x40FFD700).withValues(alpha: _burstAnim.value * 0.6),
                            Colors.transparent,
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
          SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    ScaleTransition(scale: _scaleAnim, child: _buildTrophy(isWin)),
                    const SizedBox(height: 20),
                    SlideTransition(position: _slideAnim, child: _buildResultCard(context, state, bloc, isWin)),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTrophy(bool isWin) {
    return Column(
      children: [
        ScaleTransition(
          scale: _pulseAnim,
          child: Stack(
            alignment: Alignment.center,
            children: [
              if (isWin)
                AnimatedBuilder(
                  animation: _burstAnim,
                  builder: (context, _) {
                    return Container(
                      width: 200 * _burstAnim.value,
                      height: 200 * _burstAnim.value,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: RadialGradient(
                          colors: [
                            const Color(0x60FFD700).withValues(alpha: 1 - _burstAnim.value),
                            Colors.transparent,
                          ],
                        ),
                      ),
                    );
                  },
                ),
              Container(
                width: 140,
                height: 140,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: isWin
                        ? [const Color(0xFFFFD700), const Color(0xFFFF8C00), const Color(0xFFFF4500)]
                        : [Colors.grey.shade600, Colors.grey.shade800],
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: isWin
                          ? const Color(0xFFFFD700).withValues(alpha: 0.7)
                          : Colors.grey.withValues(alpha: 0.3),
                      blurRadius: 50,
                      spreadRadius: 15,
                    ),
                  ],
                ),
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Icon(
                      isWin ? Icons.emoji_events : Icons.sentiment_dissatisfied,
                      size: 70,
                      color: Colors.white,
                    ),
                    Positioned.fill(
                      child: Container(
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: RadialGradient(
                            colors: [
                              Colors.white.withValues(alpha: 0.15),
                              Colors.transparent,
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        ShaderMask(
          shaderCallback: (bounds) => LinearGradient(
            colors: isWin
                ? [const Color(0xFFFFD700), const Color(0xFFFF8C00), const Color(0xFFFFD700)]
                : [Colors.grey.shade400, Colors.grey.shade600],
            stops: const [0.0, 0.5, 1.0],
          ).createShader(bounds),
          child: Text(
            isWin ? 'CHÚC MỪNG!' : 'CHƯA MAY!',
            style: const TextStyle(
              fontSize: 40,
              fontWeight: FontWeight.w900,
              color: Colors.white,
              letterSpacing: 3,
            ),
          ),
        ),
        const SizedBox(height: 6),
        if (isWin)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            decoration: BoxDecoration(
              color: const Color(0xFFFFD700).withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: const Color(0xFFFFD700).withValues(alpha: 0.3)),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.local_fire_department, color: Color(0xFFFFD700), size: 18),
                const SizedBox(width: 6),
                Text(
                  'Giải #${context.read<GameBloc>().state.raceNumber}',
                  style: const TextStyle(color: Color(0xFFFFD700), fontWeight: FontWeight.w700, fontSize: 14),
                ),
              ],
            ),
          )
        else
          Text(
            'Ngựa bạn chọn chưa thắng',
            style: TextStyle(
              fontSize: 14,
              color: Colors.white.withValues(alpha: 0.45),
              letterSpacing: 1,
            ),
          ),
      ],
    );
  }

  Widget _buildResultCard(BuildContext context, GameState state, GameBloc bloc, bool isWin) {
    final winner = state.horses.firstWhere(
      (h) => h.number == state.winnerNumber,
      orElse: () => state.horses.first,
    );

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Colors.white.withValues(alpha: 0.07),
            Colors.white.withValues(alpha: 0.03),
          ],
        ),
        border: Border.all(
          color: isWin ? const Color(0xFFFFD700).withValues(alpha: 0.35) : Colors.white.withValues(alpha: 0.08),
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.35),
            blurRadius: 30,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: winner.color.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: winner.color.withValues(alpha: 0.25)),
            ),
            child: Row(
              children: [
                Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(colors: [winner.color, winner.saddleColor]),
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [BoxShadow(color: winner.color.withValues(alpha: 0.5), blurRadius: 15)],
                  ),
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      Text(
                        '${winner.number}',
                        style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 26),
                      ),
                      Positioned(
                        bottom: 4,
                        child: Icon(Icons.pets, size: 12, color: Colors.white.withValues(alpha: 0.5)),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('NGỰA THẮNG', style: TextStyle(color: Colors.white38, fontSize: 10, letterSpacing: 2)),
                      const SizedBox(height: 4),
                      Text(winner.name, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Colors.white)),
                      Text('Tỷ lệ: ${winner.odds}x', style: const TextStyle(color: Colors.white54, fontSize: 13)),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  decoration: BoxDecoration(
                    color: winner.color.withValues(alpha: 0.25),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: winner.color.withValues(alpha: 0.35)),
                  ),
                  child: Text(
                    '#${winner.number}',
                    style: TextStyle(color: _contrast(winner.color), fontWeight: FontWeight.bold, fontSize: 14),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 16),

          if (isWin) ...[
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [const Color(0xFFFFD700).withValues(alpha: 0.2), const Color(0xFFFF8C00).withValues(alpha: 0.1)],
                ),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xFFFFD700).withValues(alpha: 0.25)),
              ),
              child: Column(
                children: [
                  const Text('SỐ TIỀN THẮNG', style: TextStyle(color: Colors.white38, fontSize: 10, letterSpacing: 2)),
                  const SizedBox(height: 6),
                  TweenAnimationBuilder<int>(
                    tween: IntTween(begin: 0, end: state.winAmount),
                    duration: const Duration(milliseconds: 1500),
                    curve: Curves.easeOutCubic,
                    builder: (context, value, _) {
                      return Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(Icons.add_circle, color: Color(0xFFFFD700), size: 36),
                          const SizedBox(width: 8),
                          Text(
                            '+$value',
                            style: const TextStyle(fontSize: 48, fontWeight: FontWeight.w900, color: Color(0xFFFFD700), height: 1),
                          ),
                        ],
                      );
                    },
                  ),
                  const Text('VND', style: TextStyle(color: Color(0xFFFFD700), fontSize: 14, fontWeight: FontWeight.w300)),
                ],
              ),
            ),
            const SizedBox(height: 14),
          ],

          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.04),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              children: [
                _buildStatItem('TỔNG CƯỢC', '${state.totalStake}', Colors.white),
                Container(width: 1, height: 40, color: Colors.white12),
                _buildStatItem('SỐ DƯ MỚI', '${state.balance}', isWin ? const Color(0xFFFFD700) : Colors.white),
                Container(width: 1, height: 40, color: Colors.white12),
                _buildStatItem('GIẢI ĐẤU', '#${state.raceNumber}', Colors.white),
              ],
            ),
          ),

          const SizedBox(height: 20),

          if (state.bets.isNotEmpty) ...[
            Align(
              alignment: Alignment.centerLeft,
              child: Text('CÁC CƯỢC ĐÃ ĐẶT', style: TextStyle(color: Colors.white.withValues(alpha: 0.35), fontSize: 10, letterSpacing: 2)),
            ),
            const SizedBox(height: 8),
            ...state.bets.map((bet) {
              final won = bet.horse.number == state.winnerNumber;
              return Container(
                margin: const EdgeInsets.only(bottom: 6),
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: won ? Colors.green.withValues(alpha: 0.12) : Colors.white.withValues(alpha: 0.03),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: won ? Colors.green.withValues(alpha: 0.25) : Colors.white.withValues(alpha: 0.05)),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 28,
                      height: 28,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(colors: [bet.horse.color, bet.horse.saddleColor]),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Center(
                        child: Text('${bet.horse.number}', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12)),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(bet.horse.name, style: TextStyle(color: won ? Colors.greenAccent : Colors.white70, fontWeight: FontWeight.w600, fontSize: 14)),
                    ),
                    Text(
                      '${bet.stake} x ${bet.horse.odds} = ${bet.potentialWin.toInt()}',
                      style: TextStyle(color: won ? Colors.greenAccent : Colors.white38, fontSize: 11),
                    ),
                    const SizedBox(width: 8),
                    Icon(won ? Icons.check_circle : Icons.cancel, size: 16, color: won ? Colors.greenAccent : Colors.red.shade300),
                  ],
                ),
              );
            }),
          ],

          const SizedBox(height: 20),

          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () {
                    HapticFeedback.lightImpact();
                    bloc.goHome();
                    Navigator.of(context).pushAndRemoveUntil(
                      MaterialPageRoute(builder: (_) => const HomeScreen()),
                      (_) => false,
                    );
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
                      Text('VỀ TRANG CHỦ', style: TextStyle(color: Colors.white60, letterSpacing: 1, fontWeight: FontWeight.w600)),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                flex: 2,
                child: ElevatedButton(
                  onPressed: () {
                    HapticFeedback.heavyImpact();
                    _sound.playClick();
                    bloc.goToBetting();
                    Navigator.of(context).pushAndRemoveUntil(
                      MaterialPageRoute(builder: (_) => const HomeScreen()),
                      (_) => false,
                    );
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
    );
  }

  Widget _buildStatItem(String label, String value, Color valueColor) {
    return Expanded(
      child: Column(
        children: [
          Text(label, style: const TextStyle(color: Colors.white38, fontSize: 9, letterSpacing: 1)),
          const SizedBox(height: 4),
          Text(
            value,
            style: TextStyle(color: valueColor, fontSize: 18, fontWeight: FontWeight.bold),
          ),
        ],
      ),
    );
  }

  Color _contrast(Color c) {
    return (0.299 * c.r + 0.587 * c.g + 0.114 * c.b) > 0.5 ? Colors.black87 : Colors.white;
  }
}

class _ConfettiPainter extends CustomPainter {
  final double progress;
  _ConfettiPainter({required this.progress});

  @override
  void paint(Canvas canvas, Size size) {
    final rng = math.Random(42);
    for (int i = 0; i < 50; i++) {
      final x = rng.nextDouble() * size.width;
      final y = (rng.nextDouble() - 0.1 + progress * 1.5) * size.height;
      if (y > size.height) continue;

      final px = x + math.sin(progress * math.pi * 2 + i) * 20;
      final py = y;

      final colors = [
        const Color(0xFFFFD700), const Color(0xFFFF8C00), const Color(0xFF00CED1),
        const Color(0xFFFF69B4), const Color(0xFF7CFC00), const Color(0xFFFF4500),
        Colors.white,
      ];
      final alpha = (0.6 - progress * 0.5).clamp(0.1, 0.8);
      final paint = Paint()..color = colors[i % colors.length].withValues(alpha: alpha);

      final shape = rng.nextInt(3);
      if (shape == 0) {
        canvas.drawRect(Rect.fromCenter(center: Offset(px, py), width: 8, height: 5), paint);
      } else if (shape == 1) {
        canvas.drawCircle(Offset(px, py), 4, paint);
      } else {
        final path = Path()..moveTo(px, py - 5)..lineTo(px + 4, py + 3)..lineTo(px - 4, py + 3)..close();
        canvas.drawPath(path, paint);
      }
    }
  }

  @override
  bool shouldRepaint(_ConfettiPainter old) => old.progress != progress;
}

class _BurstPainter extends CustomPainter {
  final double progress;
  _BurstPainter({required this.progress});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height * 0.3);
    final paint = Paint();

    for (int i = 0; i < 12; i++) {
      final angle = i * math.pi / 6;
      final inner = 60 * progress;
      final outer = (80 + 40 * math.sin(i * 0.7)) * progress;
      final alpha = (0.6 - progress * 0.4).clamp(0.0, 0.6);
      paint.color = const Color(0xFFFFD700).withValues(alpha: alpha);
      paint.style = PaintingStyle.stroke;
      paint.strokeWidth = 3 * (1 - progress * 0.5);

      canvas.drawLine(
        Offset(center.dx + math.cos(angle) * inner, center.dy + math.sin(angle) * inner),
        Offset(center.dx + math.cos(angle) * outer, center.dy + math.sin(angle) * outer),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_BurstPainter old) => old.progress != progress;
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
