import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

class BotanicalOrb extends StatefulWidget {
  const BotanicalOrb({super.key});

  @override
  State<BotanicalOrb> createState() => _BotanicalOrbState();
}

class _BotanicalOrbState extends State<BotanicalOrb>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 3),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        final dy = -6 * _controller.value;
        return Transform.translate(
          offset: Offset(0, dy),
          child: child,
        );
      },
      child: SizedBox(
        width: 132,
        height: 132,
        child: Stack(
          alignment: Alignment.center,
          children: [
            Container(
              width: 120,
              height: 120,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF374151).withOpacity(0.32),
                    blurRadius: 28,
                    spreadRadius: 6,
                  ),
                ],
              ),
            ),
            CustomPaint(
              size: const Size(124, 124),
              painter: _BotanicalOrbPainter(),
            ),
          ],
        ),
      ),
    );
  }
}

class _BotanicalOrbPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height / 2);
    final r = size.width * 0.42;

    canvas.drawCircle(c, r, Paint()..color = const Color(0xFFF3F4F6));

    final leaf1 = Path()
      ..moveTo(c.dx, c.dy - r)
      ..cubicTo(c.dx + r * 0.85, c.dy - r * 0.7, c.dx + r * 0.95,
          c.dy + r * 0.45, c.dx, c.dy + r)
      ..cubicTo(c.dx - r * 0.9, c.dy + r * 0.65, c.dx - r * 0.85,
          c.dy - r * 0.45, c.dx, c.dy - r)
      ..close();

    canvas.drawPath(
      leaf1,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFF3F4F6), Color(0xFF0A0A0A), AppColors.pine],
        ).createShader(Rect.fromCircle(center: c, radius: r)),
    );

    final leaf2 = Path()
      ..moveTo(c.dx - r * 0.85, c.dy - r * 0.1)
      ..cubicTo(c.dx - r * 0.4, c.dy - r * 0.95, c.dx + r * 0.75,
          c.dy - r * 0.7, c.dx + r * 0.85, c.dy + r * 0.15)
      ..cubicTo(c.dx + r * 0.55, c.dy + r * 0.95, c.dx - r * 0.7,
          c.dy + r * 0.85, c.dx - r * 0.85, c.dy - r * 0.1)
      ..close();

    canvas.drawPath(
      leaf2,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
          colors: [
            Colors.white.withOpacity(0.85),
            const Color(0xFF374151).withOpacity(0.7),
            const Color(0xFF0F1115).withOpacity(0.82),
          ],
        ).createShader(Rect.fromCircle(center: c, radius: r)),
    );

    final vein = Path()
      ..moveTo(c.dx + r * 0.05, c.dy - r * 0.78)
      ..quadraticBezierTo(
        c.dx + r * 0.42,
        c.dy,
        c.dx + r * 0.12,
        c.dy + r * 0.75,
      );
    canvas.drawPath(
      vein,
      Paint()
        ..color = Colors.white.withOpacity(0.55)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
