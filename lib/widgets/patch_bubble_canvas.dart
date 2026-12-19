import 'dart:math' as math;

import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/scout_theme.dart';
import '../utils/scout_helpers.dart';

class CategoryStat {
  final String category;
  final double total;
  final int count;

  const CategoryStat({
    required this.category,
    required this.total,
    required this.count,
  });
}

typedef CategorySelectCallback = void Function(String category, String txType);

class PatchBubbleCanvas extends StatefulWidget {
  final List<CategoryStat> items;
  final double total;
  final String txType; // 'entrata' | 'uscita'
  final CategorySelectCallback? onSelectCategory;

  const PatchBubbleCanvas({
    super.key,
    required this.items,
    required this.total,
    required this.txType,
    this.onSelectCategory,
  });

  @override
  State<PatchBubbleCanvas> createState() => _PatchBubbleCanvasState();
}

class _PatchBubbleCanvasState extends State<PatchBubbleCanvas>
    with SingleTickerProviderStateMixin {
  final math.Random _rng = math.Random();
  final ValueNotifier<int> _frameTick = ValueNotifier<int>(0);
  final List<_PatchNode> _nodes = [];

  late final Ticker _ticker;
  Duration _lastElapsed = Duration.zero;
  double _elapsedSeconds = 0;
  double _lastBumpHaptic = -1;

  Size _area = const Size(320, 255);
  _PatchNode? _dragNode;
  Offset _dragStart = Offset.zero;
  Offset _dragCurrent = Offset.zero;
  bool _dragMoved = false;
  bool _hoveringPatch = false;

  bool get _isIncome => widget.txType == 'entrata';

  double get _canvasHeight {
    if (widget.items.length <= 2) return 198;
    if (widget.items.length <= 5) return 258;
    return 298;
  }

  @override
  void initState() {
    super.initState();
    _rebuildNodes(_area);
    _ticker = createTicker(_onTick)..start();
  }

  @override
  void didUpdateWidget(covariant PatchBubbleCanvas oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_shouldRebuildNodes(oldWidget)) {
      _dragNode = null;
      _rebuildNodes(_area);
    }
  }

  @override
  void dispose() {
    _ticker.dispose();
    _frameTick.dispose();
    _disposeNodePainters();
    super.dispose();
  }

  bool _shouldRebuildNodes(PatchBubbleCanvas old) {
    if (old.txType != widget.txType ||
        old.total != widget.total ||
        old.items.length != widget.items.length) {
      return true;
    }
    for (int i = 0; i < widget.items.length; i++) {
      final a = old.items[i];
      final b = widget.items[i];
      if (a.category != b.category || a.total != b.total || a.count != b.count) {
        return true;
      }
    }
    return false;
  }

  void _disposeNodePainters() {
    for (final n in _nodes) {
      n.dispose();
    }
  }

  String _formatCompactEuro(double amount) {
    final hasCents = (amount % 1).abs() > 0.005;
    if (hasCents) {
      return ScoutHelpers.formatEuro(amount);
    }
    final whole = amount.round().toString();
    final withDots = whole.replaceAllMapped(
      RegExp(r'(\d)(?=(\d{3})+(?!\d))'),
      (m) => '${m[1]}.',
    );
    return '$withDots €';
  }

  void _rebuildNodes(Size size) {
    _disposeNodePainters();
    _nodes.clear();
    if (widget.items.isEmpty) return;

    double maxVal = 1;
    for (final item in widget.items) {
      if (item.total > maxVal) maxVal = item.total;
    }

    final count = widget.items.length;
    final densityScale = count > 6 ? 0.84 : (count > 4 ? 0.92 : 1.0);
    final minR = 34.0 * densityScale;
    final maxR = 58.0 * densityScale;

    const incomeFills = [
      ScoutColors.incomeBg,
      Color(0xFFEEF8F2),
      ScoutColors.goldBg,
    ];
    const expenseFills = [
      ScoutColors.expenseBg,
      Color(0xFFFFF1EB),
      ScoutColors.goldBg,
    ];

    final fills = _isIncome ? incomeFills : expenseFills;
    final amountColor =
        _isIncome ? ScoutColors.incomeDark : ScoutColors.expenseDark;
    final spread = math.min(size.width, _canvasHeight) * 0.24;

    for (int i = 0; i < count; i++) {
      final item = widget.items[i];
      final ratio = math.sqrt(item.total / maxVal);
      final r = minR + ratio * (maxR - minR);
      final angle = (math.pi * 2 * i) / math.max(count, 1) + 0.4;
      final pct = widget.total > 0
          ? ((item.total / widget.total) * 100).round()
          : 0;
      final emoji = ScoutHelpers.emojiForCategory(
        item.category,
        isIncome: _isIncome,
      );

      final emojiPainter = TextPainter(
        text: TextSpan(
          text: emoji,
          style: TextStyle(fontSize: r * 0.42, height: 1.0),
        ),
        textDirection: TextDirection.ltr,
      )..layout();

      final labelSize = (r * 0.22).clamp(9.5, 12.5);
      final labelPainter = TextPainter(
        text: TextSpan(
          text: item.category,
          style: ScoutTheme.display(
            size: labelSize,
            weight: FontWeight.w700,
            color: ScoutColors.ink,
          ),
        ),
        textAlign: TextAlign.center,
        maxLines: 1,
        ellipsis: '…',
        textDirection: TextDirection.ltr,
      )..layout(maxWidth: r * 1.54);

      final amtSize = (r * 0.22).clamp(9.8, 12.6);
      final amountPainter = TextPainter(
        text: TextSpan(
          text: _formatCompactEuro(item.total),
          style: ScoutTheme.body(
            size: amtSize,
            weight: FontWeight.w800,
            color: amountColor,
          ),
        ),
        textAlign: TextAlign.center,
        maxLines: 1,
        textDirection: TextDirection.ltr,
      )..layout(maxWidth: r * 1.56);

      TextPainter? pctPainter;
      if (r >= 44) {
        pctPainter = TextPainter(
          text: TextSpan(
            text: '$pct%',
            style: ScoutTheme.body(
              size: 9.5,
              weight: FontWeight.w800,
              color: ScoutColors.inkSoft,
            ),
          ),
          textAlign: TextAlign.center,
          maxLines: 1,
          textDirection: TextDirection.ltr,
        )..layout();
      }

      _nodes.add(
        _PatchNode(
          category: item.category,
          r: r,
          x: size.width / 2 + math.cos(angle) * spread,
          y: _canvasHeight / 2 + math.sin(angle) * (spread * 0.7),
          vx: (_rng.nextDouble() - 0.5) * 40,
          vy: (_rng.nextDouble() - 0.5) * 40,
          fill: fills[i % fills.length],
          emojiPainter: emojiPainter,
          labelPainter: labelPainter,
          amountPainter: amountPainter,
          pctPainter: pctPainter,
        ),
      );
    }
  }

  _PatchNode? _findHit(Offset pos) {
    for (int i = _nodes.length - 1; i >= 0; i--) {
      final n = _nodes[i];
      final dx = pos.dx - n.x;
      final dy = pos.dy - n.y;
      if (math.sqrt(dx * dx + dy * dy) <= n.r + 4) {
        return n;
      }
    }
    return null;
  }

  void _onPanDown(DragDownDetails details) {
    final hit = _findHit(details.localPosition);
    if (hit == null) return;
    HapticFeedback.selectionClick();
    _dragNode = hit;
    _dragStart = details.localPosition;
    _dragCurrent = details.localPosition;
    _dragMoved = false;
  }

  void _onPanUpdate(DragUpdateDetails details) {
    final active = _dragNode;
    if (active == null) return;
    _dragCurrent = details.localPosition;
    if ((_dragCurrent - _dragStart).distance > 7) {
      _dragMoved = true;
    }
  }

  void _finishDrag({bool allowTap = true}) {
    final active = _dragNode;
    if (active == null) return;
    final tapped = allowTap && !_dragMoved ? active : null;
    _dragNode = null;
    _dragMoved = false;

    if (tapped != null) {
      HapticFeedback.lightImpact();
      widget.onSelectCategory?.call(tapped.category, widget.txType);
    }
  }

  void _onTick(Duration elapsed) {
    final dtRaw = (elapsed - _lastElapsed).inMicroseconds / 1000000.0;
    _lastElapsed = elapsed;
    final dt = dtRaw.clamp(0.0, 0.032);
    _elapsedSeconds += dt;

    final w = _area.width;
    final h = _canvasHeight;
    if (w <= 0 || h <= 0 || _nodes.isEmpty) return;

    final damping = math.pow(0.88, dt * 60).toDouble();

    // Attrazione verso il centro + inseguimento del dito
    for (final n in _nodes) {
      n.scale += (1.0 - n.scale) * math.min(1.0, dt * 11.0);

      if (identical(_dragNode, n)) {
        final tx = _dragCurrent.dx.clamp(n.r + 8, math.max(n.r + 8, w - n.r - 8));
        final ty = _dragCurrent.dy.clamp(n.r + 8, math.max(n.r + 8, h - n.r - 8));
        n.vx = (tx - n.x) * 14.5;
        n.vy = (ty - n.y) * 14.5;
      } else {
        final dx = w / 2 - n.x;
        final dy = h / 2 - n.y;
        n.vx += dx * 2.2 * dt;
        n.vy += dy * 3.1 * dt;
        n.vx *= damping;
        n.vy *= damping;
      }

      n.x += n.vx * dt;
      n.y += n.vy * dt;

      // Micro-inclinazione organica in base alla velocità orizzontale
      final targetTilt = (n.vx * 0.0007).clamp(-0.18, 0.18);
      n.tilt += (targetTilt - n.tilt) * math.min(1.0, dt * 8.0);

      // Margini del fazzoletto
      const pad = 8.0;
      if (n.x - n.r < pad) {
        n.x = pad + n.r;
        n.vx = n.vx.abs() * 0.45;
      } else if (n.x + n.r > w - pad) {
        n.x = w - pad - n.r;
        n.vx = -n.vx.abs() * 0.45;
      }
      if (n.y - n.r < pad) {
        n.y = pad + n.r;
        n.vy = n.vy.abs() * 0.45;
      } else if (n.y + n.r > h - pad - 3) {
        n.y = h - pad - 3 - n.r;
        n.vy = -n.vy.abs() * 0.45;
      }
    }

    // Collisioni elastiche tra toppe + micro-aptica sugli urti durante il drag
    for (int pass = 0; pass < 3; pass++) {
      for (int i = 0; i < _nodes.length; i++) {
        for (int j = i + 1; j < _nodes.length; j++) {
          final a = _nodes[i];
          final b = _nodes[j];
          final dx = b.x - a.x;
          final dy = b.y - a.y;
          final dist = math.max(0.001, math.sqrt(dx * dx + dy * dy));
          final minDist = a.r + b.r + 5;

          if (dist < minDist) {
            final overlap = (minDist - dist) * 0.5;
            final nx = dx / dist;
            final ny = dy / dist;
            final aFixed = identical(_dragNode, a);
            final bFixed = identical(_dragNode, b);

            if (!aFixed) {
              a.x -= nx * overlap * (bFixed ? 2.0 : 1.0);
              a.y -= ny * overlap * (bFixed ? 2.0 : 1.0);
            }
            if (!bFixed) {
              b.x += nx * overlap * (aFixed ? 2.0 : 1.0);
              b.y += ny * overlap * (aFixed ? 2.0 : 1.0);
            }

            final rvx = b.vx - a.vx;
            final rvy = b.vy - a.vy;
            final sep = rvx * nx + rvy * ny;
            if (sep < 0) {
              if (pass == 0 &&
                  (aFixed || bFixed) &&
                  sep.abs() > 70 &&
                  (_elapsedSeconds - _lastBumpHaptic) > 0.14) {
                _lastBumpHaptic = _elapsedSeconds;
                HapticFeedback.selectionClick();
              }

              final imp = -0.55 * sep;
              if (!aFixed) {
                a.vx -= imp * nx;
                a.vy -= imp * ny;
              }
              if (!bFixed) {
                b.vx += imp * nx;
                b.vy += imp * ny;
              }
            }
          }
        }
      }
    }

    _frameTick.value++;
  }

  @override
  Widget build(BuildContext context) {
    final stitchColor = _isIncome ? ScoutColors.income : ScoutColors.expense;

    return Column(
      children: [
        MouseRegion(
          cursor: _dragNode != null
              ? SystemMouseCursors.grabbing
              : (_hoveringPatch
                  ? SystemMouseCursors.grab
                  : SystemMouseCursors.basic),
          onHover: (event) {
            final over = _findHit(event.localPosition) != null;
            if (over != _hoveringPatch) {
              setState(() => _hoveringPatch = over);
            }
          },
          onExit: (_) {
            if (_hoveringPatch) setState(() => _hoveringPatch = false);
          },
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onPanDown: _onPanDown,
            onPanUpdate: _onPanUpdate,
            onPanEnd: (_) => _finishDrag(allowTap: true),
            onPanCancel: () => _finishDrag(allowTap: true),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final nextWidth = constraints.maxWidth.clamp(200.0, 900.0);
                if ((_area.width - nextWidth).abs() > 2) {
                  _area = Size(nextWidth, _canvasHeight);
                }
                return ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: SizedBox(
                    width: double.infinity,
                    height: _canvasHeight,
                    child: RepaintBoundary(
                      child: CustomPaint(
                        painter: _ScoutFabricPatchesPainter(
                          nodes: _nodes,
                          getDragged: () => _dragNode,
                          stitchColor: stitchColor,
                          isIncome: _isIncome,
                          repaint: _frameTick,
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          'Trascina le toppe sul fazzoletto o toccane una per aprire i movimenti',
          textAlign: TextAlign.center,
          style: ScoutTheme.body(
            size: 11,
            weight: FontWeight.w700,
            color: ScoutColors.inkHint,
          ),
        ),
      ],
    );
  }
}

class _PatchNode {
  final String category;
  final double r;
  double x;
  double y;
  double vx;
  double vy;
  double tilt = 0;
  double scale = 0.25;
  final Color fill;
  final TextPainter emojiPainter;
  final TextPainter labelPainter;
  final TextPainter amountPainter;
  final TextPainter? pctPainter;

  _PatchNode({
    required this.category,
    required this.r,
    required this.x,
    required this.y,
    required this.vx,
    required this.vy,
    required this.fill,
    required this.emojiPainter,
    required this.labelPainter,
    required this.amountPainter,
    this.pctPainter,
  });

  void dispose() {
    emojiPainter.dispose();
    labelPainter.dispose();
    amountPainter.dispose();
    pctPainter?.dispose();
  }
}

class _ScoutFabricPatchesPainter extends CustomPainter {
  final List<_PatchNode> nodes;
  final _PatchNode? Function() getDragged;
  final Color stitchColor;
  final bool isIncome;

  _ScoutFabricPatchesPainter({
    required this.nodes,
    required this.getDragged,
    required this.stitchColor,
    required this.isIncome,
    required Listenable repaint,
  }) : super(repaint: repaint);

  @override
  void paint(Canvas canvas, Size size) {
    _drawScoutFabric(canvas, size);

    final dragged = getDragged();
    for (final n in nodes) {
      if (!identical(n, dragged)) {
        _drawPatch(canvas, n, isDragged: false);
      }
    }
    if (dragged != null) {
      _drawPatch(canvas, dragged, isDragged: true);
    }
  }

  /// Disegna lo sfondo a trama stoffa twill scout + cucitura lungo il bordo.
  void _drawScoutFabric(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final bgColor = isIncome
        ? const Color(0xFFF1EDE2)
        : const Color(0xFFF5ECE3);
    canvas.drawRect(rect, Paint()..color = bgColor);

    // Trama obliqua fine stile cotone/fazzolettone
    final weavePaint = Paint()
      ..color = stitchColor.withValues(alpha: 0.055)
      ..strokeWidth = 1.0;

    const spacing = 10.0;
    for (double x = -size.height; x < size.width + size.height; x += spacing) {
      canvas.drawLine(
        Offset(x, 0),
        Offset(x + size.height, size.height),
        weavePaint,
      );
    }

    final crossPaint = Paint()
      ..color = ScoutColors.ink.withValues(alpha: 0.035)
      ..strokeWidth = 1.0;
    for (double x = -size.height; x < size.width + size.height; x += spacing * 2) {
      canvas.drawLine(
        Offset(x + size.height, 0),
        Offset(x, size.height),
        crossPaint,
      );
    }

    // Leggera vignettatura interna per dare profondità al tessuto
    final borderRRect = RRect.fromRectAndRadius(
      rect.deflate(1),
      const Radius.circular(15),
    );
    canvas.drawRRect(
      borderRRect,
      Paint()
        ..color = ScoutColors.dashedBorder
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );

    // Cucitura perimetrale interna
    _drawDashedRRect(
      canvas,
      rect.deflate(6),
      11,
      Paint()
        ..color = stitchColor.withValues(alpha: 0.34)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.3
        ..strokeCap = StrokeCap.round,
    );
  }

  void _drawDashedRRect(Canvas canvas, Rect rect, double radius, Paint paint) {
    final path = Path()
      ..addRRect(RRect.fromRectAndRadius(rect, Radius.circular(radius)));
    for (final metric in path.computeMetrics()) {
      double dist = 0;
      const dash = 6.0;
      const gap = 5.0;
      while (dist < metric.length) {
        final next = math.min(dist + dash, metric.length);
        canvas.drawPath(metric.extractPath(dist, next), paint);
        dist += dash + gap;
      }
    }
  }

  void _drawPatch(Canvas canvas, _PatchNode n, {required bool isDragged}) {
    canvas.save();
    canvas.translate(n.x, n.y);
    final s = n.scale * (isDragged ? 1.06 : 1.0);
    canvas.scale(s, s);
    canvas.rotate(n.tilt);

    // Ombra netta fumetto
    canvas.drawCircle(
      Offset(0, isDragged ? 6 : 3.5),
      n.r,
      Paint()..color = ScoutColors.ink,
    );

    // Disco stoffa della toppa
    canvas.drawCircle(
      Offset.zero,
      n.r,
      Paint()..color = n.fill,
    );
    canvas.drawCircle(
      Offset.zero,
      n.r,
      Paint()
        ..color = ScoutColors.ink
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.2,
    );

    // Cucitura circolare tratteggiata interna
    final innerR = math.max(8.0, n.r - 5.5);
    final stitchPaint = Paint()
      ..color = stitchColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5
      ..strokeCap = StrokeCap.round;

    final circumference = 2 * math.pi * innerR;
    final stitchCount = math.max(12, (circumference / 8.5).round());
    final step = (2 * math.pi) / stitchCount;
    final arcLen = step * 0.52;
    final innerRect = Rect.fromCircle(center: Offset.zero, radius: innerR);

    for (int i = 0; i < stitchCount; i++) {
      canvas.drawArc(innerRect, i * step, arcLen, false, stitchPaint);
    }

    // Emoji
    n.emojiPainter.paint(
      canvas,
      Offset(
        -n.emojiPainter.width / 2,
        -n.r * 0.34 - n.emojiPainter.height / 2,
      ),
    );

    // Nome categoria
    n.labelPainter.paint(
      canvas,
      Offset(
        -n.labelPainter.width / 2,
        n.r * 0.08 - n.labelPainter.height / 2,
      ),
    );

    // Importo
    n.amountPainter.paint(
      canvas,
      Offset(
        -n.amountPainter.width / 2,
        n.r * 0.38 - n.amountPainter.height / 2,
      ),
    );

    // Percentuale sulle toppe grandi
    final pct = n.pctPainter;
    if (pct != null) {
      pct.paint(
        canvas,
        Offset(
          -pct.width / 2,
          n.r * 0.65 - pct.height / 2,
        ),
      );
    }

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _ScoutFabricPatchesPainter oldDelegate) {
    return oldDelegate.isIncome != isIncome ||
        oldDelegate.stitchColor != stitchColor;
  }
}
