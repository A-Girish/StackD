import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'theme.dart';

class Donut extends StatelessWidget {
  final List<double> values;
  final List<Color> colors;
  final int? selected;
  final ValueChanged<int> onTap;
  final Widget center;
  const Donut({super.key, required this.values, required this.colors, required this.onTap, required this.center, this.selected});

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    final total = values.fold<double>(0, (a, b) => a + b);
    return SizedBox(
      height: 210,
      child: LayoutBuilder(builder: (ctx, b) {
        final w = b.maxWidth;
        return GestureDetector(
          onTapUp: (d) {
            if (total <= 0) return;
            final o = d.localPosition - Offset(w / 2, 105);
            if (o.distance < 48 || o.distance > 100) return;
            var a = math.atan2(o.dy, o.dx) + math.pi / 2;
            if (a < 0) a += 2 * math.pi;
            var acc = 0.0;
            for (var i = 0; i < values.length; i++) {
              acc += values[i] / total * 2 * math.pi;
              if (a <= acc) { onTap(i); return; }
            }
          },
          child: Stack(alignment: Alignment.center, children: [
            CustomPaint(size: Size(w, 210), painter: _DonutPainter(values, colors, p.ink, p.grey, selected)),
            center,
          ]),
        );
      }),
    );
  }
}

class _DonutPainter extends CustomPainter {
  final List<double> v;
  final List<Color> c;
  final Color ink, empty;
  final int? sel;
  _DonutPainter(this.v, this.c, this.ink, this.empty, this.sel);

  @override
  void paint(Canvas canvas, Size size) {
    final ctr = Offset(size.width / 2, size.height / 2);
    const r = 72.0;
    final rect = Rect.fromCircle(center: ctr, radius: r);
    final total = v.fold<double>(0, (a, b) => a + b);
    if (total <= 0) {
      canvas.drawCircle(ctr, r, Paint()..style = PaintingStyle.stroke..strokeWidth = 34..color = empty);
      return;
    }
    var start = -math.pi / 2;
    final sep = Paint()..color = ink..strokeWidth = 2.5;
    for (var i = 0; i < v.length; i++) {
      final sweep = v[i] / total * 2 * math.pi;
      canvas.drawArc(rect, start, sweep, false, Paint()..style = PaintingStyle.stroke..strokeWidth = i == sel ? 42 : 34..color = c[i]);
      final dir = Offset(math.cos(start), math.sin(start));
      canvas.drawLine(ctr + dir * (r - 21), ctr + dir * (r + 21), sep);
      start += sweep;
    }
  }

  @override
  bool shouldRepaint(covariant _DonutPainter old) => true;
}

class LineSeries {
  final List<double> v;
  final Color color;
  const LineSeries(this.v, this.color);
}

class LineChart extends StatelessWidget {
  final List<LineSeries> series;
  final List<String> labels;
  final double height;
  const LineChart({super.key, required this.series, required this.labels, this.height = 150});
  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    return SizedBox(height: height, width: double.infinity, child: CustomPaint(painter: _LinePainter(series, labels, p.ink, p.mute)));
  }
}

class _LinePainter extends CustomPainter {
  final List<LineSeries> s;
  final List<String> labels;
  final Color ink, mute;
  _LinePainter(this.s, this.labels, this.ink, this.mute);

  @override
  void paint(Canvas canvas, Size size) {
    const l = 10.0, r = 10.0, t = 10.0, b = 22.0;
    final w = size.width - l - r, h = size.height - t - b;
    var mx = 1.0;
    for (final x in s) { for (final y in x.v) { if (y > mx) mx = y; } }
    final n = labels.length;
    double px(int i) => n <= 1 ? l + w / 2 : l + w * i / (n - 1);
    double py(double v) => t + h - h * (v / mx);
    canvas.drawLine(Offset(l, t + h), Offset(l + w, t + h), Paint()..color = mute..strokeWidth = 1.5);
    for (final x in s) {
      final path = Path();
      for (var i = 0; i < x.v.length; i++) {
        i == 0 ? path.moveTo(px(i), py(x.v[i])) : path.lineTo(px(i), py(x.v[i]));
      }
      canvas.drawPath(path, Paint()..style = PaintingStyle.stroke..strokeWidth = 3..color = x.color..strokeJoin = StrokeJoin.round);
      for (var i = 0; i < x.v.length; i++) {
        canvas.drawCircle(Offset(px(i), py(x.v[i])), 4, Paint()..color = x.color);
        canvas.drawCircle(Offset(px(i), py(x.v[i])), 4, Paint()..style = PaintingStyle.stroke..strokeWidth = 1.5..color = ink);
      }
    }
    for (var i = 0; i < n; i++) {
      final tp = TextPainter(
          text: TextSpan(text: labels[i], style: TextStyle(fontSize: 10, color: mute)), textDirection: TextDirection.ltr)
        ..layout();
      tp.paint(canvas, Offset(px(i) - tp.width / 2, t + h + 5));
    }
  }

  @override
  bool shouldRepaint(covariant _LinePainter old) => true;
}
