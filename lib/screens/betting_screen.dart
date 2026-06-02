import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../services/game_bloc.dart';
import '../services/sound_service.dart';
import '../models/game_models.dart';
import 'race_screen.dart';

class BettingScreen extends StatefulWidget {
  const BettingScreen({super.key});

  @override
  State<BettingScreen> createState() => _BettingScreenState();
}

class _BettingScreenState extends State<BettingScreen> with TickerProviderStateMixin {
  late AnimationController _animController;
  late Animation<double> _fadeAnim;
  late Animation<double> _slideAnim;
  final _sound = SoundService();

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    );
    _fadeAnim = CurvedAnimation(parent: _animController, curve: Curves.easeOut);
    _slideAnim = Tween<double>(begin: 40.0, end: 0.0).animate(
      CurvedAnimation(parent: _animController, curve: Curves.easeOutCubic),
    );
    _animController.forward();
  }

  @override
  void dispose() {
    _animController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bloc = context.watch<GameBloc>();
    final state = bloc.state;

    return Scaffold(
      body: Stack(
        children: [
          Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0xFF0a0a1a), Color(0xFF12122e), Color(0xFF0a0a1a)],
              ),
            ),
          ),
          CustomPaint(
            size: Size.infinite,
            painter: _BgPatternPainter(),
          ),
          SafeArea(
            child: Column(
              children: [
                _buildHeader(context, bloc, state),
                Expanded(
                  child: AnimatedBuilder(
                    animation: _fadeAnim,
                    builder: (context, _) {
                      return Opacity(
                        opacity: _fadeAnim.value,
                        child: Transform.translate(
                          offset: Offset(0, _slideAnim.value),
                          child: _buildBody(context, bloc, state),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader(BuildContext context, GameBloc bloc, GameState state) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            const Color(0xFF12122e).withValues(alpha: 0.95),
            const Color(0xFF12122e).withValues(alpha: 0.0),
          ],
        ),
      ),
      child: Row(
        children: [
          GestureDetector(
            onTap: () {
              HapticFeedback.lightImpact();
              bloc.goHome();
              Navigator.pop(context);
            },
            child: Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withValues(alpha: 0.08),
                border: Border.all(color: Colors.white.withValues(alpha: 0.1)),
              ),
              child: const Icon(Icons.arrow_back, color: Colors.white70, size: 20),
            ),
          ),
          const Expanded(
            child: Text(
              'ĐẶT CƯỢC',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w900,
                color: Color(0xFFFFD700),
                letterSpacing: 3,
                shadows: [
                  Shadow(color: Color(0x40FFD700), blurRadius: 10),
                ],
              ),
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: const Color(0xFFFFD700).withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(30),
              border: Border.all(color: const Color(0xFFFFD700).withValues(alpha: 0.3)),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.account_balance_wallet, size: 14, color: Color(0xFFFFD700)),
                const SizedBox(width: 6),
                TweenAnimationBuilder<int>(
                  tween: IntTween(begin: 0, end: state.balance),
                  duration: const Duration(milliseconds: 600),
                  builder: (context, value, _) {
                    return Text(
                      '$value',
                      style: const TextStyle(
                        color: Color(0xFFFFD700),
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBody(BuildContext context, GameBloc bloc, GameState state) {
    return Column(
      children: [
        if (state.bets.isNotEmpty) _buildQuickSummary(state),
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
            itemCount: state.horses.length,
            itemBuilder: (context, index) {
              final horse = state.horses[index];
              final existingBet = state.bets.where((b) => b.horse.number == horse.number).firstOrNull;
              return _HorseCardItem(
                key: ValueKey(horse.number),
                horse: horse,
                existingStake: existingBet?.stake,
                balance: state.balance,
                index: index,
                onBet: (stake) {
                  _sound.playClick();
                  bloc.addBet(horse, stake);
                },
                onRemove: () {
                  _sound.playClick();
                  bloc.removeBet(horse.number);
                },
              );
            },
          ),
        ),
        if (state.bets.isNotEmpty)
          _buildBetSlip(context, bloc, state),
      ],
    );
  }

  Widget _buildQuickSummary(GameState state) {
    final totalWin = state.bets.fold<int>(0, (sum, b) => sum + b.potentialWin.toInt());
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            const Color(0xFFFFD700).withValues(alpha: 0.15),
            const Color(0xFFFF8C00).withValues(alpha: 0.1),
          ],
        ),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFFFD700).withValues(alpha: 0.3)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: const Color(0xFFFFD700).withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Icon(Icons.receipt_long, color: Color(0xFFFFD700), size: 18),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${state.bets.length} cược đã đặt · Tổng ${state.totalStake}',
                  style: const TextStyle(color: Colors.white70, fontSize: 12),
                ),
                Text(
                  'Nếu thắng: +$totalWin VND',
                  style: const TextStyle(color: Colors.greenAccent, fontSize: 12, fontWeight: FontWeight.w600),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: Colors.greenAccent.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              '+$totalWin',
              style: const TextStyle(color: Colors.greenAccent, fontWeight: FontWeight.w900, fontSize: 14),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBetSlip(BuildContext context, GameBloc bloc, GameState state) {
    final potentialWin = state.bets.fold<int>(0, (sum, b) => sum + b.potentialWin.toInt());
    return Container(
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF1a1a3e), Color(0xFF0a0a1a)],
        ),
        border: Border(top: BorderSide(color: const Color(0xFFFFD700).withValues(alpha: 0.3))),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFFFFD700).withValues(alpha: 0.08),
            blurRadius: 20,
            offset: const Offset(0, -5),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(width: 40, height: 4, decoration: BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(2))),
              const SizedBox(height: 12),
              Row(
                children: [
                  ...state.bets.take(4).map((bet) {
                    return Container(
                      margin: const EdgeInsets.only(right: 6),
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(colors: [bet.horse.color, bet.horse.saddleColor]),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: bet.horse.saddleColor, width: 2),
                        boxShadow: [BoxShadow(color: bet.horse.color.withValues(alpha: 0.4), blurRadius: 8)],
                      ),
                      child: Center(
                        child: Text('${bet.horse.number}', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 13)),
                      ),
                    );
                  }),
                ],
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                height: 54,
                child: ElevatedButton(
                  onPressed: () {
                    _sound.playBet();
                    bloc.startRace();
                    Navigator.of(context).push(
                      PageRouteBuilder(
                        pageBuilder: (_, __, ___) => const RaceScreen(),
                        transitionsBuilder: (_, animation, __, child) => FadeTransition(opacity: animation, child: ScaleTransition(scale: Tween<double>(begin: 0.95, end: 1.0).animate(CurvedAnimation(parent: animation, curve: Curves.easeOutCubic)), child: child)),
                        transitionDuration: const Duration(milliseconds: 400),
                      ),
                    );
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFFFD700),
                    foregroundColor: const Color(0xFF0a0a1a),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    elevation: 8,
                    shadowColor: const Color(0xFFFFD700).withValues(alpha: 0.5),
                  ),
                  child: const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.flag, size: 22),
                      SizedBox(width: 8),
                      Text('BẮT ĐẦU ĐUA', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900, letterSpacing: 2)),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _HorseCardItem extends StatefulWidget {
  final Horse horse;
  final int? existingStake;
  final int balance;
  final int index;
  final Function(int) onBet;
  final VoidCallback onRemove;

  const _HorseCardItem({
    super.key,
    required this.horse,
    this.existingStake,
    required this.balance,
    required this.index,
    required this.onBet,
    required this.onRemove,
  });

  @override
  State<_HorseCardItem> createState() => _HorseCardItemState();
}

class _HorseCardItemState extends State<_HorseCardItem> with SingleTickerProviderStateMixin {
  bool _expanded = false;
  final _stakeCtrl = TextEditingController();
  late AnimationController _pulseController;
  late Animation<double> _pulseAnim;

  @override
  void initState() {
    super.initState();
    if (widget.existingStake != null) {
      _stakeCtrl.text = widget.existingStake.toString();
      _expanded = true;
    }
    _pulseController = AnimationController(
      duration: const Duration(milliseconds: 1500),
      vsync: this,
    )..repeat(reverse: true);
    _pulseAnim = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _stakeCtrl.dispose();
    _pulseController.dispose();
    super.dispose();
  }

  Color get _oddsColor {
    if (widget.horse.odds <= 2.0) return Colors.greenAccent;
    if (widget.horse.odds <= 3.5) return Colors.lightGreenAccent;
    if (widget.horse.odds <= 5.0) return Colors.yellow;
    return Colors.orange;
  }

  void _placeQuickBet(int amount) {
    if (amount > widget.balance) {
      HapticFeedback.heavyImpact();
      _showSnackBar('Số dư không đủ!');
      return;
    }
    HapticFeedback.mediumImpact();
    _stakeCtrl.text = amount.toString();
    widget.onBet(amount);
    setState(() => _expanded = true);
  }

  void _placeCustomBet() {
    final amount = int.tryParse(_stakeCtrl.text);
    if (amount == null || amount <= 0) {
      HapticFeedback.lightImpact();
      _showSnackBar('Nhập số tiền hợp lệ!');
      return;
    }
    if (amount > widget.balance) {
      HapticFeedback.heavyImpact();
      _showSnackBar('Số dư không đủ!');
      return;
    }
    HapticFeedback.mediumImpact();
    widget.onBet(amount);
    setState(() => _expanded = true);
  }

  void _showSnackBar(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: Colors.red.shade700,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final hasBet = widget.existingStake != null && widget.existingStake! > 0;

    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.0, end: 1.0),
      duration: Duration(milliseconds: 400 + widget.index * 60),
      curve: Curves.easeOutCubic,
      builder: (context, anim, cardContent) {
        return Transform.translate(
          offset: Offset(0, 30 * (1 - anim)),
          child: Opacity(opacity: anim, child: cardContent),
        );
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
        margin: const EdgeInsets.only(bottom: 12),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: hasBet
                ? [widget.horse.color.withValues(alpha: 0.18), widget.horse.color.withValues(alpha: 0.08)]
                : [Colors.white.withValues(alpha: 0.05), Colors.white.withValues(alpha: 0.02)],
          ),
          border: Border.all(
            color: hasBet ? widget.horse.color.withValues(alpha: 0.5) : Colors.white.withValues(alpha: 0.07),
            width: hasBet ? 2 : 1,
          ),
          boxShadow: hasBet
              ? [BoxShadow(color: widget.horse.color.withValues(alpha: 0.15), blurRadius: 20, offset: const Offset(0, 6))]
              : [BoxShadow(color: Colors.black.withValues(alpha: 0.2), blurRadius: 10, offset: const Offset(0, 4))],
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(20),
            onTap: () => setState(() => _expanded = !_expanded),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  Row(
                    children: [
                      AnimatedBuilder(
                        animation: _pulseAnim,
                        builder: (context, _) {
                          return Container(
                            width: 54,
                            height: 54,
                            decoration: BoxDecoration(
                              gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [widget.horse.color, widget.horse.saddleColor]),
                              borderRadius: BorderRadius.circular(16),
                              boxShadow: [
                                BoxShadow(
                                  color: widget.horse.color.withValues(alpha: 0.35 + _pulseAnim.value * 0.25),
                                  blurRadius: 12 + _pulseAnim.value * 8,
                                  offset: const Offset(0, 3),
                                ),
                              ],
                            ),
                            child: Stack(
                              alignment: Alignment.center,
                              children: [
                                Text(
                                  '${widget.horse.number}',
                                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 24),
                                ),
                                Positioned(
                                  right: 2, bottom: 2,
                                  child: Icon(Icons.pets, size: 11, color: Colors.white.withValues(alpha: 0.5)),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: widget.horse.color.withValues(alpha: 0.25),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Text('#${widget.horse.number}', style: TextStyle(color: _contrastColor(widget.horse.color), fontWeight: FontWeight.bold, fontSize: 11)),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(widget.horse.name, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16), overflow: TextOverflow.ellipsis),
                                ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Row(
                              children: [
                                Icon(Icons.trending_up, color: _oddsColor, size: 14),
                                const SizedBox(width: 4),
                                Text('Tỷ lệ: ${widget.horse.odds}x', style: TextStyle(color: _oddsColor, fontSize: 13, fontWeight: FontWeight.w500)),
                              ],
                            ),
                          ],
                        ),
                      ),
                      if (hasBet) ...[
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            TweenAnimationBuilder<int>(
                              tween: IntTween(begin: 0, end: widget.existingStake!),
                              duration: const Duration(milliseconds: 400),
                              builder: (context, value, _) {
                                return Text('$value', style: const TextStyle(color: Color(0xFFFFD700), fontWeight: FontWeight.bold, fontSize: 22));
                              },
                            ),
                            Text('= ${(widget.existingStake! * widget.horse.odds).toInt()}', style: const TextStyle(color: Colors.greenAccent, fontSize: 12)),
                          ],
                        ),
                        const SizedBox(width: 8),
                        AnimatedBuilder(
                          animation: _pulseAnim,
                          builder: (context, _) {
                            return GestureDetector(
                              onTap: () {
                                HapticFeedback.lightImpact();
                                _stakeCtrl.clear();
                                widget.onRemove();
                              },
                              child: Container(
                                width: 28,
                                height: 28,
                                decoration: BoxDecoration(shape: BoxShape.circle, color: Colors.red.withValues(alpha: 0.15 + _pulseAnim.value * 0.1)),
                                child: const Icon(Icons.close, color: Colors.redAccent, size: 16),
                              ),
                            );
                          },
                        ),
                      ] else
                        Icon(_expanded ? Icons.expand_less : Icons.expand_more, color: Colors.white30),
                    ],
                  ),
                  if (_expanded) ...[
                    const SizedBox(height: 16),
                    Container(height: 1, decoration: BoxDecoration(gradient: LinearGradient(colors: [Colors.transparent, widget.horse.color.withValues(alpha: 0.3), Colors.transparent]))),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        for (final amount in [10, 50, 100, 200])
                          Expanded(
                            child: GestureDetector(
                              onTap: () => _placeQuickBet(amount),
                              child: Container(
                                margin: const EdgeInsets.symmetric(horizontal: 3),
                                padding: const EdgeInsets.symmetric(vertical: 12),
                                decoration: BoxDecoration(
                                  color: amount <= widget.balance ? widget.horse.color.withValues(alpha: 0.15) : Colors.white.withValues(alpha: 0.03),
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(color: amount <= widget.balance ? widget.horse.color.withValues(alpha: 0.3) : Colors.white.withValues(alpha: 0.05)),
                                ),
                                child: Text('$amount', textAlign: TextAlign.center, style: TextStyle(color: amount <= widget.balance ? Colors.white : Colors.white30, fontWeight: FontWeight.w700, fontSize: 13)),
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _stakeCtrl,
                            keyboardType: TextInputType.number,
                            textAlign: TextAlign.center,
                            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 18),
                            decoration: InputDecoration(
                              hintText: 'Số tiền tùy chỉnh...',
                              hintStyle: const TextStyle(color: Colors.white30),
                              filled: true,
                              fillColor: Colors.white.withValues(alpha: 0.08),
                              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                              focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: widget.horse.color, width: 1.5)),
                            ),
                            onSubmitted: (_) => _placeCustomBet(),
                          ),
                        ),
                        const SizedBox(width: 10),
                        GestureDetector(
                          onTap: _placeCustomBet,
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                            decoration: BoxDecoration(
                              gradient: LinearGradient(colors: [widget.horse.color, widget.horse.saddleColor]),
                              borderRadius: BorderRadius.circular(12),
                              boxShadow: [BoxShadow(color: widget.horse.color.withValues(alpha: 0.4), blurRadius: 10, offset: const Offset(0, 3))],
                            ),
                            child: const Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.add_circle_outline, color: Colors.white, size: 20),
                                SizedBox(width: 6),
                                Text('ĐẶT', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 14, letterSpacing: 1)),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Color _contrastColor(Color c) {
    return (0.299 * c.r + 0.587 * c.g + 0.114 * c.b) > 0.5 ? Colors.black87 : Colors.white;
  }
}

class _BgPatternPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white.withValues(alpha: 0.015)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;

    for (double y = 0; y < size.height; y += 40) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }
    for (double x = 0; x < size.width; x += 40) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
    }
  }

  @override
  bool shouldRepaint(_BgPatternPainter old) => false;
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
