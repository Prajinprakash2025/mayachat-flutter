import 'package:flutter/material.dart';

class SpotifyLogo extends StatelessWidget {
  final double size;

  const SpotifyLogo({super.key, this.size = 34});

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size.square(size),
      painter: _SpotifyLogoPainter(),
    );
  }
}

class _SpotifyLogoPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2;

    final bgPaint = Paint()
      ..color = const Color(0xFF1DB954)
      ..style = PaintingStyle.fill;
    canvas.drawCircle(center, radius, bgPaint);

    final wavePaint = Paint()
      ..color = Colors.black
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    // Top wave
    wavePaint.strokeWidth = size.width * 0.085;
    final p1 = Path()
      ..moveTo(size.width * 0.24, size.height * 0.38)
      ..quadraticBezierTo(size.width * 0.50, size.height * 0.27, size.width * 0.78, size.height * 0.40);
    canvas.drawPath(p1, wavePaint);

    // Middle wave
    wavePaint.strokeWidth = size.width * 0.075;
    final p2 = Path()
      ..moveTo(size.width * 0.27, size.height * 0.53)
      ..quadraticBezierTo(size.width * 0.50, size.height * 0.44, size.width * 0.73, size.height * 0.55);
    canvas.drawPath(p2, wavePaint);

    // Bottom wave
    wavePaint.strokeWidth = size.width * 0.065;
    final p3 = Path()
      ..moveTo(size.width * 0.31, size.height * 0.67)
      ..quadraticBezierTo(size.width * 0.50, size.height * 0.60, size.width * 0.68, size.height * 0.69);
    canvas.drawPath(p3, wavePaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
