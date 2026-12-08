import 'package:flutter/material.dart';
import 'package:ironlog/models/exercise_progress_point.dart';
import 'package:ironlog/utils/app_theme.dart';
import 'package:ironlog/utils/unit_converter.dart';

class CustomLineChart extends StatelessWidget {
  final List<ExerciseProgressPoint> points;
  final String unit;
  final double height;

  const CustomLineChart({
    super.key,
    required this.points,
    required this.unit,
    this.height = 180,
  });

  @override
  Widget build(BuildContext context) {
    final secondary = AppTheme.secondaryTextColor(context);

    if (points.length < 2) {
      return SizedBox(
        height: height,
        child: Center(
          child: Text(
            'Log at least 2 sessions to see progress curve',
            style: TextStyle(color: secondary, fontSize: 13),
          ),
        ),
      );
    }

    return SizedBox(
      height: height,
      child: CustomPaint(
        size: Size.infinite,
        painter: _LineChartPainter(
          points: points,
          unit: unit,
          gridColor: AppTheme.borderColor(context),
          labelColor: secondary,
          dotFillColor: AppTheme.cardColor(context),
        ),
      ),
    );
  }
}

class _LineChartPainter extends CustomPainter {
  final List<ExerciseProgressPoint> points;
  final String unit;
  final Color gridColor;
  final Color labelColor;
  final Color dotFillColor;

  _LineChartPainter({
    required this.points,
    required this.unit,
    required this.gridColor,
    required this.labelColor,
    required this.dotFillColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final values = points
        .map((p) => UnitConverter.displayWeight(p.estimated1Rm, unit))
        .toList();

    double minVal = values.reduce((a, b) => a < b ? a : b);
    double maxVal = values.reduce((a, b) => a > b ? a : b);
    if (maxVal == minVal) {
      minVal -= 5;
      maxVal += 5;
    }

    const double leftPadding = 42;
    const double rightPadding = 16;
    const double topPadding = 16;
    const double bottomPadding = 24;
    final double chartWidth = size.width - leftPadding - rightPadding;
    final double chartHeight = size.height - topPadding - bottomPadding;

    // Horizontal gridlines & Y-axis labels
    final gridPaint = Paint()
      ..color = gridColor.withValues(alpha: 0.45)
      ..strokeWidth = 1;

    for (int g = 0; g < 3; g++) {
      final frac = g / 2;
      final y = topPadding + frac * chartHeight;
      canvas.drawLine(
        Offset(leftPadding, y),
        Offset(size.width - rightPadding, y),
        gridPaint,
      );
      final labelVal = maxVal - frac * (maxVal - minVal);
      final tp = TextPainter(
        text: TextSpan(
          text: labelVal.toStringAsFixed(0),
          style: TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.w700,
            color: labelColor,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(0, y - tp.height / 2));
    }

    final linePath = Path();
    final areaPath = Path();
    final List<Offset> offsets = [];

    for (int i = 0; i < points.length; i++) {
      final x = leftPadding + (i / (points.length - 1)) * chartWidth;
      final normalizedY = (values[i] - minVal) / (maxVal - minVal);
      final y = topPadding + chartHeight - (normalizedY * chartHeight);
      final pt = Offset(x, y);
      offsets.add(pt);

      if (i == 0) {
        linePath.moveTo(pt.dx, pt.dy);
        areaPath.moveTo(pt.dx, topPadding + chartHeight);
        areaPath.lineTo(pt.dx, pt.dy);
      } else {
        linePath.lineTo(pt.dx, pt.dy);
        areaPath.lineTo(pt.dx, pt.dy);
      }
    }

    areaPath.lineTo(offsets.last.dx, topPadding + chartHeight);
    areaPath.close();

    final areaPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          AppTheme.accentGold.withValues(alpha: 0.28),
          AppTheme.accentGold.withValues(alpha: 0.0),
        ],
      ).createShader(
          Rect.fromLTWH(leftPadding, topPadding, chartWidth, chartHeight));

    canvas.drawPath(areaPath, areaPaint);

    final linePaint = Paint()
      ..color = AppTheme.accentGold
      ..strokeWidth = 3
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    canvas.drawPath(linePath, linePaint);

    // Draw intermediate dots in gold-bordered dark fill
    final dotStroke = Paint()
      ..color = AppTheme.accentGold
      ..strokeWidth = 2.5
      ..style = PaintingStyle.stroke;
    final dotFill = Paint()
      ..color = dotFillColor
      ..style = PaintingStyle.fill;

    for (int i = 0; i < offsets.length - 1; i++) {
      canvas.drawCircle(offsets[i], 4, dotFill);
      canvas.drawCircle(offsets[i], 4, dotStroke);
    }

    // Highlight latest point in PR green
    final lastPt = offsets.last;
    canvas.drawCircle(
      lastPt,
      8,
      Paint()..color = AppTheme.accentGreen.withValues(alpha: 0.22),
    );
    canvas.drawCircle(
      lastPt,
      4.5,
      Paint()..color = AppTheme.accentGreen,
    );

    // First and last date labels on X-axis
    void paintXLabel(DateTime date, double x, Color color) {
      final tp = TextPainter(
        text: TextSpan(
          text: '${date.month}/${date.day}',
          style: TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.w600,
            color: color,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      final clampedX = (x - tp.width / 2).clamp(0.0, size.width - tp.width);
      tp.paint(canvas, Offset(clampedX, size.height - tp.height));
    }

    paintXLabel(points.first.date, offsets.first.dx, labelColor);
    paintXLabel(points.last.date, offsets.last.dx, AppTheme.accentGreen);
  }

  @override
  bool shouldRepaint(covariant _LineChartPainter oldDelegate) => true;
}
