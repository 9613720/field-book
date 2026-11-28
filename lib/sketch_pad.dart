import 'package:flutter/material.dart';

import 'models.dart';

/// מחזיק את מצב הסקיצה: הקווים, הצבע והעובי הנוכחיים.
class SketchController extends ChangeNotifier {
  final List<Stroke> strokes = [];
  Color color = Colors.black;
  double width = 3;

  bool get isEmpty => strokes.isEmpty;

  void start(Offset p) {
    strokes.add(Stroke(color: color, width: width, points: [p]));
    notifyListeners();
  }

  void extend(Offset p) {
    if (strokes.isEmpty) return;
    strokes.last.points.add(p);
    notifyListeners();
  }

  void undo() {
    if (strokes.isEmpty) return;
    strokes.removeLast();
    notifyListeners();
  }

  void clear() {
    strokes.clear();
    notifyListeners();
  }

  void setColor(Color c) {
    color = c;
    notifyListeners();
  }

  void setWidth(double w) {
    width = w;
    notifyListeners();
  }

  /// עותק של הקווים לשמירה עם הנקודה.
  List<Stroke> snapshot() => strokes.map((s) => s.copy()).toList();
}

/// משטח ציור ביד חופשית.
class SketchPad extends StatelessWidget {
  final SketchController controller;

  const SketchPad({super.key, required this.controller});

  @override
  Widget build(BuildContext context) {
    return ClipRect(
      child: GestureDetector(
        onPanStart: (d) => controller.start(d.localPosition),
        onPanUpdate: (d) => controller.extend(d.localPosition),
        child: CustomPaint(
          painter: SketchPainter(controller.strokes, repaint: controller),
          child: const SizedBox.expand(),
        ),
      ),
    );
  }
}

class SketchPainter extends CustomPainter {
  final List<Stroke> strokes;

  SketchPainter(this.strokes, {super.repaint});

  static const double _gridStep = 25;

  @override
  void paint(Canvas canvas, Size size) {
    // רקע לבן ורשת עדינה כמו בפנקס משובץ
    canvas.drawRect(Offset.zero & size, Paint()..color = Colors.white);
    final grid = Paint()
      ..color = const Color(0xFFE4E8EC)
      ..strokeWidth = 1;
    for (double x = 0; x <= size.width; x += _gridStep) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), grid);
    }
    for (double y = 0; y <= size.height; y += _gridStep) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), grid);
    }

    paintStrokes(canvas, strokes);
  }

  @override
  bool shouldRepaint(covariant SketchPainter oldDelegate) => true;
}

/// מצייר רשימת קווים על canvas (משמש גם למסך וגם לייצוא תמונה).
void paintStrokes(Canvas canvas, List<Stroke> strokes) {
  for (final s in strokes) {
    if (s.points.isEmpty) continue;
    if (s.points.length == 1) {
      canvas.drawCircle(s.points.first, s.width / 2, Paint()..color = s.color);
      continue;
    }
    final paint = Paint()
      ..color = s.color
      ..strokeWidth = s.width
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke;
    final path = Path()..moveTo(s.points.first.dx, s.points.first.dy);
    for (final p in s.points.skip(1)) {
      path.lineTo(p.dx, p.dy);
    }
    canvas.drawPath(path, paint);
  }
}
