import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../../core/theme/zervgo_theme.dart';

class ZervGoLogo extends StatelessWidget {
  const ZervGoLogo({super.key, this.height = 56, this.markOnly = false});

  final double height;
  final bool markOnly;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final asset = markOnly
        ? (isDark ? 'assets/images/logo-mark-dark.png' : 'assets/images/logo-mark-light.png')
        : (isDark ? 'assets/images/logo-dark.png' : 'assets/images/logo-light.png');
    return Image.asset(
      asset,
      height: height,
      fit: BoxFit.contain,
      errorBuilder: (_, _, _) => Text(
        'ZERVGO',
        style: TextStyle(
          fontSize: height * 0.45,
          fontWeight: FontWeight.w800,
          color: isDark ? Colors.white : ZervGoColors.navy,
        ),
      ),
    );
  }
}

class CompletenessRing extends StatelessWidget {
  const CompletenessRing({
    super.key,
    required this.percent,
    this.size = 112,
    this.strokeWidth = 10,
    this.fontSize = 26,
  });

  final int percent;
  final double size;
  final double strokeWidth;
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final trackColor = isDark ? ZervGoColors.lineDark : ZervGoColors.lineLight;

    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _RingPainter(
          progress: percent.clamp(0, 100) / 100.0,
          trackColor: trackColor,
          progressColor: percent == 100
              ? (isDark ? ZervGoColors.successDark : ZervGoColors.successLight)
              : ZervGoColors.red,
          strokeWidth: strokeWidth,
        ),
        child: Center(
          child: Text(
            '$percent%',
            style: TextStyle(
              fontSize: fontSize,
              fontWeight: FontWeight.w800,
              color: Theme.of(context).colorScheme.onSurface,
            ),
          ),
        ),
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  _RingPainter({
    required this.progress,
    required this.trackColor,
    required this.progressColor,
    required this.strokeWidth,
  });

  final double progress;
  final Color trackColor;
  final Color progressColor;
  final double strokeWidth;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (size.width - strokeWidth) / 2;
    final trackPaint = Paint()
      ..color = trackColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;

    final activePaint = Paint()
      ..color = progressColor
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = strokeWidth;

    canvas.drawCircle(center, radius, trackPaint);
    if (progress > 0) {
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        -math.pi / 2,
        2 * math.pi * progress,
        false,
        activePaint,
      );
    } else {
      // Red dot indicator at 12 o'clock when 0% (matching UI screenshot)
      canvas.drawCircle(
        Offset(center.dx, center.dy - radius),
        strokeWidth * 0.45,
        Paint()..color = progressColor,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _RingPainter old) =>
      old.progress != progress || old.trackColor != trackColor || old.progressColor != progressColor;
}

class WizardStepScaffold extends StatelessWidget {
  const WizardStepScaffold({
    super.key,
    required this.stepNumber,
    required this.completenessPercent,
    required this.title,
    required this.subtitle,
    required this.body,
    required this.primaryLabel,
    required this.onPrimary,
    required this.onDoItLater,
    required this.onBack,
  });

  final int stepNumber;
  final int completenessPercent;
  final String title;
  final String subtitle;
  final Widget body;
  final String primaryLabel;
  final VoidCallback onPrimary;
  final VoidCallback onDoItLater;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final line = isDark ? ZervGoColors.lineDark : ZervGoColors.lineLight;

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
              child: Row(
                children: [
                  InkWell(
                    onTap: onBack,
                    borderRadius: BorderRadius.circular(12),
                    child: Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: Theme.of(context).cardTheme.color,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: line),
                      ),
                      child: const Icon(Icons.chevron_left, size: 22),
                    ),
                  ),
                  Expanded(
                    child: Text(
                      'Step $stepNumber of 7',
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
                    ),
                  ),
                  CompletenessRing(
                    percent: completenessPercent,
                    size: 40,
                    strokeWidth: 4,
                    fontSize: 11,
                  ),
                ],
              ),
            ),
            // Linear progress bar (navy to red gradient)
            Container(
              height: 4,
              width: double.infinity,
              color: line,
              alignment: Alignment.centerLeft,
              child: FractionallySizedBox(
                widthFactor: stepNumber / 7.0,
                child: Container(
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(colors: [ZervGoColors.navy2, ZervGoColors.red]),
                  ),
                ),
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 20, 16, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: Theme.of(context).textTheme.headlineMedium),
                    const SizedBox(height: 6),
                    Text(subtitle, style: Theme.of(context).textTheme.bodySmall?.copyWith(fontSize: 13.5)),
                    const SizedBox(height: 20),
                    body,
                  ],
                ),
              ),
            ),
            Container(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
              decoration: BoxDecoration(
                color: Theme.of(context).scaffoldBackgroundColor,
                border: Border(top: BorderSide(color: line)),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  ElevatedButton(onPressed: onPrimary, child: Text(primaryLabel)),
                  const SizedBox(height: 8),
                  TextButton(
                    onPressed: onDoItLater,
                    child: Text(
                      'Do it later',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: isDark ? ZervGoColors.textSecondaryDark : ZervGoColors.navy,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class VerifiedBadgeChip extends StatelessWidget {
  const VerifiedBadgeChip({super.key, required this.label});
  final String label;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final color = isDark ? ZervGoColors.successDark : ZervGoColors.successLight;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Theme.of(context).cardTheme.color,
        borderRadius: BorderRadius.circular(30),
        border: Border.all(color: isDark ? ZervGoColors.lineDark : ZervGoColors.lineLight),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.verified_user_outlined, size: 14, color: color),
          const SizedBox(width: 5),
          Text(label, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
        ],
      ),
    );
  }
}

class StageProgressBar extends StatelessWidget {
  const StageProgressBar({super.key, required this.stage});
  final int stage;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final empty = isDark ? ZervGoColors.lineDark : ZervGoColors.lineLight;
    return Row(
      children: List.generate(6, (idx) {
        final active = idx < stage;
        return Expanded(
          child: Container(
            height: 5,
            margin: EdgeInsets.only(right: idx == 5 ? 0 : 4),
            decoration: BoxDecoration(
              color: active ? (idx == stage - 1 ? ZervGoColors.red : ZervGoColors.navy2) : empty,
              borderRadius: BorderRadius.circular(4),
            ),
          ),
        );
      }),
    );
  }
}
