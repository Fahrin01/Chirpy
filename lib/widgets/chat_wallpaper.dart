import 'package:flutter/material.dart';

class ChatWallpaper extends StatelessWidget {
  final Widget child;

  const ChatWallpaper({super.key, required this.child});

  static const Color _patternColor = Color(0x1A26C6DA);

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Positioned.fill(
          child: DecoratedBox(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Color(0xFF102A2A),
                  Color(0xFF0A1F1F),
                ],
              ),
            ),
          ),
        ),
        Positioned.fill(
          child: CustomPaint(
            painter: _WallpaperPatternPainter(color: _patternColor),
          ),
        ),
        child,
      ],
    );
  }
}

class _WallpaperPatternPainter extends CustomPainter {
  final Color color;

  _WallpaperPatternPainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.fill;

    const double spacingX = 90;
    const double spacingY = 110;

    for (double y = -spacingY; y < size.height + spacingY; y += spacingY) {
      for (double x = -spacingX; x < size.width + spacingX; x += spacingX) {
        final offsetX = ((y / spacingY).round().isOdd) ? spacingX / 2 : 0.0;
        _drawBubbleIcon(canvas, paint, Offset(x + offsetX, y), 12);
      }
    }
  }

  void _drawBubbleIcon(Canvas canvas, Paint paint, Offset center, double size) {
    final rect = Rect.fromCenter(center: center, width: size * 1.6, height: size);
    final rrect = RRect.fromRectAndRadius(rect, Radius.circular(size * 0.4));
    canvas.drawRRect(rrect, paint);

    final path = Path()
      ..moveTo(center.dx - size * 0.4, center.dy + size * 0.4)
      ..lineTo(center.dx - size * 0.7, center.dy + size * 0.9)
      ..lineTo(center.dx - size * 0.05, center.dy + size * 0.45)
      ..close();
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _WallpaperPatternPainter oldDelegate) {
    return oldDelegate.color != color;
  }
}
