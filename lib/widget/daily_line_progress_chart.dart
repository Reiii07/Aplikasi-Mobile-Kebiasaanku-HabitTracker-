import 'package:flutter/material.dart';

class DailyLineProgressChart extends StatelessWidget {
  final List<double> values;
  final List<String> labels;
  final double maxValue;
  final String unitSuffix;

  const DailyLineProgressChart({
    super.key,
    required this.values,
    required this.labels,
    this.maxValue = 100,
    this.unitSuffix = '%',
  });

  @override
  Widget build(BuildContext context) {
    final safeValues = values.isEmpty ? [0.0] : values;
    final effectiveMax = maxValue <= 0 ? 100.0 : maxValue;
    final theme = Theme.of(context);
    const stravaOrange = Color(0xFFFC4C02);

    return Card(
      elevation: 1.5,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Tren Progres Harian',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  'Grafik Garis',
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: stravaOrange,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            SizedBox(
              height: 185,
              width: double.infinity,
              child: CustomPaint(
                painter: _AreaLineChartPainter(
                  values: safeValues,
                  maxValue: effectiveMax,
                  lineColor: stravaOrange,
                  fillColor: stravaOrange.withValues(alpha: 0.14),
                  gridColor: theme.colorScheme.outlineVariant,
                  labelStyle: theme.textTheme.labelSmall ??
                      const TextStyle(fontSize: 10),
                  unitSuffix: unitSuffix,
                ),
              ),
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: labels
                  .map(
                    (label) => Text(
                      label,
                      style: theme.textTheme.bodySmall,
                    ),
                  )
                  .toList(),
            ),
          ],
        ),
      ),
    );
  }
}

class _AreaLineChartPainter extends CustomPainter {
  final List<double> values;
  final double maxValue;
  final Color lineColor;
  final Color fillColor;
  final Color gridColor;
  final TextStyle labelStyle;
  final String unitSuffix;

  _AreaLineChartPainter({
    required this.values,
    required this.maxValue,
    required this.lineColor,
    required this.fillColor,
    required this.gridColor,
    required this.labelStyle,
    required this.unitSuffix,
  });

  @override
  void paint(Canvas canvas, Size size) {
    const horizontalPadding = 14.0;
    const topPadding = 22.0;
    const bottomPadding = 10.0;

    final chartWidth = size.width - (horizontalPadding * 2);
    final chartHeight = size.height - topPadding - bottomPadding;

    final gridPaint = Paint()
      ..color = gridColor
      ..strokeWidth = 1;

    for (int i = 0; i <= 4; i++) {
      final y = topPadding + (chartHeight * (i / 4));
      canvas.drawLine(
        Offset(horizontalPadding, y),
        Offset(size.width - horizontalPadding, y),
        gridPaint,
      );
    }

    final points = <Offset>[];
    final stepX = values.length > 1 ? chartWidth / (values.length - 1) : 0.0;

    for (int i = 0; i < values.length; i++) {
      final clamped = values[i].clamp(0.0, maxValue);
      final normalizedY = clamped / maxValue;
      final x = horizontalPadding + (stepX * i);
      final y = topPadding + chartHeight - (normalizedY * chartHeight);
      points.add(Offset(x, y));
    }

    if (points.length >= 2) {
      final linePath = Path()..moveTo(points.first.dx, points.first.dy);
      for (int i = 1; i < points.length; i++) {
        linePath.lineTo(points[i].dx, points[i].dy);
      }

      final areaPath = Path.from(linePath)
        ..lineTo(points.last.dx, topPadding + chartHeight)
        ..lineTo(points.first.dx, topPadding + chartHeight)
        ..close();

      canvas.drawPath(
        areaPath,
        Paint()
          ..color = fillColor
          ..style = PaintingStyle.fill,
      );

      canvas.drawPath(
        linePath,
        Paint()
          ..color = lineColor
          ..strokeWidth = 3
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round,
      );
    }

    final dotPaint = Paint()
      ..color = lineColor
      ..style = PaintingStyle.fill;

    final borderPaint = Paint()
      ..color = Colors.white
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke;

    for (int i = 0; i < points.length; i++) {
      final pt = points[i];
      canvas.drawCircle(pt, 4.5, dotPaint);
      canvas.drawCircle(pt, 4.5, borderPaint);

      final textPainter = TextPainter(
        text: TextSpan(
          text: '${values[i].toStringAsFixed(0)}$unitSuffix',
          style: labelStyle.copyWith(fontWeight: FontWeight.w600),
        ),
        textDirection: TextDirection.ltr,
      )..layout();

      final labelX = (pt.dx - (textPainter.width / 2)).clamp(
        0.0,
        size.width - textPainter.width,
      );
      final labelY = (pt.dy - textPainter.height - 6).clamp(
        0.0,
        size.height - textPainter.height,
      );

      textPainter.paint(canvas, Offset(labelX, labelY));
    }
  }

  @override
  bool shouldRepaint(covariant _AreaLineChartPainter oldDelegate) {
    return oldDelegate.values != values ||
        oldDelegate.maxValue != maxValue ||
        oldDelegate.lineColor != lineColor ||
        oldDelegate.fillColor != fillColor ||
        oldDelegate.gridColor != gridColor ||
        oldDelegate.unitSuffix != unitSuffix;
  }
}