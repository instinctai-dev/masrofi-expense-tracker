import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../core/theme.dart';

class DonutSlice {
  final double value;
  final Color color;
  const DonutSlice(this.value, this.color);
}

class DonutChart extends StatelessWidget {
  final List<DonutSlice> slices;
  final double size;
  final double thickness;
  final Widget? center;
  const DonutChart({
    super.key,
    required this.slices,
    this.size = 140,
    this.thickness = 22,
    this.center,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          CustomPaint(
            size: Size.square(size),
            painter: _DonutPainter(slices, thickness, context.ac.border),
          ),
          if (center != null) center!,
        ],
      ),
    );
  }
}

class _DonutPainter extends CustomPainter {
  final List<DonutSlice> slices;
  final double thickness;
  final Color empty;
  _DonutPainter(this.slices, this.thickness, this.empty);

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final r = rect.deflate(thickness / 2);
    final total = slices.fold<double>(0, (a, s) => a + s.value);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = thickness
      ..strokeCap = StrokeCap.butt;
    if (total <= 0) {
      paint.color = empty;
      canvas.drawArc(r, 0, math.pi * 2, false, paint);
      return;
    }
    final visible = slices.where((s) => s.value > 0).toList();
    const gap = 0.02;
    var start = -math.pi / 2;
    for (final s in visible) {
      final sweep = s.value / total * math.pi * 2;
      final g = visible.length > 1 ? gap : 0.0;
      paint.color = s.color;
      canvas.drawArc(r, start + g / 2, math.max(0.001, sweep - g), false, paint);
      start += sweep;
    }
  }

  @override
  bool shouldRepaint(covariant _DonutPainter old) =>
      old.slices != slices || old.thickness != thickness;
}

class BarDatum {
  final String label;
  final double value;
  final bool showLabel;
  const BarDatum(this.label, this.value, {this.showLabel = true});
}

/// Simple bar chart with a nice y axis. Y-axis labels are drawn on the right
/// (start side in RTL) to match the design.
class BarChart extends StatelessWidget {
  final List<BarDatum> data;
  final double height;
  final Color color;
  const BarChart({super.key, required this.data, this.height = 150, this.color = kGreen});

  @override
  Widget build(BuildContext context) {
    final ac = context.ac;
    return SizedBox(
      height: height,
      width: double.infinity,
      child: CustomPaint(
        painter: _BarPainter(
          data,
          color,
          ac.border,
          ac.muted,
          Directionality.of(context),
        ),
      ),
    );
  }
}

/// Axis maximum so that three equal steps are round numbers (1, 2 or 5 x 10^k).
double niceMax(double v) {
  if (v <= 0) return 3;
  final raw = v / 3;
  final exp = math.pow(10, (math.log(raw) / math.ln10).floor()).toDouble();
  final f = raw / exp;
  final nf = f <= 1 ? 1 : f <= 2 ? 2 : f <= 5 ? 5 : 10;
  return nf * exp * 3;
}

class _BarPainter extends CustomPainter {
  final List<BarDatum> data;
  final Color color;
  final Color grid;
  final Color text;
  final TextDirection dir;
  _BarPainter(this.data, this.color, this.grid, this.text, this.dir);

  @override
  void paint(Canvas canvas, Size size) {
    const axisW = 34.0;
    const bottomH = 20.0;
    final plotLeft = axisW;
    final plotRight = size.width;
    final plotTop = 6.0;
    final plotBottom = size.height - bottomH;
    final maxV = niceMax(data.fold<double>(0, (m, d) => math.max(m, d.value)));
    final ticks = 3;
    final gridPaint = Paint()
      ..color = grid
      ..strokeWidth = 1;
    final style = TextStyle(fontSize: 10, color: text, fontFamily: kFont);

    for (var i = 0; i <= ticks; i++) {
      final y = plotBottom - (plotBottom - plotTop) * i / ticks;
      canvas.drawLine(Offset(plotLeft, y), Offset(plotRight, y), gridPaint);
      final v = maxV * i / ticks;
      final tp = TextPainter(
        text: TextSpan(text: v.round().toString(), style: style),
        textDirection: TextDirection.ltr,
      )..layout();
      final x = plotLeft - 6 - tp.width;
      tp.paint(canvas, Offset(x, y - tp.height / 2));
    }
    if (data.isEmpty) return;
    final slot = (plotRight - plotLeft) / data.length;
    final barW = math.min(slot * 0.55, 14.0);
    final paint = Paint()..color = color;
    for (var i = 0; i < data.length; i++) {
      final idx = i;
      final cx = plotLeft + slot * (idx + 0.5);
      final d = data[i];
      final h = (plotBottom - plotTop) * (d.value / maxV);
      if (h > 0) {
        final rr = RRect.fromRectAndCorners(
          Rect.fromLTWH(cx - barW / 2, plotBottom - h, barW, h),
          topLeft: const Radius.circular(3),
          topRight: const Radius.circular(3),
        );
        canvas.drawRRect(rr, paint);
      }
      if (d.showLabel) {
        final tp = TextPainter(
          text: TextSpan(text: d.label, style: style),
          textDirection: TextDirection.ltr,
        )..layout();
        tp.paint(canvas, Offset(cx - tp.width / 2, plotBottom + 5));
      }
    }
  }

  @override
  bool shouldRepaint(covariant _BarPainter old) =>
      old.data != data || old.color != color || old.dir != dir;
}
