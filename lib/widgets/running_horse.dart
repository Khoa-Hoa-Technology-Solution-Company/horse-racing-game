import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../models/game_models.dart';

class RunningHorsePainter extends CustomPainter {
  final Horse horse;
  final double gallopPhase;
  final double speed;
  final bool isWinner;

  RunningHorsePainter({
    required this.horse,
    required this.gallopPhase,
    this.speed = 1.0,
    this.isWinner = false,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final bodyColor = horse.color;
    final saddleColor = horse.saddleColor;
    final darkBody = _darken(bodyColor, 0.18);
    final darkDarkBody = _darken(bodyColor, 0.35);
    final maneTail = _darken(bodyColor, 0.3);
    final hoofColor = const Color(0xFF1a1a1a);
    final tendonColor = _lighten(bodyColor, 0.15);

    final cx = size.width / 2;
    final cy = size.height / 2;
    final scale = size.height / 65;
    final hs = scale * 0.95;

    canvas.save();
    canvas.translate(cx, cy);
    canvas.scale(hs);

    // Shadow under horse
    final shadowPaint = Paint()
      ..color = const Color(0x40000000)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4);
    canvas.drawOval(Rect.fromCenter(center: const Offset(0, 14), width: 50, height: 8), shadowPaint);

    final gallopBob = math.sin(gallopPhase * 2) * 2.0;
    final leanForward = math.sin(gallopPhase * 2) * 0.06;
    canvas.translate(0, gallopBob);
    final m = Matrix4.identity();
    m.setEntry(3, 2, 0.001);
    m.rotateZ(leanForward);
    canvas.transform(m.storage);

    _drawTail(canvas, maneTail, darkDarkBody);
    _drawBackRightLeg(canvas, bodyColor, darkBody, tendonColor, hoofColor);
    _drawBackLeftLeg(canvas, bodyColor, darkBody, tendonColor, hoofColor);
    _drawBody(canvas, bodyColor, darkBody, saddleColor);
    _drawNeck(canvas, bodyColor, darkBody);
    _drawHead(canvas, bodyColor, darkBody, saddleColor);
    _drawMane(canvas, maneTail, darkDarkBody);
    _drawFrontRightLeg(canvas, bodyColor, darkBody, tendonColor, hoofColor);
    _drawFrontLeftLeg(canvas, bodyColor, darkBody, tendonColor, hoofColor);
    _drawShadow(canvas);

    if (isWinner) {
      final glow = Paint()
        ..shader = RadialGradient(
          colors: [
            const Color(0xFFFFD700).withValues(alpha: 0.25),
            Colors.transparent,
          ],
        ).createShader(Rect.fromCenter(center: Offset.zero, width: 60, height: 50));
      canvas.drawOval(Rect.fromCenter(center: const Offset(0, -5), width: 60, height: 50), glow);
    }

    canvas.restore();
  }

  void _drawBody(Canvas canvas, Color body, Color dark, Color saddle) {
    final fill = Paint()..color = body..style = PaintingStyle.fill;
    final strokeDark = Paint()..color = dark..style = PaintingStyle.stroke..strokeWidth = 1.0;
    final strokeMed = Paint()..color = _darken(body, 0.08)..style = PaintingStyle.stroke..strokeWidth = 0.6;

    final bodyPath = Path()
      ..moveTo(-16, 2)
      ..cubicTo(-18, -3, -20, -7, -14, -10)
      ..cubicTo(-6, -13, 4, -13, 12, -10)
      ..cubicTo(18, -7, 22, -4, 22, 1)
      ..cubicTo(22, 5, 18, 8, 12, 9)
      ..cubicTo(4, 10, -6, 9, -12, 7)
      ..cubicTo(-17, 5, -18, 3, -16, 2)
      ..close();
    canvas.drawPath(bodyPath, fill);
    canvas.drawPath(bodyPath, strokeDark);

    final hiLight = Paint()..color = _lighten(body, 0.18)..style = PaintingStyle.fill;
    final hiPath = Path()
      ..moveTo(-8, -10)
      ..cubicTo(-4, -12, 2, -12, 6, -10)
      ..cubicTo(8, -8, 8, -6, 4, -7)
      ..cubicTo(0, -8, -4, -9, -8, -10)
      ..close();
    canvas.drawPath(hiPath, hiLight);

    final saddlePath = Path()
      ..moveTo(-2, -13)
      ..cubicTo(2, -14, 8, -13, 11, -11)
      ..cubicTo(13, -9, 12, -7, 9, -8)
      ..cubicTo(5, -9, 1, -10, -2, -11)
      ..cubicTo(-4, -12, -4, -13, -2, -13)
      ..close();
    canvas.drawPath(saddlePath, fill);
    canvas.drawPath(saddlePath, strokeDark);

    final girthPath = Path()
      ..moveTo(5, -8)
      ..cubicTo(7, -6, 8, -2, 7, 2)
      ..cubicTo(6, 5, 4, 6, 3, 4)
      ..cubicTo(2, 1, 2, -3, 5, -8)
      ..close();
    canvas.drawPath(girthPath, Paint()..color = _darken(body, 0.12)..style = PaintingStyle.fill);

    final flankPath = Path()
      ..moveTo(-8, 3)
      ..cubicTo(-6, 5, -4, 8, -2, 9)
      ..cubicTo(-1, 10, 1, 9, 1, 7)
      ..cubicTo(0, 5, -2, 3, -4, 1)
      ..cubicTo(-6, 0, -9, 1, -8, 3)
      ..close();
    canvas.drawPath(flankPath, Paint()..color = _darken(body, 0.1)..style = PaintingStyle.fill);

    for (int i = 0; i < 3; i++) {
      final xOff = -6 + i * 5.0;
      final ribPath = Path()
        ..moveTo(xOff, -5)
        ..cubicTo(xOff + 1, 0, xOff + 1, 4, xOff, 7)
        ..cubicTo(xOff - 1, 4, xOff - 1, 0, xOff, -5);
      canvas.drawPath(ribPath, strokeMed);
    }
  }

  void _drawNeck(Canvas canvas, Color body, Color dark) {
    final fill = Paint()..color = body..style = PaintingStyle.fill;
    final stroke = Paint()..color = dark..style = PaintingStyle.stroke..strokeWidth = 1.0;

    final neckPath = Path()
      ..moveTo(14, -9)
      ..cubicTo(16, -14, 18, -20, 21, -26)
      ..cubicTo(23, -30, 26, -34, 28, -37)
      ..cubicTo(30, -34, 28, -30, 26, -26)
      ..cubicTo(23, -20, 21, -14, 18, -9)
      ..cubicTo(17, -8, 15, -8, 14, -9)
      ..close();
    canvas.drawPath(neckPath, fill);
    canvas.drawPath(neckPath, stroke);

    final crestPath = Path()
      ..moveTo(16, -10)
      ..cubicTo(18, -16, 20, -22, 22, -28)
      ..cubicTo(23, -31, 24, -33, 24, -34)
      ..cubicTo(25, -31, 25, -28, 24, -25)
      ..cubicTo(22, -19, 20, -13, 18, -9)
      ..close();
    canvas.drawPath(crestPath, Paint()..color = _darken(body, 0.12)..style = PaintingStyle.fill);

    final hiLight = Paint()..color = _lighten(body, 0.15)..style = PaintingStyle.fill;
    final neckHi = Path()
      ..moveTo(17, -11)
      ..cubicTo(18, -15, 19, -20, 20, -24)
      ..cubicTo(21, -27, 21, -29, 21, -29)
      ..cubicTo(21, -26, 20, -23, 19, -20)
      ..cubicTo(18, -16, 17, -12, 17, -11)
      ..close();
    canvas.drawPath(neckHi, hiLight);
  }

  void _drawHead(Canvas canvas, Color body, Color dark, Color saddle) {
    final fill = Paint()..color = body..style = PaintingStyle.fill;
    final stroke = Paint()..color = dark..style = PaintingStyle.stroke..strokeWidth = 1.0;

    final ear1 = Path()..moveTo(28, -37)..lineTo(29, -43)..lineTo(32, -38);
    canvas.drawPath(ear1, fill); canvas.drawPath(ear1, stroke);
    final ear2 = Path()..moveTo(30, -37)..lineTo(32, -43)..lineTo(35, -38);
    canvas.drawPath(ear2, fill); canvas.drawPath(ear2, stroke);

    final innerEar1 = Path()..moveTo(29, -38)..lineTo(30, -42)..lineTo(31, -38);
    canvas.drawPath(innerEar1, Paint()..color = const Color(0xFFd4a373)..style = PaintingStyle.fill);
    final innerEar2 = Path()..moveTo(31, -38)..lineTo(32, -42)..lineTo(33, -38);
    canvas.drawPath(innerEar2, Paint()..color = const Color(0xFFd4a373)..style = PaintingStyle.fill);

    final headPath = Path()
      ..moveTo(28, -37)
      ..cubicTo(30, -38, 34, -37, 38, -35)
      ..cubicTo(42, -33, 46, -30, 50, -26)
      ..cubicTo(52, -24, 52, -21, 50, -18)
      ..cubicTo(48, -15, 44, -13, 40, -14)
      ..cubicTo(36, -15, 32, -17, 29, -22)
      ..cubicTo(27, -27, 27, -32, 28, -37)
      ..close();
    canvas.drawPath(headPath, fill);
    canvas.drawPath(headPath, stroke);

    final foreheadPath = Path()
      ..moveTo(30, -32)
      ..cubicTo(33, -34, 38, -34, 42, -31)
      ..cubicTo(45, -29, 47, -26, 46, -24)
      ..cubicTo(44, -22, 40, -21, 36, -22)
      ..cubicTo(32, -23, 29, -26, 30, -32)
      ..close();
    canvas.drawPath(foreheadPath, Paint()..color = _lighten(body, 0.12)..style = PaintingStyle.fill);

    final muzzlePath = Path()
      ..moveTo(40, -14)
      ..cubicTo(44, -13, 48, -12, 50, -10)
      ..cubicTo(52, -8, 52, -5, 50, -3)
      ..cubicTo(48, -1, 44, -1, 40, -2)
      ..cubicTo(36, -3, 34, -5, 35, -8)
      ..cubicTo(36, -11, 38, -13, 40, -14)
      ..close();
    canvas.drawPath(muzzlePath, fill);
    canvas.drawPath(muzzlePath, stroke);

    final nosePath = Path()
      ..moveTo(41, -14)
      ..cubicTo(44, -13, 48, -12, 50, -10)
      ..cubicTo(51, -8, 51, -6, 50, -5)
      ..cubicTo(49, -4, 46, -4, 43, -5)
      ..cubicTo(41, -6, 40, -8, 41, -14)
      ..close();
    canvas.drawPath(nosePath, Paint()..color = _darken(body, 0.08)..style = PaintingStyle.fill);

    final nostrilPath = Path()
      ..moveTo(47, -6)
      ..cubicTo(48, -5, 49, -4, 49, -4)
      ..cubicTo(49, -3, 48, -3, 47, -3)
      ..cubicTo(46, -3, 45, -4, 45, -5)
      ..cubicTo(45, -6, 46, -6, 47, -6)
      ..close();
    canvas.drawPath(nostrilPath, Paint()..color = _darken(body, 0.5)..style = PaintingStyle.fill);
    canvas.drawPath(nostrilPath, stroke);

    final lipPath = Path()
      ..moveTo(40, -2)
      ..cubicTo(44, -1, 48, -1, 50, -1)
      ..cubicTo(51, 0, 51, 1, 50, 2)
      ..cubicTo(48, 3, 44, 3, 40, 3)
      ..cubicTo(38, 3, 37, 2, 37, 1)
      ..cubicTo(37, 0, 38, -1, 40, -2)
      ..close();
    canvas.drawPath(lipPath, Paint()..color = _darken(body, 0.06)..style = PaintingStyle.fill);

    final eyeSocket = Paint()..color = dark..style = PaintingStyle.fill;
    canvas.drawOval(Rect.fromCenter(center: const Offset(36, -26), width: 6, height: 5), eyeSocket);
    final eyeBall = Paint()..color = const Color(0xFF2a1810)..style = PaintingStyle.fill;
    canvas.drawOval(Rect.fromCenter(center: const Offset(37, -26), width: 4, height: 3.5), eyeBall);
    final eyeHighlight = Paint()..color = Colors.white.withValues(alpha: 0.9)..style = PaintingStyle.fill;
    canvas.drawCircle(const Offset(38, -27), 0.9, eyeHighlight);
    final eyeHighlight2 = Paint()..color = Colors.white.withValues(alpha: 0.5)..style = PaintingStyle.fill;
    canvas.drawCircle(const Offset(36.5, -25.5), 0.4, eyeHighlight2);

    final browPath = Path()
      ..moveTo(33, -29)
      ..cubicTo(35, -31, 38, -31, 40, -29);
    canvas.drawPath(browPath, Paint()..color = dark..style = PaintingStyle.stroke..strokeWidth = 0.8);

    final cheekPath = Path()
      ..moveTo(32, -22)
      ..cubicTo(34, -21, 37, -21, 39, -20)
      ..cubicTo(40, -19, 40, -17, 38, -16)
      ..cubicTo(36, -15, 33, -16, 32, -18)
      ..cubicTo(31, -20, 31, -21, 32, -22)
      ..close();
    canvas.drawPath(cheekPath, Paint()..color = _darken(body, 0.06)..style = PaintingStyle.fill);

    final bridlePath = Path()
      ..moveTo(28, -36)
      ..cubicTo(32, -35, 36, -34, 40, -33)
      ..cubicTo(44, -32, 47, -30, 48, -28)
      ..lineTo(40, -33);
    canvas.drawPath(bridlePath, Paint()..color = saddle..style = PaintingStyle.stroke..strokeWidth = 1.2);

    final noseBand = Path()
      ..moveTo(38, -16)
      ..cubicTo(41, -15, 44, -14, 46, -13)
      ..cubicTo(47, -12, 48, -11, 47, -10);
    canvas.drawPath(noseBand, Paint()..color = saddle..style = PaintingStyle.stroke..strokeWidth = 1.2);

    final bitPaint = Paint()
      ..color = const Color(0xFFDAA520)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.8;
    canvas.drawLine(const Offset(40, -13), const Offset(49, -7), bitPaint);

    final browBand = Path()
      ..moveTo(30, -30)
      ..cubicTo(33, -31, 37, -31, 40, -30);
    canvas.drawPath(browBand, Paint()..color = saddle..style = PaintingStyle.stroke..strokeWidth = 1.2);
  }

  void _drawMane(Canvas canvas, Color mane, Color dark) {
    final fill = Paint()..color = mane..style = PaintingStyle.fill;
    final stroke = Paint()..color = dark..style = PaintingStyle.stroke..strokeWidth = 0.4;

    final maneSegments = 14;
    for (int i = 0; i < maneSegments; i++) {
      final t = i / maneSegments;
      final wave = math.sin(gallopPhase * 3.5 + i * 0.8) * 3.0;
      final x = 16 + t * 10;
      final y = -10 - t * 24;
      final nextX = 16 + (i + 1) / maneSegments * 10;
      final nextY = -10 - (i + 1) / maneSegments * 24;

      final p = Path()
        ..moveTo(x - 0.5, y)
        ..cubicTo(x + wave - 1, y - 2, nextX + wave * 0.7, nextY + 1, nextX, nextY);
      canvas.drawPath(p, fill);
      canvas.drawPath(p, stroke);
      if (i % 2 == 0) {
        final p2 = Path()
          ..moveTo(x + 0.5, y)
          ..cubicTo(x + wave, y - 1, nextX + wave * 0.7, nextY + 2, nextX, nextY + 1);
        canvas.drawPath(p2, Paint()..color = _darken(mane, 0.1)..style = PaintingStyle.fill);
        canvas.drawPath(p2, stroke);
      }
    }
  }

  void _drawTail(Canvas canvas, Color tail, Color dark) {
    final fill = Paint()..color = tail..style = PaintingStyle.fill;
    final stroke = Paint()..color = dark..style = PaintingStyle.stroke..strokeWidth = 0.4;

    final tailSegments = 12;
    for (int strand = 0; strand < 4; strand++) {
      double prevX = -17 + (strand - 1.5) * 1.5;
      double prevY = 4 + (strand - 1.5) * 0.5;

      for (int i = 1; i <= tailSegments; i++) {
        final t = i / tailSegments;
        final wave = math.sin(gallopPhase * 2.5 - i * 0.7 + strand * 0.5) * (4 + t * 8);
        final x = prevX - t * 8;
        final y = prevY + t * 10;

        canvas.drawLine(Offset(prevX, prevY), Offset(x + wave, y), fill);
        canvas.drawLine(Offset(prevX, prevY), Offset(x + wave, y), stroke);
        prevX = x + wave;
        prevY = y;
      }
    }
  }

  void _drawBackLeftLeg(Canvas canvas, Color body, Color dark, Color tendon, Color hoof) {
    canvas.save();
    canvas.translate(-8.0, 7);
    final phase = gallopPhase * 2;
    final hip = math.sin(phase) * 0.35;
    final knee = math.sin(phase + 0.5) * 0.45;
    final fetlock = math.sin(phase + 1.0) * 0.3;
    canvas.rotate(hip);
    _drawUpperLeg(canvas, body, dark);
    canvas.translate(0, 11);
    canvas.rotate(knee);
    _drawLowerLeg(canvas, body, dark, tendon);
    canvas.translate(0, 10);
    canvas.rotate(fetlock);
    _drawLowerLeg(canvas, body, dark, tendon);
    canvas.translate(0, 8);
    _drawHoof(canvas, hoof);
    canvas.restore();
  }

  void _drawBackRightLeg(Canvas canvas, Color body, Color dark, Color tendon, Color hoof) {
    canvas.save();
    canvas.translate(-6.0, 7);
    final phase = gallopPhase * 2 + math.pi;
    final hip = math.sin(phase) * 0.35;
    final knee = math.sin(phase + 0.5) * 0.45;
    final fetlock = math.sin(phase + 1.0) * 0.3;
    canvas.rotate(hip);
    _drawUpperLeg(canvas, body, dark);
    canvas.translate(0, 11);
    canvas.rotate(knee);
    _drawLowerLeg(canvas, body, dark, tendon);
    canvas.translate(0, 10);
    canvas.rotate(fetlock);
    _drawLowerLeg(canvas, body, dark, tendon);
    canvas.translate(0, 8);
    _drawHoof(canvas, hoof);
    canvas.restore();
  }

  void _drawFrontLeftLeg(Canvas canvas, Color body, Color dark, Color tendon, Color hoof) {
    canvas.save();
    canvas.translate(10.0, 7);
    final phase = gallopPhase * 2 + math.pi * 1.5;
    final shoulder = math.sin(phase) * 0.4;
    final knee = math.sin(phase + 0.4) * 0.5;
    final fetlock = math.sin(phase + 0.8) * 0.4;
    canvas.rotate(shoulder);
    _drawUpperLeg(canvas, body, dark);
    canvas.translate(0, 12);
    canvas.rotate(knee);
    _drawLowerLeg(canvas, body, dark, tendon);
    canvas.translate(0, 11);
    canvas.rotate(fetlock);
    _drawLowerLeg(canvas, body, dark, tendon);
    canvas.translate(0, 8);
    _drawHoof(canvas, hoof);
    canvas.restore();
  }

  void _drawFrontRightLeg(Canvas canvas, Color body, Color dark, Color tendon, Color hoof) {
    canvas.save();
    canvas.translate(12.0, 7);
    final phase = gallopPhase * 2 + math.pi * 0.5;
    final shoulder = math.sin(phase) * 0.4;
    final knee = math.sin(phase + 0.4) * 0.5;
    final fetlock = math.sin(phase + 0.8) * 0.4;
    canvas.rotate(shoulder);
    _drawUpperLeg(canvas, body, dark);
    canvas.translate(0, 12);
    canvas.rotate(knee);
    _drawLowerLeg(canvas, body, dark, tendon);
    canvas.translate(0, 11);
    canvas.rotate(fetlock);
    _drawLowerLeg(canvas, body, dark, tendon);
    canvas.translate(0, 8);
    _drawHoof(canvas, hoof);
    canvas.restore();
  }

  void _drawUpperLeg(Canvas canvas, Color body, Color dark) {
    final fill = Paint()..color = body..style = PaintingStyle.fill;
    final stroke = Paint()..color = dark..style = PaintingStyle.stroke..strokeWidth = 1.0;
    final path = Path()
      ..moveTo(-2.5, 0)
      ..cubicTo(-3, 2, -3.5, 5, -3, 8)
      ..cubicTo(-2.5, 10, -1.5, 11, 0, 11)
      ..cubicTo(1.5, 11, 2.5, 10, 3, 8)
      ..cubicTo(3.5, 5, 3, 2, 2.5, 0)
      ..close();
    canvas.drawPath(path, fill);
    canvas.drawPath(path, stroke);
    canvas.drawPath(
      Path()..moveTo(-1, 0)..cubicTo(-1.5, 3, -1.5, 7, -1, 10)..cubicTo(-0.5, 7, -0.5, 3, -1, 0),
      Paint()..color = _lighten(body, 0.1)..style = PaintingStyle.fill,
    );
  }

  void _drawLowerLeg(Canvas canvas, Color body, Color dark, Color tendon) {
    final fill = Paint()..color = body..style = PaintingStyle.fill;
    final stroke = Paint()..color = dark..style = PaintingStyle.stroke..strokeWidth = 1.0;
    final path = Path()
      ..moveTo(-2, 0)
      ..cubicTo(-2.2, 2, -2.5, 4, -2, 7)
      ..cubicTo(-1.5, 9, -1, 10, 0, 10)
      ..cubicTo(1, 10, 1.5, 9, 2, 7)
      ..cubicTo(2.5, 4, 2.2, 2, 2, 0)
      ..close();
    canvas.drawPath(path, fill);
    canvas.drawPath(path, stroke);
    canvas.drawLine(const Offset(-1.5, 0), const Offset(-1.5, 9), Paint()..color = tendon..strokeWidth = 1.0..style = PaintingStyle.stroke);
    canvas.drawLine(const Offset(1.5, 0), const Offset(1.5, 9), Paint()..color = tendon..strokeWidth = 1.0..style = PaintingStyle.stroke);
  }

  void _drawHoof(Canvas canvas, Color hoof) {
    final fill = Paint()..color = hoof..style = PaintingStyle.fill;
    final stroke = Paint()..color = _darken(hoof, 0.3)..style = PaintingStyle.stroke..strokeWidth = 0.4;
    final path = Path()
      ..moveTo(-2.5, 0)
      ..cubicTo(-3, 1, -3, 4, -2.5, 6)
      ..cubicTo(-2, 7, 0, 7, 0, 7)
      ..cubicTo(2, 7, 2.5, 6, 2.5, 4)
      ..cubicTo(3, 1, 2.5, 0, 2, -1)
      ..close();
    canvas.drawPath(path, fill);
    canvas.drawPath(path, stroke);
    canvas.drawLine(const Offset(-2, 3), const Offset(2, 3), Paint()..color = _darken(hoof, 0.15)..strokeWidth = 0.3..style = PaintingStyle.stroke);
  }

  void _drawShadow(Canvas canvas) {
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(0, 42), width: 48, height: 6),
      Paint()..color = Colors.black.withValues(alpha: 0.18)..style = PaintingStyle.fill,
    );
  }

  Color _darken(Color c, double amount) {
    final r = (c.r * 255 * (1 - amount)).round().clamp(0, 255);
    final g = (c.g * 255 * (1 - amount)).round().clamp(0, 255);
    final b = (c.b * 255 * (1 - amount)).round().clamp(0, 255);
    final a = (c.a * 255).round().clamp(0, 255);
    return Color.fromARGB(a, r, g, b);
  }

  Color _lighten(Color c, double amount) {
    final r = (c.r * 255 + (255 - c.r * 255) * amount).round().clamp(0, 255);
    final g = (c.g * 255 + (255 - c.g * 255) * amount).round().clamp(0, 255);
    final b = (c.b * 255 + (255 - c.b * 255) * amount).round().clamp(0, 255);
    final a = (c.a * 255).round().clamp(0, 255);
    return Color.fromARGB(a, r, g, b);
  }

  @override
  bool shouldRepaint(RunningHorsePainter old) =>
      old.gallopPhase != gallopPhase ||
      old.horse != horse ||
      old.speed != speed ||
      old.isWinner != isWinner;
}

class RunningHorseWidget extends StatefulWidget {
  final Horse horse;
  final double trackWidth;
  final double progress;
  final int? finishPosition;
  final bool isWinner;

  const RunningHorseWidget({
    super.key,
    required this.horse,
    required this.trackWidth,
    required this.progress,
    this.finishPosition,
    this.isWinner = false,
  });

  @override
  State<RunningHorseWidget> createState() => _RunningHorseWidgetState();
}

class _RunningHorseWidgetState extends State<RunningHorseWidget>
    with TickerProviderStateMixin {
  late AnimationController _gallopController;
  late Animation<double> _gallopAnimation;
  late AnimationController _dustController;

  @override
  void initState() {
    super.initState();
    _gallopController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    )..repeat();
    _gallopAnimation = CurvedAnimation(
      parent: _gallopController,
      curve: Curves.linear,
    );
    _dustController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    )..repeat();
  }

  @override
  void dispose() {
    _gallopController.dispose();
    _dustController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final maxOffset = widget.trackWidth - 90;
    final xOffset = widget.progress * maxOffset;
    final isMoving = widget.progress > 0.03;

    return SizedBox(
      height: 90,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          if (isMoving) ..._buildSpeedLines(xOffset),
          if (isMoving)
            Positioned(
              left: xOffset - 8,
              bottom: 6,
              child: _buildDustCloud(),
            ),
          Positioned(
            left: xOffset,
            bottom: 3,
            child: AnimatedBuilder(
              animation: _gallopAnimation,
              builder: (context, child) {
                final speedFactor = 0.4 + widget.progress * 1.6;
                return SizedBox(
                  width: 80,
                  height: 80,
                  child: CustomPaint(
                    painter: RunningHorsePainter(
                      horse: widget.horse,
                      gallopPhase: _gallopAnimation.value * math.pi * 2 * speedFactor,
                      speed: widget.progress,
                      isWinner: widget.isWinner,
                    ),
                  ),
                );
              },
            ),
          ),
          Positioned(
            left: xOffset + 24,
            top: 2,
            child: _buildHorseBadge(),
          ),
          Positioned(
            left: xOffset + 52,
            top: 5,
            child: _buildHorseName(),
          ),
          if (widget.finishPosition != null)
            Positioned(
              left: xOffset + 24,
              top: 20,
              child: _buildFinishMedal(),
            ),
        ],
      ),
    );
  }

  Widget _buildHorseBadge() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: widget.horse.saddleColor,
        borderRadius: BorderRadius.circular(6),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.4),
            blurRadius: 3,
            offset: const Offset(0, 1),
          ),
        ],
      ),
      child: Text(
        '#${widget.horse.number}',
        style: const TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.w900,
          fontSize: 10,
        ),
      ),
    );
  }

  Widget _buildHorseName() {
    return SizedBox(
      width: 60,
      child: Text(
        widget.horse.name,
        style: TextStyle(
          color: widget.isWinner ? const Color(0xFFFFD700) : Colors.white70,
          fontSize: 8,
          fontWeight: widget.isWinner ? FontWeight.bold : FontWeight.w500,
          letterSpacing: 0.3,
        ),
        overflow: TextOverflow.ellipsis,
      ),
    );
  }

  Widget _buildFinishMedal() {
    final position = widget.finishPosition!;
    final colors = [
      const Color(0xFFFFD700),
      const Color(0xFFC0C0C0),
      const Color(0xFFCD7F32),
      Colors.white54,
    ];
    final labels = ['1st', '2nd', '3rd', '4th'];

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: colors[position.clamp(0, 3)].withValues(alpha: 0.25),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(
          color: colors[position.clamp(0, 3)].withValues(alpha: 0.6),
        ),
      ),
      child: Text(
        labels[position.clamp(0, 3)],
        style: TextStyle(
          color: colors[position.clamp(0, 3)],
          fontWeight: FontWeight.bold,
          fontSize: 9,
        ),
      ),
    );
  }

  List<Widget> _buildSpeedLines(double xOffset) {
    return List.generate(5, (i) {
      return Positioned(
        left: xOffset - 10 - i * 10,
        bottom: 18 + (i % 3) * 14,
        child: AnimatedBuilder(
          animation: _gallopAnimation,
          builder: (context, _) {
            final alpha = (0.45 - i * 0.08).clamp(0.05, 0.45);
            final anim = (_gallopAnimation.value + i * 0.15) % 1.0;
            return Opacity(
              opacity: alpha * (widget.progress * 1.5).clamp(0.3, 1.0) * (1 - anim * 0.5),
              child: Container(
                width: 7.0 + i * 4,
                height: 1.2,
                decoration: BoxDecoration(
                  color: Colors.amber.shade100.withValues(alpha: 0.7),
                  borderRadius: BorderRadius.circular(1),
                ),
              ),
            );
          },
        ),
      );
    });
  }

  Widget _buildDustCloud() {
    return AnimatedBuilder(
      animation: _dustController,
      builder: (context, _) {
        return SizedBox(
          width: 40,
          height: 26,
          child: Stack(
            children: List.generate(6, (i) {
              final progress = (_dustController.value + i * 0.14) % 1.0;
              final dx = -progress * 25 + (i % 2 == 0 ? 4 : -4);
              final dy = -progress * 12 + math.sin(progress * math.pi) * 6;
              final size = (4.0 - progress * 2.5).clamp(1.0, 4.0);
              final alpha = (0.35 - progress * 0.35).clamp(0.0, 0.35);
              final rng = math.Random(i * 7);
              return Positioned(
                left: i * 5 + dx.abs().clamp(0, 22),
                bottom: dy.abs().clamp(0, 10),
                child: Opacity(
                  opacity: alpha,
                  child: Container(
                    width: size,
                    height: size,
                    decoration: BoxDecoration(
                      color: Color.lerp(Colors.amber.shade200, Colors.brown.shade200, rng.nextDouble())!,
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
              );
            }),
          ),
        );
      },
    );
  }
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
