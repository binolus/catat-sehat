import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';
import '../theme/app_theme.dart';

class BmiGauge extends StatelessWidget {
  /// Normalized position from 0.0 (far left / Kurus) to 1.0 (far right / Obesitas)
  final double position;
  final double size;

  const BmiGauge({
    super.key,
    required this.position,
    this.size = 132,
  });

  @override
  Widget build(BuildContext context) {
    final cs = context.cs;
    final target = position.clamp(0.02, 0.98);
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(end: target),
      duration: AppMotion.duration(context, AppMotion.gentle),
      curve: AppMotion.curve(context),
      builder: (context, animatedPos, _) {
        return SizedBox(
          width: size,
          height: size * 0.62,
          child: CustomPaint(
            painter: _BmiGaugePainter(
              position: animatedPos,
              needleColor: cs.textPrimary,
              hubColor: cs.stone,
              centerBgColor: cs.surfaceAlt,
            ),
          ),
        );
      },
    );
  }
}

class _BmiGaugePainter extends CustomPainter {
  final double position;
  final Color needleColor;
  final Color hubColor;
  final Color centerBgColor;

  _BmiGaugePainter({
    required this.position,
    required this.needleColor,
    required this.hubColor,
    required this.centerBgColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final strokeWidth = size.width * 0.115;
    final radius = (size.width - strokeWidth) / 2;
    final center = Offset(size.width / 2, size.height - strokeWidth * 0.55);
    final rect = Rect.fromCircle(center: center, radius: radius);

    const colors = [
      AppColors.lowYellow,
      AppColors.normalGreenBar,
      AppColors.riskOrangeBar,
      AppColors.highRedBar,
    ];

    const totalSweep = math.pi;
    const gap = 0.045;
    final segSweep = (totalSweep - gap * (colors.length - 1)) / colors.length;

    for (var i = 0; i < colors.length; i++) {
      final startAngle = math.pi + i * (segSweep + gap);
      final paint = Paint()
        ..color = colors[i]
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.butt;
      canvas.drawArc(rect, startAngle, segSweep, false, paint);
    }

    final iconBg = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: Offset(center.dx, center.dy - radius * 0.36),
        width: size.width * 0.2,
        height: size.width * 0.2,
      ),
      const Radius.circular(6),
    );
    canvas.drawRRect(
      iconBg,
      Paint()..color = centerBgColor,
    );

    final needleAngle = math.pi + position * math.pi;
    final needleLen = radius * 0.78;
    final tip = Offset(
      center.dx + needleLen * math.cos(needleAngle),
      center.dy + needleLen * math.sin(needleAngle),
    );

    final perp = needleAngle + math.pi / 2;
    final baseHalf = size.width * 0.032;
    final p1 = Offset(
      center.dx + baseHalf * math.cos(perp),
      center.dy + baseHalf * math.sin(perp),
    );
    final p2 = Offset(
      center.dx - baseHalf * math.cos(perp),
      center.dy - baseHalf * math.sin(perp),
    );

    final needlePath = Path()
      ..moveTo(p1.dx, p1.dy)
      ..lineTo(tip.dx, tip.dy)
      ..lineTo(p2.dx, p2.dy)
      ..close();

    canvas.drawPath(
      needlePath,
      Paint()
        ..color = needleColor
        ..style = PaintingStyle.fill,
    );

    canvas.drawCircle(
      center,
      baseHalf * 1.25,
      Paint()..color = hubColor,
    );
  }

  @override
  bool shouldRepaint(covariant _BmiGaugePainter oldDelegate) =>
      oldDelegate.position != position ||
      oldDelegate.needleColor != needleColor;
}
