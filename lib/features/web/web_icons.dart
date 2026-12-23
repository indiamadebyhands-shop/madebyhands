import 'package:flutter/material.dart';
import 'package:path_parsing/path_parsing.dart';

/// The website's line icons, as SVG paths on a 24 × 24 grid.
enum WebGlyph {
  search('M4 11a7 7 0 1 0 14 0a7 7 0 1 0 -14 0M20 20l-3.5-3.5'),
  bag('M6 8h12l-1 12H7L6 8ZM9 8V6.5a3 3 0 0 1 6 0V8'),
  heart(
    'M12 20s-7-4.35-7-9.5A3.9 3.9 0 0 1 12 7a3.9 3.9 0 0 1 7 3.5'
    'C19 15.65 12 20 12 20Z',
  ),
  person(
    'M8.5 8.5a3.5 3.5 0 1 0 7 0a3.5 3.5 0 1 0 -7 0'
    'M5 20c0-3.3 3.1-5.5 7-5.5s7 2.2 7 5.5',
  ),
  arrow('M4 12h15M13 6l6 6-6 6', 1.7),
  close('M6 6l12 12M18 6L6 18', 1.7),
  check('M5 13l4.5 4.5L19 7', 2),
  truck(
    'M3 7h11v9H3zM14 10h4l3 3v3h-7z'
    'M5.4 18a1.6 1.6 0 1 0 3.2 0a1.6 1.6 0 1 0 -3.2 0'
    'M15.9 18a1.6 1.6 0 1 0 3.2 0a1.6 1.6 0 1 0 -3.2 0',
    1.5,
  ),
  shield(
    'M12 3l7 3v6c0 4.2-2.9 7.5-7 9-4.1-1.5-7-4.8-7-9V6l7-3Z'
    'M9 12l2 2 4-4',
    1.5,
  ),
  star(
    'M12 3.5l2.6 5.3 5.9.9-4.3 4.1 1 5.8-5.2-2.8-5.2 2.8 1-5.8'
    'L3.5 9.7l5.9-.9L12 3.5Z',
    1.4,
  ),
  spark(
    'M12 3v4M12 17v4M3 12h4M17 12h4M6 6l2.5 2.5M15.5 15.5L18 18'
    'M18 6l-2.5 2.5M8.5 15.5L6 18',
    1.5,
  ),
  bell(
    'M6 9a6 6 0 1 1 12 0c0 4 1.5 5.5 1.5 5.5H4.5S6 13 6 9Z'
    'M10 18a2 2 0 0 0 4 0',
  ),
  share('M12 4v10M8 8l4-4 4 4M5 14v5a1 1 0 0 0 1 1h12a1 1 0 0 0 1-1v-5');

  final String path;
  final double stroke;
  const WebGlyph(this.path, [this.stroke = 1.6]);
}

/// Draws a [WebGlyph].
class WebIcon extends StatelessWidget {
  final WebGlyph glyph;
  final double size;
  final Color color;
  final bool filled;

  const WebIcon(
    this.glyph, {
    super.key,
    this.size = 20,
    required this.color,
    this.filled = false,
  });

  @override
  Widget build(BuildContext context) => CustomPaint(
    size: Size.square(size),
    painter: _GlyphPainter(glyph, color, filled),
  );
}

/// The blue tick next to a verified creator's name.
class WebVerifiedTick extends StatelessWidget {
  final double size;

  const WebVerifiedTick({super.key, this.size = 16});

  @override
  Widget build(BuildContext context) => Tooltip(
    message: 'Verified',
    child: Icon(Icons.verified, size: size, color: const Color(0xFF4EA1F3)),
  );
}

class _GlyphPainter extends CustomPainter {
  final WebGlyph glyph;
  final Color color;
  final bool filled;

  const _GlyphPainter(this.glyph, this.color, this.filled);

  static final Map<WebGlyph, Path> _paths = {};

  static Path _pathOf(WebGlyph glyph) => _paths.putIfAbsent(glyph, () {
    final proxy = _PathProxy();
    writeSvgPathDataToPath(glyph.path, proxy);
    return proxy.path;
  });

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 24, size.height / 24);
    final path = _pathOf(glyph);
    if (filled) canvas.drawPath(path, Paint()..color = color);
    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = glyph.stroke
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(_GlyphPainter oldDelegate) =>
      oldDelegate.glyph != glyph ||
      oldDelegate.color != color ||
      oldDelegate.filled != filled;
}

class _PathProxy extends PathProxy {
  final Path path = Path();

  @override
  void close() => path.close();

  @override
  void cubicTo(
    double x1,
    double y1,
    double x2,
    double y2,
    double x3,
    double y3,
  ) => path.cubicTo(x1, y1, x2, y2, x3, y3);

  @override
  void lineTo(double x, double y) => path.lineTo(x, y);

  @override
  void moveTo(double x, double y) => path.moveTo(x, y);
}
