import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../services/game_bloc.dart';
import '../models/game_models.dart';
import '../services/sound_service.dart';
import 'betting_screen.dart';
import 'history_screen.dart';
import 'login_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with TickerProviderStateMixin {
  late AnimationController _bgAnimController;
  late Animation<double> _bgAnim;
  late AnimationController _cardAnimController;
  late Animation<double> _cardAnim;
  late AnimationController _starAnimController;
  late AnimationController _floatAnimController;
  late Animation<double> _floatAnim;
  final _sound = SoundService();

  @override
  void initState() {
    super.initState();
    _bgAnimController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 6),
    )..repeat(reverse: true);
    _bgAnim = CurvedAnimation(parent: _bgAnimController, curve: Curves.easeInOut);

    _cardAnimController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    )..repeat(reverse: true);
    _cardAnim = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _cardAnimController, curve: Curves.easeInOut),
    );

    _starAnimController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 4),
    )..repeat();

    _floatAnimController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 3),
    )..repeat(reverse: true);
    _floatAnim = CurvedAnimation(parent: _floatAnimController, curve: Curves.easeInOut);

    Future.delayed(const Duration(milliseconds: 300), () {
      if (mounted) _cardAnimController.forward();
    });
  }

  @override
  void dispose() {
    _bgAnimController.dispose();
    _cardAnimController.dispose();
    _starAnimController.dispose();
    _floatAnimController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bloc = context.watch<GameBloc>();
    final state = bloc.state;
    final user = bloc.currentUser;

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: _buildAppBar(bloc, user),
      body: Stack(
        children: [
          AnimatedBuilder(
            animation: _bgAnim,
            builder: (context, _) {
              return Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      Color.lerp(const Color(0xFF0a0a1a), const Color(0xFF1a0533), _bgAnim.value)!,
                      Color.lerp(const Color(0xFF1a0a2e), const Color(0xFF2d1b4e), _bgAnim.value)!,
                      Color.lerp(const Color(0xFF0f1929), const Color(0xFF1a2a1a), _bgAnim.value)!,
                    ],
                  ),
                ),
              );
            },
          ),
          AnimatedBuilder(
            animation: _starAnimController,
            builder: (context, _) {
              return CustomPaint(
                size: Size.infinite,
                painter: _StarFieldPainter(
                  animation: _starAnimController.value,
                  seed: 42,
                ),
              );
            },
          ),
          AnimatedBuilder(
            animation: _starAnimController,
            builder: (context, _) {
              return CustomPaint(
                size: Size.infinite,
                painter: _StarFieldPainter(
                  animation: _starAnimController.value + 0.5,
                  seed: 137,
                ),
              );
            },
          ),
          Positioned.fill(
            child: IgnorePointer(
              child: Container(
                decoration: BoxDecoration(
                  gradient: RadialGradient(
                    center: Alignment.topCenter,
                    radius: 1.5,
                    colors: [
                      const Color(0xFF2d1b69).withValues(alpha: 0.2),
                      const Color(0xFF0d4020).withValues(alpha: 0.15),
                      Colors.transparent,
                    ],
                  ),
                ),
              ),
            ),
          ),
          Positioned.fill(
            child: IgnorePointer(
              child: AnimatedBuilder(
                animation: _floatAnim,
                builder: (context, _) {
                  return CustomPaint(
                    size: Size.infinite,
                    painter: _FloatingParticlePainter(
                      progress: _floatAnim.value,
                    ),
                  );
                },
              ),
            ),
          ),
          SafeArea(
            child: Column(
              children: [
                const SizedBox(height: 8),
                AnimatedBuilder(
                  animation: _cardAnim,
                  builder: (context, _) {
                    return Transform.translate(
                      offset: Offset(0, 8 * math.sin(_cardAnim.value * math.pi)),
                      child: Opacity(
                        opacity: 0.8 + _cardAnim.value * 0.2,
                        child: _buildWalletCard(state, user),
                      ),
                    );
                  },
                ),
                const SizedBox(height: 20),
                Expanded(
                  child: _buildMenu(bloc, state),
                ),
                const SizedBox(height: 16),
              ],
            ),
          ),
        ],
      ),
    );
  }

  PreferredSizeWidget _buildAppBar(GameBloc bloc, UserModel? user) {
    return AppBar(
      backgroundColor: Colors.transparent,
      elevation: 0,
      automaticallyImplyLeading: false,
      title: Row(
        children: [
          AnimatedBuilder(
            animation: _cardAnim,
            builder: (context, _) {
              return Transform.scale(
                scale: 0.9 + _cardAnim.value * 0.1,
                child: Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: const LinearGradient(
                      colors: [Color(0xFFFFD700), Color(0xFFFF8C00)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFFFFD700).withValues(alpha: 0.4 + _cardAnim.value * 0.3),
                        blurRadius: 12 + _cardAnim.value * 8,
                      ),
                    ],
                  ),
                  child: const Icon(Icons.emoji_events, size: 22, color: Colors.white),
                ),
              );
            },
          ),
          const SizedBox(width: 12),
          ShaderMask(
            shaderCallback: (bounds) => const LinearGradient(
              colors: [Color(0xFFFFD700), Color(0xFFFF8C00), Color(0xFFFFD700)],
              stops: [0.0, 0.5, 1.0],
            ).createShader(bounds),
            child: const Text(
              'ĐUA NGỰA',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w900,
                color: Colors.white,
                letterSpacing: 3,
              ),
            ),
          ),
        ],
      ),
      actions: [
        IconButton(
          icon: AnimatedBuilder(
            animation: _cardAnim,
            builder: (context, _) {
              return Icon(
                Icons.volume_up,
                color: Colors.white.withValues(alpha: 0.5 + _cardAnim.value * 0.3),
              );
            },
          ),
          onPressed: () {},
        ),
        PopupMenuButton<String>(
          icon: const Icon(Icons.account_circle, color: Colors.white70),
          color: const Color(0xFF12122a),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: BorderSide(color: Colors.white.withValues(alpha: 0.1)),
          ),
          onSelected: (v) async {
            if (v == 'logout') {
              await bloc.logout();
              if (!mounted) return;
              Navigator.of(context).pushAndRemoveUntil(
                MaterialPageRoute(builder: (_) => const LoginScreen()),
                (_) => false,
              );
            } else if (v == 'reset') {
              _showResetDialog(context, bloc);
            }
          },
          itemBuilder: (ctx) => [
            PopupMenuItem(
              value: 'profile',
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFD700).withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(Icons.person, color: Color(0xFFFFD700), size: 18),
                  ),
                  const SizedBox(width: 10),
                  Text(
                    user?.displayName ?? user?.username ?? 'Player',
                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
                  ),
                ],
              ),
            ),
            const PopupMenuDivider(),
            PopupMenuItem(
              value: 'reset',
              child: Row(
                children: [
                  const Icon(Icons.refresh, color: Colors.orangeAccent, size: 18),
                  const SizedBox(width: 10),
                  const Text('Chơi lại', style: TextStyle(color: Colors.orangeAccent)),
                ],
              ),
            ),
            PopupMenuItem(
              value: 'logout',
              child: Row(
                children: [
                  const Icon(Icons.logout, color: Colors.redAccent, size: 18),
                  const SizedBox(width: 10),
                  const Text('Đăng xuất', style: TextStyle(color: Colors.redAccent)),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(width: 4),
      ],
    );
  }

  Widget _buildWalletCard(GameState state, UserModel? user) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            const Color(0xFF1a1a3e).withValues(alpha: 0.9),
            const Color(0xFF252550).withValues(alpha: 0.7),
          ],
        ),
        border: Border.all(
          color: const Color(0xFFFFD700).withValues(alpha: 0.3),
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFFFFD700).withValues(alpha: 0.08),
            blurRadius: 30,
            spreadRadius: 2,
          ),
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.4),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFD700).withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Text(
                        'SỐ DƯ TÀI KHOẢN',
                        style: TextStyle(
                          color: Colors.white38,
                          fontSize: 10,
                          letterSpacing: 2,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        TweenAnimationBuilder<int>(
                          tween: IntTween(begin: 0, end: state.balance),
                          duration: const Duration(milliseconds: 1000),
                          curve: Curves.easeOutCubic,
                          builder: (context, value, _) {
                            return ShaderMask(
                              shaderCallback: (bounds) => const LinearGradient(
                                colors: [Color(0xFFFFD700), Color(0xFFFF8C00)],
                              ).createShader(bounds),
                              child: Text(
                                '$value',
                                style: const TextStyle(
                                  fontSize: 40,
                                  fontWeight: FontWeight.w900,
                                  color: Colors.white,
                                  height: 1,
                                ),
                              ),
                            );
                          },
                        ),
                        const SizedBox(width: 6),
                        const Padding(
                          padding: EdgeInsets.only(bottom: 5),
                          child: Text(
                            'VND',
                            style: TextStyle(
                              fontSize: 14,
                              color: Color(0xFFFFD700),
                              fontWeight: FontWeight.w400,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFD700).withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(30),
                  border: Border.all(
                    color: const Color(0xFFFFD700).withValues(alpha: 0.3),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.workspace_premium, color: Color(0xFFFFD700), size: 16),
                    const SizedBox(width: 6),
                    Text(
                      'Giải #${state.raceNumber}',
                      style: const TextStyle(
                        color: Color(0xFFFFD700),
                        fontWeight: FontWeight.w700,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Container(
            height: 1,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  Colors.transparent,
                  const Color(0xFFFFD700).withValues(alpha: 0.4),
                  Colors.transparent,
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              _buildStatBadge(Icons.person_outline, user?.displayName ?? 'Player', Colors.white60),
              const SizedBox(width: 10),
              _buildStatBadge(Icons.flag_outlined, '${state.raceNumber - 1} cuộc đua', Colors.greenAccent),
              const SizedBox(width: 10),
              _buildStatBadge(Icons.account_balance_wallet_outlined, '${state.balance ~/ 10}+', const Color(0xFFFFD700)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStatBadge(IconData icon, String text, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 8),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.07),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          children: [
            Icon(icon, color: color, size: 16),
            const SizedBox(height: 3),
            Text(
              text,
              style: TextStyle(color: color, fontSize: 11, fontWeight: FontWeight.w600),
              textAlign: TextAlign.center,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMenu(GameBloc bloc, GameState state) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          _buildMainPlayButton(bloc, state),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(child: _buildSecondaryButton(Icons.history, 'Lịch sử', 'Xem lại', const [Color(0xFF667eea), Color(0xFF764ba2)], () => _openHistory(context, bloc))),
              const SizedBox(width: 12),
              Expanded(child: _buildSecondaryButton(Icons.leaderboard, 'Bảng xếp hạng', 'Top người chơi', const [Color(0xFFf093fb), Color(0xFFf5576c)], () {})),
            ],
          ),
          const SizedBox(height: 12),
          _buildSecondaryButton(Icons.info_outline, 'Hướng dẫn', 'Cách chơi game', const [Color(0xFF4facfe), Color(0xFF00f2fe)], () => _showHowToPlay(context)),
        ],
      ),
    );
  }

  Widget _buildMainPlayButton(GameBloc bloc, GameState state) {
    return GestureDetector(
      onTap: () {
        HapticFeedback.heavyImpact();
        _sound.playClick();
        bloc.goToBetting();
        Navigator.of(context).push(
          PageRouteBuilder(
            pageBuilder: (_, __, ___) => const BettingScreen(),
            transitionsBuilder: (_, animation, __, child) => FadeTransition(
              opacity: animation,
              child: SlideTransition(
                position: Tween<Offset>(begin: const Offset(0, 0.15), end: Offset.zero)
                    .animate(CurvedAnimation(parent: animation, curve: Curves.easeOutCubic)),
                child: child,
              ),
            ),
            transitionDuration: const Duration(milliseconds: 400),
          ),
        );
      },
      child: AnimatedBuilder(
        animation: _cardAnim,
        builder: (context, _) {
          return Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 22),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(24),
              gradient: const LinearGradient(
                colors: [Color(0xFFFFD700), Color(0xFFFF8C00), Color(0xFFFF6600)],
                stops: [0.0, 0.5, 1.0],
              ),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFFFFD700).withValues(alpha: 0.3 + _cardAnim.value * 0.3),
                  blurRadius: 20 + _cardAnim.value * 15,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: Stack(
              alignment: Alignment.center,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.play_arrow_rounded, color: Colors.white, size: 32),
                    const SizedBox(width: 8),
                    const Text(
                      'BẮT ĐẦU ĐUA',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w900,
                        color: Colors.white,
                        letterSpacing: 3,
                        shadows: [
                          Shadow(color: Colors.black26, blurRadius: 4),
                        ],
                      ),
                    ),
                  ],
                ),
                Positioned(
                  right: 20,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.pets, color: Colors.white.withValues(alpha: 0.8), size: 14),
                        const SizedBox(width: 4),
                        Text(
                          '${state.horses.length} ngựa',
                          style: TextStyle(color: Colors.white.withValues(alpha: 0.9), fontSize: 12, fontWeight: FontWeight.w600),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildSecondaryButton(IconData icon, String title, String subtitle, List<Color> colors, VoidCallback onTap) {
    return GestureDetector(
      onTap: () {
        HapticFeedback.lightImpact();
        _sound.playClick();
        onTap();
      },
      child: AnimatedBuilder(
        animation: _floatAnim,
        builder: (context, _) {
          return Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: colors.map((c) => c.withValues(alpha: 0.15)).toList(),
              ),
              border: Border.all(
                color: colors[0].withValues(alpha: 0.25),
              ),
              boxShadow: [
                BoxShadow(
                  color: colors[0].withValues(alpha: 0.08),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: LinearGradient(colors: colors),
                    boxShadow: [
                      BoxShadow(
                        color: colors[0].withValues(alpha: 0.3),
                        blurRadius: 10,
                      ),
                    ],
                  ),
                  child: Icon(icon, color: Colors.white, size: 22),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                          letterSpacing: 1,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        subtitle,
                        style: TextStyle(
                          fontSize: 11,
                          color: Colors.white.withValues(alpha: 0.5),
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(
                  Icons.arrow_forward_ios,
                  color: colors[0].withValues(alpha: 0.6),
                  size: 14,
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  void _showResetDialog(BuildContext context, GameBloc bloc) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF12122a),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: Colors.white.withValues(alpha: 0.1)),
        ),
        title: const Row(
          children: [
            Icon(Icons.refresh, color: Colors.orangeAccent),
            SizedBox(width: 10),
            Text('Chơi lại?', style: TextStyle(color: Colors.white)),
          ],
        ),
        content: const Text(
          'Số dư sẽ reset về 1,000 VND.\nMọi tiến trình sẽ bị mất.',
          style: TextStyle(color: Colors.white70),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Hủy', style: TextStyle(color: Colors.white54)),
          ),
          ElevatedButton(
            onPressed: () {
              bloc.resetGame();
              Navigator.pop(ctx);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.orangeAccent,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            child: const Text('Reset'),
          ),
        ],
      ),
    );
  }

  void _openHistory(BuildContext context, GameBloc bloc) {
    HapticFeedback.mediumImpact();
    _sound.playClick();
    Navigator.of(context).push(
      PageRouteBuilder(
        pageBuilder: (_, __, ___) => ChangeNotifierProvider.value(
          value: bloc,
          child: HistoryScreen(history: bloc.state.history),
        ),
        transitionsBuilder: (_, animation, __, child) => FadeTransition(
          opacity: animation,
          child: SlideTransition(
            position: Tween<Offset>(begin: const Offset(0, 0.15), end: Offset.zero)
                .animate(CurvedAnimation(parent: animation, curve: Curves.easeOutCubic)),
            child: child,
          ),
        ),
        transitionDuration: const Duration(milliseconds: 400),
      ),
    );
  }

  void _showHowToPlay(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) => Container(
        padding: const EdgeInsets.all(24),
        decoration: const BoxDecoration(
          color: Color(0xFF12122a),
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          border: Border(
            top: BorderSide(color: Color(0xFFFFD700), width: 2),
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(width: 40, height: 4, decoration: BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(2))),
            const SizedBox(height: 20),
            ShaderMask(
              shaderCallback: (bounds) => const LinearGradient(
                colors: [Color(0xFFFFD700), Color(0xFFFF8C00)],
              ).createShader(bounds),
              child: const Text(
                'CÁCH CHƠI',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900, letterSpacing: 3, color: Colors.white),
              ),
            ),
            const SizedBox(height: 20),
            _buildHowToItem('1', 'Chọn một con ngựa mà bạn tin tưởng', Icons.touch_app),
            _buildHowToItem('2', 'Đặt cược số tiền bạn muốn', Icons.payments),
            _buildHowToItem('3', 'Nhấn BẮT ĐẦU để xem kết quả', Icons.flag),
            _buildHowToItem('4', 'Nếu ngựa bạn chọn thắng, bạn nhận tiền!', Icons.emoji_events),
            _buildHowToItem('5', 'Ngựa có tỷ lệ thấp dễ thắng hơn', Icons.trending_up),
            const SizedBox(height: 12),
          ],
        ),
      ),
    );
  }

  Widget _buildHowToItem(String num, String text, IconData icon) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Row(
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(colors: [Color(0xFFFFD700), Color(0xFFFF8C00)]),
            ),
            child: Center(child: Text(num, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 14))),
          ),
          const SizedBox(width: 14),
          Icon(icon, color: const Color(0xFFFFD700), size: 22),
          const SizedBox(width: 10),
          Expanded(child: Text(text, style: const TextStyle(color: Colors.white70, fontSize: 14))),
        ],
      ),
    );
  }
}

class _StarFieldPainter extends CustomPainter {
  final double animation;
  final int seed;
  _StarFieldPainter({required this.animation, required this.seed});

  @override
  void paint(Canvas canvas, Size size) {
    final rng = math.Random(seed);
    for (int i = 0; i < 80; i++) {
      final x = rng.nextDouble() * size.width;
      final y = rng.nextDouble() * size.height;
      final baseSize = 0.4 + rng.nextDouble() * 1.4;
      final twinkle = math.sin(animation * math.pi * 2 + i * 0.6) * 0.5 + 0.5;
      final sz = baseSize * (0.5 + twinkle * 1.0);
      final alpha = (0.15 + twinkle * 0.7).clamp(0.0, 1.0);

      if (rng.nextDouble() > 0.75) {
        final paint = Paint()
          ..color = Colors.white.withValues(alpha: alpha)
          ..style = PaintingStyle.stroke
          ..strokeWidth = sz * 0.3;
        final path = Path();
        for (int j = 0; j < 4; j++) {
          final angle = j * math.pi / 2;
          path.moveTo(x, y);
          path.lineTo(x + math.cos(angle) * sz * 2.5, y + math.sin(angle) * sz * 2.5);
        }
        canvas.drawPath(path, paint);
      } else {
        canvas.drawCircle(Offset(x, y), sz, Paint()..color = Colors.white.withValues(alpha: alpha));
      }
    }
  }

  @override
  bool shouldRepaint(_StarFieldPainter old) => old.animation != animation;
}

class _FloatingParticlePainter extends CustomPainter {
  final double progress;
  _FloatingParticlePainter({required this.progress});

  @override
  void paint(Canvas canvas, Size size) {
    final rng = math.Random(99);
    for (int i = 0; i < 20; i++) {
      final x = rng.nextDouble() * size.width;
      final baseY = rng.nextDouble() * size.height;
      final y = baseY - (progress * size.height * 0.3);
      final alpha = (0.04 + math.sin(progress * math.pi * 2 + i) * 0.03).clamp(0.01, 0.08);
      final color = rng.nextBool()
          ? const Color(0xFFFFD700).withValues(alpha: alpha)
          : const Color(0xFF00CED1).withValues(alpha: alpha);
      canvas.drawCircle(
        Offset(x, y),
        2 + rng.nextDouble() * 3,
        Paint()..color = color,
      );
    }
  }

  @override
  bool shouldRepaint(_FloatingParticlePainter old) => old.progress != progress;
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
