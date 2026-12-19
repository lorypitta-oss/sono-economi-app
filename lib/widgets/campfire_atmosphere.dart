import 'dart:math' as math;

import 'package:flutter/scheduler.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/scout_theme.dart';

class CampfireAtmosphere extends StatefulWidget {
  final double balance;

  const CampfireAtmosphere({
    super.key,
    required this.balance,
  });

  @override
  State<CampfireAtmosphere> createState() => _CampfireAtmosphereState();
}

class _CampfireAtmosphereState extends State<CampfireAtmosphere>
    with SingleTickerProviderStateMixin {
  final math.Random _rng = math.Random();
  final ValueNotifier<int> _frameTick = ValueNotifier<int>(0);
  final List<_AtmosphereParticle> _particles = [];

  late final Ticker _ticker;
  Duration _lastElapsed = Duration.zero;
  double _elapsedSeconds = 0;
  Size _area = Size.zero;

  bool get _isDry => widget.balance <= 0;

  @override
  void initState() {
    super.initState();
    _ticker = createTicker(_onTick)..start();
  }

  @override
  void didUpdateWidget(covariant CampfireAtmosphere oldWidget) {
    super.didUpdateWidget(oldWidget);
    final wasDry = oldWidget.balance <= 0;
    if (wasDry != _isDry && _area.width > 0 && _area.height > 0) {
      _seedParticles(_area);
    }
  }

  @override
  void dispose() {
    _ticker.dispose();
    _frameTick.dispose();
    super.dispose();
  }

  void _ensureSeeded(Size size) {
    if (size.width <= 0 || size.height <= 0) return;
    final resizedSignificantly =
        (_area.width - size.width).abs() > 24 ||
        (_area.height - size.height).abs() > 24;
    _area = size;
    if (_particles.isEmpty || resizedSignificantly) {
      _seedParticles(size);
    }
  }

  void _seedParticles(Size size) {
    final count = _isDry ? 12 : 16;
    _particles
      ..clear()
      ..addAll(
        List.generate(
          count,
          (_) => _spawnParticle(size, randomY: true),
        ),
      );
  }

  _AtmosphereParticle _spawnParticle(Size size, {required bool randomY}) {
    if (_isDry) {
      const leafPalette = [
        Color(0xFFC87D4B),
        Color(0xFFB86B3A),
        Color(0xFFD9A05B),
      ];
      return _AtmosphereParticle(
        baseX: _rng.nextDouble() * size.width,
        y: randomY
            ? _rng.nextDouble() * size.height
            : -18 - _rng.nextDouble() * 44,
        vy: 15 + _rng.nextDouble() * 18,
        swayAmp: 12 + _rng.nextDouble() * 20,
        swaySpeed: 0.9 + _rng.nextDouble() * 1.0,
        phase: _rng.nextDouble() * math.pi * 2,
        size: 6.0 + _rng.nextDouble() * 4.5,
        rotation: _rng.nextDouble() * math.pi * 2,
        rotationSpeed: (_rng.nextDouble() - 0.5) * 1.5,
        color: leafPalette[_rng.nextInt(leafPalette.length)],
        alpha: 0.34 + _rng.nextDouble() * 0.24,
      );
    }

    return _AtmosphereParticle(
      baseX: _rng.nextDouble() * size.width,
      y: randomY
          ? _rng.nextDouble() * size.height
          : size.height + 12 + _rng.nextDouble() * 42,
      vy: -(12 + _rng.nextDouble() * 18),
      swayAmp: 10 + _rng.nextDouble() * 18,
      swaySpeed: 0.7 + _rng.nextDouble() * 1.0,
      phase: _rng.nextDouble() * math.pi * 2,
      size: 2.4 + _rng.nextDouble() * 2.5,
      rotation: 0,
      rotationSpeed: 0,
      color: _rng.nextDouble() > 0.32 ? ScoutColors.gold : ScoutColors.expense,
      alpha: 0.34 + _rng.nextDouble() * 0.30,
    );
  }

  void _onTick(Duration elapsed) {
    final dtRaw = (elapsed - _lastElapsed).inMicroseconds / 1000000.0;
    _lastElapsed = elapsed;
    if (_area.width <= 0 || _area.height <= 0 || _particles.isEmpty) return;

    final dt = dtRaw.clamp(0.0, 0.05);
    _elapsedSeconds += dt;

    for (int i = 0; i < _particles.length; i++) {
      final p = _particles[i];
      p.y += p.vy * dt;

      if (_isDry) {
        p.rotation += p.rotationSpeed * dt;
        if (p.y > _area.height + 24) {
          _particles[i] = _spawnParticle(_area, randomY: false);
        }
      } else {
        if (p.y < -24) {
          _particles[i] = _spawnParticle(_area, randomY: false);
        }
      }
    }

    _frameTick.value++;
  }

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) {
      return const SizedBox.shrink();
    }

    return IgnorePointer(
      child: LayoutBuilder(
        builder: (context, constraints) {
          final size = Size(constraints.maxWidth, constraints.maxHeight);
          _ensureSeeded(size);
          return RepaintBoundary(
            child: CustomPaint(
              size: size,
              painter: _AtmospherePainter(
                particles: _particles,
                isDry: _isDry,
                getTime: () => _elapsedSeconds,
                repaint: _frameTick,
              ),
            ),
          );
        },
      ),
    );
  }
}

class _AtmosphereParticle {
  double baseX;
  double y;
  double vy;
  double swayAmp;
  double swaySpeed;
  double phase;
  double size;
  double rotation;
  double rotationSpeed;
  Color color;
  double alpha;

  _AtmosphereParticle({
    required this.baseX,
    required this.y,
    required this.vy,
    required this.swayAmp,
    required this.swaySpeed,
    required this.phase,
    required this.size,
    required this.rotation,
    required this.rotationSpeed,
    required this.color,
    required this.alpha,
  });
}

class _AtmospherePainter extends CustomPainter {
  final List<_AtmosphereParticle> particles;
  final bool isDry;
  final double Function() getTime;

  _AtmospherePainter({
    required this.particles,
    required this.isDry,
    required this.getTime,
    required Listenable repaint,
  }) : super(repaint: repaint);

  @override
  void paint(Canvas canvas, Size size) {
    final t = getTime();
    final fillPaint = Paint()..style = PaintingStyle.fill;
    final strokePaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.9
      ..color = ScoutColors.inkMuted;

    for (final p in particles) {
      final drawX = p.baseX + math.sin(t * p.swaySpeed + p.phase) * p.swayAmp;

      if (isDry) {
        canvas.save();
        canvas.translate(drawX, p.y);
        canvas.rotate(p.rotation);

        // Foglia appuntita stile taccuino con venatura centrale
        final w = p.size;
        final h = p.size * 0.56;
        final leaf = Path()
          ..moveTo(-w, 0)
          ..quadraticBezierTo(0, -h * 1.4, w, 0)
          ..quadraticBezierTo(0, h * 1.4, -w, 0)
          ..close();

        fillPaint.color = p.color.withValues(alpha: p.alpha);
        strokePaint.color = ScoutColors.inkMuted.withValues(alpha: p.alpha * 1.1);
        canvas.drawPath(leaf, fillPaint);
        canvas.drawPath(leaf, strokePaint);
        canvas.drawLine(Offset(-w * 0.72, 0), Offset(w * 0.72, 0), strokePaint);
        canvas.restore();
      } else {
        final pulse = 0.65 + 0.35 * math.sin(t * 2.4 + p.phase);

        // Alone morbido
        fillPaint.color = p.color.withValues(alpha: (p.alpha * 0.35 * pulse).clamp(0.0, 1.0));
        canvas.drawCircle(Offset(drawX, p.y), p.size * 3.0, fillPaint);

        // Corpo scintilla
        fillPaint.color = p.color.withValues(alpha: (p.alpha * pulse).clamp(0.0, 1.0));
        canvas.drawCircle(Offset(drawX, p.y), p.size * 1.8, fillPaint);

        // Nucleo caldo
        fillPaint.color = const Color(0xFFFFF9DF).withValues(
          alpha: (p.alpha * 1.4 * pulse).clamp(0.0, 0.88),
        );
        canvas.drawCircle(Offset(drawX, p.y), p.size * 0.8, fillPaint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _AtmospherePainter oldDelegate) {
    return oldDelegate.isDry != isDry;
  }
}
