import 'package:material_ui/material_ui.dart';
import '../theme/app_theme.dart';

class StatusRangeBar extends StatelessWidget {
  final List<Color> segmentColors;
  final double position; // 0.0..1.0
  final double height;

  const StatusRangeBar({
    super.key,
    required this.segmentColors,
    required this.position,
    this.height = 22,
  });

  factory StatusRangeBar.threeZones({required double position}) => StatusRangeBar(
        segmentColors: const [
          AppColors.normalGreenBar,
          AppColors.riskOrangeBar,
          AppColors.highRedBar,
        ],
        position: position,
      );

  factory StatusRangeBar.fourZones({required double position}) => StatusRangeBar(
        segmentColors: const [
          AppColors.lowYellow,
          AppColors.normalGreenBar,
          AppColors.riskOrangeBar,
          AppColors.highRedBar,
        ],
        position: position,
      );

  factory StatusRangeBar.uricAcid({required double position}) => StatusRangeBar(
        segmentColors: const [
          AppColors.lowYellow,
          AppColors.normalGreenBar,
          AppColors.highRedBar,
        ],
        position: position,
      );

  @override
  Widget build(BuildContext context) {
    final cs = context.cs;
    final target = position.clamp(0.03, 0.97);
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(end: target),
      duration: AppMotion.duration(context, AppMotion.gentle),
      curve: AppMotion.curve(context),
      builder: (context, animatedPos, _) {
        return SizedBox(
          height: height,
          width: double.infinity,
          child: CustomPaint(
            painter: _RangeBarPainter(
              segmentColors: segmentColors,
              position: animatedPos,
              caretColor: cs.stone,
            ),
          ),
        );
      },
    );
  }
}

class _RangeBarPainter extends CustomPainter {
  final List<Color> segmentColors;
  final double position;
  final Color caretColor;

  _RangeBarPainter({
    required this.segmentColors,
    required this.position,
    required this.caretColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    const gap = 3.0;
    const barHeight = 9.0;
    final barTop = size.height - barHeight;
    final count = segmentColors.length;
    final segWidth = (size.width - gap * (count - 1)) / count;

    for (var i = 0; i < count; i++) {
      final left = i * (segWidth + gap);
      final isFirst = i == 0;
      final isLast = i == count - 1;
      final rrect = RRect.fromRectAndCorners(
        Rect.fromLTWH(left, barTop, segWidth, barHeight),
        topLeft: Radius.circular(isFirst ? 5 : 2),
        bottomLeft: Radius.circular(isFirst ? 5 : 2),
        topRight: Radius.circular(isLast ? 5 : 2),
        bottomRight: Radius.circular(isLast ? 5 : 2),
      );
      canvas.drawRRect(rrect, Paint()..color = segmentColors[i]);
    }

    final markerX = position * size.width;
    const caretW = 10.0;
    const caretH = 6.5;
    final caretBottom = barTop - 3.5;

    final path = Path()
      ..moveTo(markerX, caretBottom)
      ..lineTo(markerX - caretW / 2, caretBottom - caretH)
      ..lineTo(markerX + caretW / 2, caretBottom - caretH)
      ..close();

    canvas.drawPath(
      path,
      Paint()
        ..color = caretColor
        ..style = PaintingStyle.fill,
    );
  }

  @override
  bool shouldRepaint(covariant _RangeBarPainter oldDelegate) =>
      oldDelegate.position != position ||
      oldDelegate.segmentColors != segmentColors ||
      oldDelegate.caretColor != caretColor;
}
