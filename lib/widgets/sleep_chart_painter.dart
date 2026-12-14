import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/sleep_record.dart';

class SleepChartPainter extends CustomPainter {
  final List<SleepRecord> records;

  SleepChartPainter({required this.records});

  @override
  void paint(Canvas canvas, Size size) {
    if (records.isEmpty) {
      _drawPlaceholder(canvas, size);
      return;
    }

    // Keep only last 7 records, and sort chronological (oldest to newest)
    final chartRecords = records.take(7).toList().reversed.toList();
    
    final double paddingX = 40.0;
    final double paddingY = 20.0;
    final double chartWidth = size.width - paddingX * 2;
    final double chartHeight = size.height - paddingY * 2;

    // Draw Grid Lines (Y-Axis splits)
    final Paint gridPaint = Paint()
      ..color = Colors.white.withOpacity(0.04)
      ..strokeWidth = 1.0;

    for (int i = 0; i <= 4; i++) {
      final double y = paddingY + chartHeight * (i / 4.0);
      canvas.drawLine(Offset(paddingX, y), Offset(size.width - paddingX, y), gridPaint);
      
      // Draw Y labels (Quality labels 1-5)
      final textPainter = TextPainter(
        text: TextSpan(
          text: '${5 - i}',
          style: TextStyle(
            color: Colors.white.withOpacity(0.3),
            fontSize: 10,
            fontWeight: FontWeight.bold,
          ),
        ),
        textDirection: ui.TextDirection.ltr,
      )..layout();
      textPainter.paint(canvas, Offset(paddingX - 20, y - textPainter.height / 2));
    }

    // Calculate Points
    final List<Offset> points = [];
    final double stepX = chartRecords.length > 1 ? chartWidth / (chartRecords.length - 1) : chartWidth;

    for (int i = 0; i < chartRecords.length; i++) {
      final record = chartRecords[i];
      // Map quality (1-5) to Y height (1 is bottom, 5 is top)
      final double qualityNormalized = (record.sleepQuality - 1) / 4.0; // 0.0 to 1.0
      final double x = paddingX + i * stepX;
      final double y = paddingY + chartHeight * (1.0 - qualityNormalized);
      points.add(Offset(x, y));
    }

    // Draw Gradient Area under Curve
    if (points.isNotEmpty) {
      final Path areaPath = Path();
      areaPath.moveTo(points.first.dx, paddingY + chartHeight);
      
      // Make smooth curve using Bezier
      for (int i = 0; i < points.length; i++) {
        if (i == 0) {
          areaPath.lineTo(points[i].dx, points[i].dy);
        } else {
          final prev = points[i - 1];
          final curr = points[i];
          final controlX = prev.dx + (curr.dx - prev.dx) / 2;
          areaPath.cubicTo(controlX, prev.dy, controlX, curr.dy, curr.dx, curr.dy);
        }
      }
      areaPath.lineTo(points.last.dx, paddingY + chartHeight);
      areaPath.close();

      final Paint areaPaint = Paint()
        ..shader = ui.Gradient.linear(
          Offset(size.width / 2, paddingY),
          Offset(size.width / 2, paddingY + chartHeight),
          [
            const Color(0xFFC084FC).withOpacity(0.25), // Purple
            const Color(0xFF8B5CF6).withOpacity(0.0),  // Indigo fade
          ],
        );
      canvas.drawPath(areaPath, areaPaint);
    }

    // Draw Smooth Line
    if (points.isNotEmpty) {
      final Path linePath = Path();
      for (int i = 0; i < points.length; i++) {
        if (i == 0) {
          linePath.moveTo(points[i].dx, points[i].dy);
        } else {
          final prev = points[i - 1];
          final curr = points[i];
          final controlX = prev.dx + (curr.dx - prev.dx) / 2;
          linePath.cubicTo(controlX, prev.dy, controlX, curr.dy, curr.dx, curr.dy);
        }
      }

      final Paint linePaint = Paint()
        ..shader = ui.Gradient.linear(
          Offset(paddingX, size.height / 2),
          Offset(size.width - paddingX, size.height / 2),
          [
            const Color(0xFF8B5CF6), // Purple
            const Color(0xFF67E8F9), // Cyan
          ],
        )
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.0
        ..strokeCap = StrokeCap.round;

      canvas.drawPath(linePath, linePaint);
    }

    // Draw Glowing Points & Labels
    final DateFormat formatter = DateFormat('MM/dd');
    for (int i = 0; i < points.length; i++) {
      final point = points[i];
      final record = chartRecords[i];

      // Draw point outer glow
      final Paint glowPaint = Paint()
        ..color = const Color(0xFF67E8F9).withOpacity(0.4)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5.0);
      canvas.drawCircle(point, 6.0, glowPaint);

      // Draw point inner solid
      final Paint pointPaint = Paint()
        ..color = Colors.white
        ..style = PaintingStyle.fill;
      canvas.drawCircle(point, 3.5, pointPaint);

      // Draw X label (Date)
      final String dateStr = formatter.format(record.date);
      final textPainter = TextPainter(
        text: TextSpan(
          text: dateStr,
          style: TextStyle(
            color: Colors.white.withOpacity(0.4),
            fontSize: 9,
            fontWeight: FontWeight.bold,
          ),
        ),
        textDirection: ui.TextDirection.ltr,
      )..layout();
      textPainter.paint(
        canvas,
        Offset(point.dx - textPainter.width / 2, paddingY + chartHeight + 8),
      );
    }
  }

  void _drawPlaceholder(Canvas canvas, Size size) {
    final textPainter = TextPainter(
      text: TextSpan(
        text: 'Record a few sleep sessions to view trends',
        style: TextStyle(
          color: Colors.white.withOpacity(0.3),
          fontSize: 12,
          fontStyle: FontStyle.italic,
        ),
      ),
      textDirection: ui.TextDirection.ltr,
    )..layout();
    textPainter.paint(
      canvas,
      Offset(
        size.width / 2 - textPainter.width / 2,
        size.height / 2 - textPainter.height / 2,
      ),
    );
  }

  @override
  bool shouldRepaint(covariant SleepChartPainter oldDelegate) {
    return oldDelegate.records != records;
  }
}
