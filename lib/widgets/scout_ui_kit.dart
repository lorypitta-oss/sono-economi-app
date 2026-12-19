import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/scout_theme.dart';
import '../utils/scout_helpers.dart';

/// Pulsante fisico stile taccuino (.scout-btn) che affonda al tocco con aptica.
class ScoutPressButton extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTap;
  final Color backgroundColor;
  final Color borderColor;
  final double borderRadius;
  final double shadowDepth;
  final EdgeInsetsGeometry padding;
  final bool enabled;
  final String? tooltip;

  const ScoutPressButton({
    super.key,
    required this.child,
    this.onTap,
    this.backgroundColor = ScoutColors.card,
    this.borderColor = ScoutColors.ink,
    this.borderRadius = 14,
    this.shadowDepth = 3,
    this.padding = const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
    this.enabled = true,
    this.tooltip,
  });

  @override
  State<ScoutPressButton> createState() => _ScoutPressButtonState();
}

class _ScoutPressButtonState extends State<ScoutPressButton> {
  bool _pressed = false;

  bool get _interactive => widget.enabled && widget.onTap != null;

  void _setPressed(bool value) {
    if (_pressed == value) return;
    setState(() => _pressed = value);
  }

  @override
  Widget build(BuildContext context) {
    final activePress = _pressed && _interactive;
    final offsetY = activePress ? widget.shadowDepth : 0.0;
    final currentShadow = activePress ? 0.0 : widget.shadowDepth;

    Widget button = MouseRegion(
      cursor: _interactive ? SystemMouseCursors.click : SystemMouseCursors.basic,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: _interactive
            ? (_) {
                HapticFeedback.selectionClick();
                _setPressed(true);
              }
            : null,
        onTapUp: _interactive ? (_) => _setPressed(false) : null,
        onTapCancel: _interactive ? () => _setPressed(false) : null,
        onTap: _interactive
            ? () {
                HapticFeedback.lightImpact();
                widget.onTap?.call();
              }
            : null,
        child: Opacity(
          opacity: widget.enabled ? 1.0 : 0.55,
          child: Padding(
            padding: EdgeInsets.only(bottom: widget.shadowDepth),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 90),
              curve: Curves.easeOut,
              transform: Matrix4.translationValues(0, offsetY, 0),
              padding: widget.padding,
              decoration: BoxDecoration(
                color: widget.backgroundColor,
                borderRadius: BorderRadius.circular(widget.borderRadius),
                border: Border.all(color: widget.borderColor, width: 2),
                boxShadow: [
                  BoxShadow(
                    color: widget.borderColor,
                    offset: Offset(0, currentShadow),
                  ),
                ],
              ),
              child: widget.child,
            ),
          ),
        ),
      ),
    );

    if (widget.tooltip != null && widget.tooltip!.isNotEmpty) {
      button = Tooltip(message: widget.tooltip!, child: button);
    }

    return button;
  }
}

/// Contatore animato per importi in Euro con interpolazione cubica fluida.
class AnimatedEuroText extends StatelessWidget {
  final double value;
  final TextStyle style;
  final String prefix;
  final bool haloShadow;
  final Duration duration;

  const AnimatedEuroText({
    super.key,
    required this.value,
    required this.style,
    this.prefix = '',
    this.haloShadow = false,
    this.duration = const Duration(milliseconds: 520),
  });

  @override
  Widget build(BuildContext context) {
    final effectiveStyle = haloShadow
        ? style.copyWith(
            shadows: const [
              Shadow(color: ScoutColors.card, offset: Offset(0, 2)),
              Shadow(color: ScoutColors.card, blurRadius: 8),
            ],
          )
        : style;

    return TweenAnimationBuilder<double>(
      tween: Tween<double>(end: value),
      duration: duration,
      curve: Curves.easeOutCubic,
      builder: (context, animatedValue, _) {
        final formatted = ScoutHelpers.formatEuro(animatedValue);
        return Text('$prefix$formatted', style: effectiveStyle);
      },
    );
  }
}

/// Linea tratteggiata stile ricevuta strappabile.
class DashedLine extends StatelessWidget {
  final Color color;
  final double strokeWidth;
  final double dashWidth;
  final double dashGap;

  const DashedLine({
    super.key,
    this.color = ScoutColors.dashedBorder,
    this.strokeWidth = 2,
    this.dashWidth = 7,
    this.dashGap = 5,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: strokeWidth,
      width: double.infinity,
      child: CustomPaint(
        painter: _DashedLinePainter(
          color: color,
          strokeWidth: strokeWidth,
          dashWidth: dashWidth,
          dashGap: dashGap,
        ),
      ),
    );
  }
}

class _DashedLinePainter extends CustomPainter {
  final Color color;
  final double strokeWidth;
  final double dashWidth;
  final double dashGap;

  const _DashedLinePainter({
    required this.color,
    required this.strokeWidth,
    required this.dashWidth,
    required this.dashGap,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    double startX = 0;
    final y = size.height / 2;
    while (startX < size.width) {
      final endX = (startX + dashWidth).clamp(0.0, size.width);
      canvas.drawLine(Offset(startX, y), Offset(endX, y), paint);
      startX += dashWidth + dashGap;
    }
  }

  @override
  bool shouldRepaint(covariant _DashedLinePainter oldDelegate) {
    return oldDelegate.color != color ||
        oldDelegate.strokeWidth != strokeWidth ||
        oldDelegate.dashWidth != dashWidth ||
        oldDelegate.dashGap != dashGap;
  }
}
