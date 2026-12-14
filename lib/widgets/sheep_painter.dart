import 'dart:math' as math;
import 'package:flutter/material.dart';

enum SheepState { standing, running, jumping }

class SheepPainter extends CustomPainter {
  final SheepState state;
  final double animationValue; // Controls leg oscillation during running
  final double jumpProgress; // 0.0 (takeoff) to 1.0 (landing)
  final Color woolColor;
  final Color skinColor;

  SheepPainter({
    required this.state,
    required this.animationValue,
    this.jumpProgress = 0.0,
    this.woolColor = const Color(0xFFF8FAFC), // Off-white
    this.skinColor = const Color(0xFF334155), // Charcoal
  });

  @override
  void paint(Canvas canvas, Size size) {
    final double width = size.width;
    final double height = size.height;
    final Offset center = Offset(width * 0.5, height * 0.5);

    // Dynamic angles based on state (negated for left-facing movement)
    double frontLegAngle = 0.0;
    double backLegAngle = 0.0;
    double bobbingOffset = 0.0;

    if (state == SheepState.running) {
      // Leg swing oscillation
      frontLegAngle = -math.sin(animationValue * math.pi * 4) * 0.5;
      backLegAngle = math.sin(animationValue * math.pi * 4) * 0.5;
      // Body bobbing
      bobbingOffset = (math.cos(animationValue * math.pi * 8) + 1.0) * 2.0;
    } else if (state == SheepState.jumping) {
      // During jump, tuck or extend legs
      if (jumpProgress < 0.2) {
        frontLegAngle = -0.5; // push off
        backLegAngle = 0.5;
      } else if (jumpProgress < 0.8) {
        frontLegAngle = 0.6; // flying pose: legs tucked/pointing in
        backLegAngle = -0.6;
      } else {
        frontLegAngle = -0.4; // prepare landing: legs out
        backLegAngle = 0.4;
      }
      bobbingOffset = 0.0;
    }

    final double sheepY = center.dy - bobbingOffset;

    // 1. Draw Legs (back layer) - X positions mirrored
    final Paint legPaint = Paint()
      ..color = skinColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = width * 0.08
      ..strokeCap = StrokeCap.round;

    final double legLength = height * 0.3;

    // Back-left leg (now on the right relative to body)
    _drawLeg(canvas, Offset(center.dx + width * 0.2, sheepY + height * 0.15),
        backLegAngle, legLength, legPaint);
    // Back-right leg (now on the left relative to body)
    _drawLeg(canvas, Offset(center.dx - width * 0.1, sheepY + height * 0.15),
        frontLegAngle, legLength, legPaint);

    // 2. Draw Tail (now on the right)
    final Paint tailPaint = Paint()
      ..color = woolColor
      ..style = PaintingStyle.fill;
    canvas.drawCircle(Offset(center.dx + width * 0.38, sheepY - height * 0.05), width * 0.09, tailPaint);

    // 3. Draw Body (Fluffy wool, shifted right)
    final Paint bodyPaint = Paint()
      ..color = woolColor
      ..style = PaintingStyle.fill;

    // Base body shape
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(center.dx + width * 0.05, sheepY), width: width * 0.65, height: height * 0.5),
        Radius.circular(height * 0.25),
      ),
      bodyPaint,
    );

    // Cloud-like fluff circles around body (mirrored X offsets)
    final double radius = width * 0.18;
    canvas.drawCircle(Offset(center.dx + width * 0.25, sheepY - height * 0.15), radius, bodyPaint);
    canvas.drawCircle(Offset(center.dx + width * 0.05, sheepY - height * 0.2), radius * 1.1, bodyPaint);
    canvas.drawCircle(Offset(center.dx - width * 0.15, sheepY - height * 0.12), radius * 0.9, bodyPaint);
    canvas.drawCircle(Offset(center.dx + width * 0.28, sheepY + height * 0.1), radius, bodyPaint);
    canvas.drawCircle(Offset(center.dx + width * 0.08, sheepY + height * 0.18), radius, bodyPaint);
    canvas.drawCircle(Offset(center.dx - width * 0.12, sheepY + height * 0.12), radius, bodyPaint);

    // 4. Draw Legs (front layer) - X positions mirrored
    // Front-left leg (now on the right relative to body)
    _drawLeg(canvas, Offset(center.dx + width * 0.15, sheepY + height * 0.15),
        -backLegAngle, legLength, legPaint);
    // Front-right leg (now on the left relative to body)
    _drawLeg(canvas, Offset(center.dx - width * 0.18, sheepY + height * 0.15),
        -frontLegAngle, legLength, legPaint);

    // 5. Draw Head (now on the left)
    final Paint headPaint = Paint()
      ..color = skinColor
      ..style = PaintingStyle.fill;

    final double headWidth = width * 0.24;
    final double headHeight = height * 0.32;
    final Offset headCenter = Offset(center.dx - width * 0.35, sheepY - height * 0.05);

    // Head path (pear shaped)
    final Path headPath = Path();
    headPath.addOval(Rect.fromCenter(center: headCenter, width: headWidth, height: headHeight));
    canvas.drawPath(headPath, headPaint);

    // Head wool (fluffy top hat on the head)
    canvas.drawCircle(Offset(headCenter.dx, headCenter.dy - headHeight * 0.4), width * 0.09, bodyPaint);
    canvas.drawCircle(Offset(headCenter.dx + width * 0.04, headCenter.dy - headHeight * 0.45), width * 0.07, bodyPaint);
    canvas.drawCircle(Offset(headCenter.dx - width * 0.04, headCenter.dy - headHeight * 0.43), width * 0.07, bodyPaint);

    // 6. Draw Ears (now on the right of the head)
    final Paint earPaint = Paint()
      ..color = skinColor
      ..style = PaintingStyle.fill;
    
    // Left ear (tilted down)
    canvas.save();
    canvas.translate(headCenter.dx + headWidth * 0.3, headCenter.dy - headHeight * 0.1);
    canvas.rotate(-math.pi * 0.25);
    canvas.drawOval(Rect.fromCenter(center: Offset.zero, width: width * 0.08, height: height * 0.18), earPaint);
    canvas.restore();

    // 7. Draw Eyes (now on the left of the head)
    final Offset eyeOffset = Offset(headCenter.dx - headWidth * 0.15, headCenter.dy - headHeight * 0.05);
    // Draw closed eyes for sleeping look or simple cute eyes.
    final Paint eyeLinePaint = Paint()
      ..color = Colors.white70
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0
      ..strokeCap = StrokeCap.round;

    final Path eyePath = Path()
      ..moveTo(eyeOffset.dx - 4, eyeOffset.dy)
      ..quadraticBezierTo(eyeOffset.dx, eyeOffset.dy + 4, eyeOffset.dx + 4, eyeOffset.dy);
    canvas.drawPath(eyePath, eyeLinePaint);
  }

  void _drawLeg(Canvas canvas, Offset joint, double angle, double length, Paint paint) {
    canvas.save();
    canvas.translate(joint.dx, joint.dy);
    canvas.rotate(angle);
    canvas.drawLine(Offset.zero, Offset(0, length), paint);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant SheepPainter oldDelegate) {
    return oldDelegate.state != state ||
        oldDelegate.animationValue != animationValue ||
        oldDelegate.jumpProgress != jumpProgress ||
        oldDelegate.woolColor != woolColor ||
        oldDelegate.skinColor != skinColor;
  }
}
