import 'dart:math';
import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';

/// Animated water wave circle visualization using CustomPainter.
class WaterWaveIndicator extends StatefulWidget {
  final double progress; // 0.0 to 1.0+
  final double currentMl;
  final double goalMl;
  final double size;

  const WaterWaveIndicator({
    super.key,
    required this.progress,
    required this.currentMl,
    required this.goalMl,
    this.size = 280,
  });

  @override
  State<WaterWaveIndicator> createState() => _WaterWaveIndicatorState();
}

class _WaterWaveIndicatorState extends State<WaterWaveIndicator>
    with TickerProviderStateMixin {
  late AnimationController _waveController;
  late AnimationController _fillController;
  late Animation<double> _fillAnimation;

  @override
  void initState() {
    super.initState();
    _waveController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 3),
    )..repeat();

    _fillController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );

    _fillAnimation = Tween<double>(
      begin: 0,
      end: widget.progress.clamp(0.0, 1.0),
    ).animate(CurvedAnimation(
      parent: _fillController,
      curve: Curves.easeOutCubic,
    ));

    _fillController.forward();
  }

  @override
  void didUpdateWidget(WaterWaveIndicator oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.progress != widget.progress) {
      _fillAnimation = Tween<double>(
        begin: _fillAnimation.value,
        end: widget.progress.clamp(0.0, 1.0),
      ).animate(CurvedAnimation(
        parent: _fillController,
        curve: Curves.easeOutCubic,
      ));
      _fillController
        ..reset()
        ..forward();
    }
  }

  @override
  void dispose() {
    _waveController.dispose();
    _fillController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final percent = (widget.progress * 100).clamp(0, 999).toInt();

    return Semantics(
      label: 'Water intake $percent percent of daily goal',
      child: SizedBox(
        width: widget.size,
        height: widget.size,
        child: AnimatedBuilder(
          animation: Listenable.merge([_waveController, _fillAnimation]),
          builder: (context, child) {
            return CustomPaint(
              painter: _WavePainter(
                wavePhase: _waveController.value * 2 * pi,
                fillLevel: _fillAnimation.value,
              ),
              child: child,
            );
          },
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                RichText(
                  text: TextSpan(
                    children: [
                      TextSpan(
                        text: '$percent',
                        style: Theme.of(context)
                            .textTheme
                            .displayLarge
                            ?.copyWith(
                              color: percent > 45
                                  ? Colors.white
                                  : AppColors.onSurface,
                              fontWeight: FontWeight.w800,
                            ),
                      ),
                      TextSpan(
                        text: '%',
                        style: Theme.of(context)
                            .textTheme
                            .headlineMedium
                            ?.copyWith(
                              color: percent > 45
                                  ? Colors.white.withAlpha(200)
                                  : AppColors.onSurfaceVariant,
                            ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${widget.currentMl.toInt()} / ${widget.goalMl.toInt()} ML',
                  style: Theme.of(context).textTheme.labelMedium?.copyWith(
                        color: percent > 45
                            ? Colors.white.withAlpha(180)
                            : AppColors.onSurfaceVariant,
                        letterSpacing: 1.5,
                      ),
                ),
                Text(
                  'Daily Goal',
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: percent > 45
                            ? Colors.white.withAlpha(150)
                            : AppColors.onSurfaceVariant,
                      ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _WavePainter extends CustomPainter {
  final double wavePhase;
  final double fillLevel;

  _WavePainter({required this.wavePhase, required this.fillLevel});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2;

    // Background circle
    final bgPaint = Paint()
      ..color = AppColors.surfaceContainerLow
      ..style = PaintingStyle.fill;
    canvas.drawCircle(center, radius, bgPaint);

    // Clip to circle
    canvas.save();
    final clipPath = Path()
      ..addOval(Rect.fromCircle(center: center, radius: radius));
    canvas.clipPath(clipPath);

    // Water fill with wave
    final waterLevel = size.height * (1 - fillLevel);
    final wavePaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          AppColors.primaryContainer.withAlpha(220),
          AppColors.primary,
        ],
      ).createShader(Rect.fromLTWH(0, waterLevel, size.width, size.height));

    final wavePath = Path();
    wavePath.moveTo(0, size.height);
    wavePath.lineTo(0, waterLevel);

    for (double x = 0; x <= size.width; x++) {
      final y = waterLevel +
          sin((x / size.width * 2 * pi) + wavePhase) * 8 +
          sin((x / size.width * 4 * pi) + wavePhase * 1.5) * 4;
      wavePath.lineTo(x, y);
    }

    wavePath.lineTo(size.width, size.height);
    wavePath.close();

    canvas.drawPath(wavePath, wavePaint);

    // Second wave layer (lighter, offset)
    final wave2Paint = Paint()
      ..color = AppColors.primary.withAlpha(60);

    final wave2Path = Path();
    wave2Path.moveTo(0, size.height);
    wave2Path.lineTo(0, waterLevel + 5);

    for (double x = 0; x <= size.width; x++) {
      final y = waterLevel +
          5 +
          sin((x / size.width * 2 * pi) + wavePhase + pi) * 6 +
          cos((x / size.width * 3 * pi) + wavePhase * 0.8) * 3;
      wave2Path.lineTo(x, y);
    }

    wave2Path.lineTo(size.width, size.height);
    wave2Path.close();

    canvas.drawPath(wave2Path, wave2Paint);

    canvas.restore();

    // Outer ring
    final ringPaint = Paint()
      ..color = AppColors.surfaceContainerHighest
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3;
    canvas.drawCircle(center, radius - 1.5, ringPaint);
  }

  @override
  bool shouldRepaint(_WavePainter old) =>
      old.wavePhase != wavePhase || old.fillLevel != fillLevel;
}
