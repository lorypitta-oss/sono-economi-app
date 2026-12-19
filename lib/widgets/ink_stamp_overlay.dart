import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/scout_theme.dart';
import '../utils/scout_helpers.dart';

class StampOverlayData {
  final int token;
  final bool isIncome;
  final double amount;
  final String category;

  const StampOverlayData({
    required this.token,
    required this.isIncome,
    required this.amount,
    required this.category,
  });
}

/// Timbro animato ad inchiostro che si stampa al centro del Diario di Caccia
/// con colpo aptico e micro-schizzi all'impatto.
class InkStampOverlay extends StatefulWidget {
  final StampOverlayData data;
  final VoidCallback onFinished;

  const InkStampOverlay({
    super.key,
    required this.data,
    required this.onFinished,
  });

  @override
  State<InkStampOverlay> createState() => _InkStampOverlayState();
}

class _InkStampOverlayState extends State<InkStampOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  bool _impactFired = false;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1450),
    )
      ..addListener(_checkImpact)
      ..addStatusListener((status) {
        if (status == AnimationStatus.completed && mounted) {
          widget.onFinished();
        }
      })
      ..forward();
  }

  void _checkImpact() {
    if (!_impactFired && _ctrl.value >= 0.16) {
      _impactFired = true;
      HapticFeedback.heavyImpact();
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isIncome = widget.data.isIncome;
    final inkColor = isIncome ? ScoutColors.income : ScoutColors.expense;
    final darkInk = isIncome ? ScoutColors.incomeDark : ScoutColors.expenseDark;
    final sign = isIncome ? '+' : '-';

    return IgnorePointer(
      child: AnimatedBuilder(
        animation: _ctrl,
        builder: (context, stampWidget) {
          final t = _ctrl.value;

          double scale = 1.0;
          double opacity = 1.0;
          double shakeX = 0.0;

          if (t < 0.16) {
            // Discesa rapida del timbro sulla carta
            final p = Curves.easeInExpo.transform(t / 0.16);
            scale = 2.55 - 1.63 * p; // 2.55 -> 0.92
            opacity = (t / 0.08).clamp(0.0, 1.0);
          } else if (t < 0.25) {
            // Rimbalzo secco all'impatto
            final p = Curves.easeOutBack.transform((t - 0.16) / 0.09);
            scale = 0.92 + 0.08 * p;
            shakeX = math.sin((t - 0.16) * 90) * (1.0 - (t - 0.16) / 0.09) * 4;
          } else if (t > 0.78) {
            // Dissolvenza pulita
            final p = ((t - 0.78) / 0.22).clamp(0.0, 1.0);
            opacity = 1.0 - Curves.easeIn.transform(p);
            scale = 1.0 + 0.04 * p;
          }

          final splashProgress = t < 0.16
              ? 0.0
              : ((t - 0.16) / 0.34).clamp(0.0, 1.0);

          return Opacity(
            opacity: opacity,
            child: Center(
              child: Transform.translate(
                offset: Offset(shakeX, -24),
                child: Stack(
                  clipBehavior: Clip.none,
                  alignment: Alignment.center,
                  children: [
                    if (splashProgress > 0 && splashProgress < 1)
                      SizedBox(
                        width: 290,
                        height: 180,
                        child: CustomPaint(
                          painter: _InkSplatterPainter(
                            progress: splashProgress,
                            color: inkColor,
                          ),
                        ),
                      ),
                    Transform.rotate(
                      angle: -0.17,
                      child: Transform.scale(
                        scale: scale,
                        child: stampWidget,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
        child: Container(
          constraints: const BoxConstraints(minWidth: 218, maxWidth: 268),
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            color: ScoutColors.card.withValues(alpha: 0.94),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: inkColor, width: 3.5),
            boxShadow: [
              BoxShadow(
                color: ScoutColors.ink.withValues(alpha: 0.22),
                blurRadius: 16,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 11),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: inkColor.withValues(alpha: 0.55),
                width: 1.6,
              ),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  isIncome ? '★ ENTRATA ★' : '★ USCITA ★',
                  style: ScoutTheme.body(
                    size: 11,
                    weight: FontWeight.w800,
                    color: darkInk,
                    letterSpacing: 1.6,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '$sign${ScoutHelpers.formatEuro(widget.data.amount)}',
                  textAlign: TextAlign.center,
                  style: ScoutTheme.display(
                    size: 28,
                    weight: FontWeight.w700,
                    color: inkColor,
                    height: 1.05,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  'REGISTRATA · ${widget.data.category.toUpperCase()}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: ScoutTheme.body(
                    size: 10,
                    weight: FontWeight.w800,
                    color: darkInk.withValues(alpha: 0.85),
                    letterSpacing: 0.9,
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

class _InkSplatterPainter extends CustomPainter {
  final double progress;
  final Color color;

  const _InkSplatterPainter({
    required this.progress,
    required this.color,
  });

  static const _drops = [
    (-0.92, -0.58, 4.8),
    (0.95, -0.52, 4.2),
    (-0.98, 0.22, 3.6),
    (0.98, 0.34, 4.6),
    (-0.52, -0.88, 3.8),
    (0.46, -0.92, 3.2),
    (-0.48, 0.88, 4.0),
    (0.56, 0.86, 3.5),
    (-0.12, -0.98, 2.8),
    (0.18, 0.96, 3.0),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final eased = Curves.easeOutCubic.transform(progress);
    final alpha = (1.0 - progress).clamp(0.0, 1.0) * 0.72;
    final paint = Paint()..color = color.withValues(alpha: alpha);

    final cx = size.width / 2;
    final cy = size.height / 2;

    for (final (dx, dy, radius) in _drops) {
      final spread = 0.65 + 0.45 * eased;
      final px = cx + dx * (size.width * 0.48) * spread;
      final py = cy + dy * (size.height * 0.48) * spread;
      canvas.drawCircle(Offset(px, py), radius * (1.0 - progress * 0.35), paint);
    }
  }

  @override
  bool shouldRepaint(covariant _InkSplatterPainter oldDelegate) {
    return oldDelegate.progress != progress || oldDelegate.color != color;
  }
}
