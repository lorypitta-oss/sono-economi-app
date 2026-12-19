import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../models/scout_transaction.dart';
import '../theme/scout_theme.dart';
import '../utils/scout_helpers.dart';
import 'scout_ui_kit.dart';

/// Divisore mensile disegnato come linguetta segnapagina da taccuino.
class MonthBookmarkTab extends StatelessWidget {
  final String monthKey;
  final int? count;
  final double? monthNet;
  final bool isFirst;

  const MonthBookmarkTab({
    super.key,
    required this.monthKey,
    this.count,
    this.monthNet,
    this.isFirst = false,
  });

  @override
  Widget build(BuildContext context) {
    final label = ScoutHelpers.formatMonthTab(monthKey);

    return Padding(
      padding: EdgeInsets.only(top: isFirst ? 2 : 14, bottom: 8),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
            decoration: BoxDecoration(
              color: ScoutColors.paperWarm,
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(6),
                bottomLeft: Radius.circular(6),
                topRight: Radius.circular(14),
                bottomRight: Radius.circular(14),
              ),
              border: Border.all(color: ScoutColors.ink, width: 1.8),
              boxShadow: const [
                BoxShadow(
                  color: ScoutColors.ink,
                  offset: Offset(0, 2),
                ),
              ],
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Foro/occhiello della linguetta
                Container(
                  width: 6,
                  height: 6,
                  decoration: BoxDecoration(
                    color: ScoutColors.paper,
                    shape: BoxShape.circle,
                    border: Border.all(color: ScoutColors.ink, width: 1.4),
                  ),
                ),
                const SizedBox(width: 7),
                Text(
                  label.toUpperCase(),
                  style: ScoutTheme.display(
                    size: 12,
                    weight: FontWeight.w700,
                    color: ScoutColors.ink,
                    letterSpacing: 0.6,
                  ),
                ),
                if (count != null) ...[
                  const SizedBox(width: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 5,
                      vertical: 1,
                    ),
                    decoration: BoxDecoration(
                      color: ScoutColors.card,
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(
                        color: ScoutColors.ink.withValues(alpha: 0.3),
                        width: 1,
                      ),
                    ),
                    child: Text(
                      '$count',
                      style: ScoutTheme.body(
                        size: 10,
                        weight: FontWeight.w800,
                        color: ScoutColors.inkSoft,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 8),
          const Expanded(
            child: DashedLine(
              color: ScoutColors.dashedBorder,
              strokeWidth: 1.8,
              dashWidth: 6,
              dashGap: 5,
            ),
          ),
          if (monthNet != null) ...[
            const SizedBox(width: 8),
            _MonthNetBadge(net: monthNet!),
          ],
        ],
      ),
    );
  }
}

class _MonthNetBadge extends StatelessWidget {
  final double net;
  const _MonthNetBadge({required this.net});

  @override
  Widget build(BuildContext context) {
    final isPositive = net > 0.004;
    final isNegative = net < -0.004;
    final bgColor = isPositive
        ? ScoutColors.incomeBg
        : (isNegative ? ScoutColors.expenseBg : ScoutColors.paperWarm);
    final fgColor = isPositive
        ? ScoutColors.incomeDark
        : (isNegative ? ScoutColors.expenseDark : ScoutColors.inkSoft);
    final prefix = isPositive ? '+' : '';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: fgColor.withValues(alpha: 0.4),
          width: 1.4,
        ),
      ),
      child: Text(
        '$prefix${ScoutHelpers.formatEuro(net)}',
        style: ScoutTheme.body(
          size: 11,
          weight: FontWeight.w800,
          color: fgColor,
        ),
      ),
    );
  }
}

/// Card movimento stile ricevuta fisica con swipe aptico e slittamento elastico allo scroll.
class ReceiptTxCard extends StatefulWidget {
  final ScoutTransaction tx;
  final bool canEdit;
  final VoidCallback? onTap;
  final ValueChanged<ScoutTransaction>? onEdit;
  final ValueChanged<ScoutTransaction>? onDelete;

  /// Impulso normalizzato (-1..1) legato alla velocità di scroll della lista.
  final ValueListenable<double>? scrollImpulse;

  /// Indice nella lista usato per dare una leggera variazione organica allo slittamento.
  final int index;

  /// Se true, stampa il timbro animato "REGISTRATO!" sopra la ricevuta.
  final bool showFreshStamp;

  const ReceiptTxCard({
    super.key,
    required this.tx,
    required this.canEdit,
    this.onTap,
    this.onEdit,
    this.onDelete,
    this.scrollImpulse,
    this.index = 0,
    this.showFreshStamp = false,
  });

  @override
  State<ReceiptTxCard> createState() => _ReceiptTxCardState();
}

class _ReceiptTxCardState extends State<ReceiptTxCard>
    with SingleTickerProviderStateMixin {
  static const double _triggerThreshold = 74.0;
  static const double _softLimit = 104.0;
  static const double _maxOffset = 128.0;

  late final AnimationController _snapController;
  Animation<double>? _snapAnimation;

  double _offsetX = 0.0;
  double _rawDrag = 0.0;
  bool _passedThreshold = false;
  bool _hovered = false;

  @override
  void initState() {
    super.initState();
    _snapController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 340),
    )..addListener(() {
        final anim = _snapAnimation;
        if (anim != null) {
          setState(() => _offsetX = anim.value);
        }
      });
  }

  @override
  void dispose() {
    _snapController.dispose();
    super.dispose();
  }

  double _applyElastic(double dx) {
    final abs = dx.abs();
    final elastic = abs <= _softLimit
        ? abs
        : _softLimit + (abs - _softLimit) * 0.25;
    return dx.sign * math.min(_maxOffset, elastic);
  }

  void _onDragStart(DragStartDetails details) {
    if (!widget.canEdit) return;
    _snapController.stop();
    _rawDrag = _offsetX;
    _passedThreshold = _offsetX.abs() >= _triggerThreshold;
  }

  void _onDragUpdate(DragUpdateDetails details) {
    if (!widget.canEdit) return;
    _rawDrag += details.delta.dx;
    final next = _applyElastic(_rawDrag);

    if (next.abs() >= _triggerThreshold && !_passedThreshold) {
      _passedThreshold = true;
      HapticFeedback.lightImpact();
    } else if (next.abs() < _triggerThreshold - 10 && _passedThreshold) {
      _passedThreshold = false;
      HapticFeedback.selectionClick();
    }

    setState(() => _offsetX = next);
  }

  void _onDragEnd([DragEndDetails? details]) {
    if (!widget.canEdit) return;
    final finalOffset = _offsetX;
    _rawDrag = 0;
    _passedThreshold = false;

    _snapAnimation = Tween<double>(begin: finalOffset, end: 0.0).animate(
      CurvedAnimation(
        parent: _snapController,
        curve: Curves.easeOutBack,
      ),
    );
    _snapController.forward(from: 0);

    if (finalOffset >= _triggerThreshold) {
      HapticFeedback.mediumImpact();
      widget.onEdit?.call(widget.tx);
    } else if (finalOffset <= -_triggerThreshold) {
      HapticFeedback.mediumImpact();
      widget.onDelete?.call(widget.tx);
    }
  }

  @override
  Widget build(BuildContext context) {
    final card = _buildInteractiveCard();
    final impulse = widget.scrollImpulse;
    if (impulse == null) return card;

    return ValueListenableBuilder<double>(
      valueListenable: impulse,
      builder: (context, velocity, child) {
        final direction = widget.index.isEven ? 1.0 : -1.0;
        final clamped = velocity.clamp(-1.0, 1.0);
        final shiftY = clamped * 4.5;
        final tilt = clamped * 0.011 * direction;

        return Transform(
          alignment: Alignment.center,
          transform: Matrix4.identity()
            ..translateByDouble(0.0, shiftY, 0.0, 1.0)
            ..rotateZ(tilt),
          child: child,
        );
      },
      child: card,
    );
  }

  Widget _buildInteractiveCard() {
    final tx = widget.tx;
    final isIncome = tx.isIncome;
    final accentColor = isIncome ? ScoutColors.income : ScoutColors.expense;
    final readyEdit = _offsetX >= _triggerThreshold;
    final readyDelete = _offsetX <= -_triggerThreshold;
    final showActionsBg = widget.canEdit && _offsetX.abs() > 0.5;

    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      cursor: widget.onTap != null
          ? SystemMouseCursors.click
          : (widget.canEdit
              ? SystemMouseCursors.grab
              : SystemMouseCursors.basic),
      child: Container(
        decoration: ScoutTheme.receiptDecoration(),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(14),
          child: Stack(
            children: [
              // SFONDO AZIONE SWIPE (Giallo Modifica / Terracotta Elimina)
              if (showActionsBg)
                Positioned.fill(
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 120),
                    color: _offsetX > 0 ? ScoutColors.gold : ScoutColors.expense,
                    padding: const EdgeInsets.symmetric(horizontal: 18),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        AnimatedScale(
                          scale: readyEdit ? 1.12 : 0.94,
                          duration: const Duration(milliseconds: 140),
                          child: AnimatedOpacity(
                            opacity: readyEdit ? 1.0 : 0.78,
                            duration: const Duration(milliseconds: 140),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  Icons.edit_rounded,
                                  size: 18,
                                  color: ScoutColors.ink,
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  'Modifica',
                                  style: ScoutTheme.display(
                                    size: 14,
                                    color: ScoutColors.ink,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        AnimatedScale(
                          scale: readyDelete ? 1.12 : 0.94,
                          duration: const Duration(milliseconds: 140),
                          child: AnimatedOpacity(
                            opacity: readyDelete ? 1.0 : 0.78,
                            duration: const Duration(milliseconds: 140),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  'Elimina',
                                  style: ScoutTheme.display(
                                    size: 14,
                                    color: ScoutColors.card,
                                  ),
                                ),
                                const SizedBox(width: 6),
                                const Icon(
                                  Icons.delete_outline_rounded,
                                  size: 18,
                                  color: ScoutColors.card,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

              // RICEVUTA FRONTALE SCORREVOLE
              GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: widget.onTap != null
                    ? () {
                        HapticFeedback.selectionClick();
                        widget.onTap!();
                      }
                    : null,
                onHorizontalDragStart: widget.canEdit ? _onDragStart : null,
                onHorizontalDragUpdate: widget.canEdit ? _onDragUpdate : null,
                onHorizontalDragEnd: widget.canEdit ? _onDragEnd : null,
                onHorizontalDragCancel:
                    widget.canEdit ? () => _onDragEnd() : null,
                child: Transform.translate(
                  offset: Offset(_offsetX, 0),
                  child: Container(
                    color: ScoutColors.card,
                    child: Stack(
                      children: [
                        // Segnalibro colorato + perforazione verticale stile tagliando
                        Positioned(
                          left: 12,
                          top: 12,
                          bottom: 12,
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Container(
                                width: 6,
                                decoration: BoxDecoration(
                                  color: accentColor,
                                  borderRadius: BorderRadius.circular(999),
                                ),
                              ),
                              const SizedBox(width: 8),
                              const _VerticalPerforation(),
                            ],
                          ),
                        ),

                        Padding(
                          padding: const EdgeInsets.fromLTRB(38, 12, 14, 12),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // Categoria, data e nota a matita
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  '${ScoutHelpers.emojiForCategory(tx.category, isIncome: isIncome)} ${tx.category}',
                                  style: ScoutTheme.display(
                                    size: 16,
                                    weight: FontWeight.w700,
                                    color: ScoutColors.ink,
                                    height: 1.2,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  ScoutHelpers.formatDateShort(tx.date),
                                  style: ScoutTheme.body(
                                    size: 12,
                                    weight: FontWeight.w700,
                                    color: ScoutColors.inkSoft,
                                  ),
                                ),
                                if (tx.note.trim().isNotEmpty) ...[
                                  const SizedBox(height: 6),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 4,
                                    ),
                                    decoration: BoxDecoration(
                                      color: ScoutColors.paper.withValues(
                                        alpha: 0.78,
                                      ),
                                      borderRadius: BorderRadius.circular(8),
                                      border: Border.all(
                                        color: ScoutColors.dashedBorder,
                                        width: 1,
                                      ),
                                    ),
                                    child: Text(
                                      tx.note.trim(),
                                      style: ScoutTheme.body(
                                        size: 12,
                                        weight: FontWeight.w600,
                                        color: const Color(0xFF463D33),
                                        height: 1.25,
                                      ),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                          const SizedBox(width: 10),

                          // Importo + comodi micro-tasti su PC in hover
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                '${isIncome ? '+' : '-'}${ScoutHelpers.formatEuro(tx.amount)}',
                                style: ScoutTheme.display(
                                  size: 16,
                                  weight: FontWeight.w700,
                                  color: accentColor,
                                ),
                              ),
                              if (widget.canEdit)
                                AnimatedOpacity(
                                  opacity: _hovered ? 1.0 : 0.0,
                                  duration: const Duration(milliseconds: 140),
                                  child: IgnorePointer(
                                    ignoring: !_hovered,
                                    child: Padding(
                                      padding: const EdgeInsets.only(top: 6),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          _MiniReceiptAction(
                                            icon: Icons.edit_rounded,
                                            bgColor: ScoutColors.goldBg,
                                            iconColor: ScoutColors.ink,
                                            tooltip: 'Modifica',
                                            onTap: () =>
                                                widget.onEdit?.call(tx),
                                          ),
                                          const SizedBox(width: 5),
                                          _MiniReceiptAction(
                                            icon: Icons.delete_outline_rounded,
                                            bgColor: ScoutColors.expenseBg,
                                            iconColor: ScoutColors.expenseDark,
                                            tooltip: 'Elimina',
                                            onTap: () =>
                                                widget.onDelete?.call(tx),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
              if (widget.showFreshStamp)
                Positioned.fill(
                  child: _RegisteredInkStamp(accentColor: accentColor),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RegisteredInkStamp extends StatefulWidget {
  final Color accentColor;
  const _RegisteredInkStamp({required this.accentColor});

  @override
  State<_RegisteredInkStamp> createState() => _RegisteredInkStampState();
}

class _RegisteredInkStampState extends State<_RegisteredInkStamp>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2400),
    )..forward();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: AnimatedBuilder(
        animation: _ctrl,
        builder: (context, child) {
          final t = _ctrl.value;
          double scale = 1.0;
          double opacity = 1.0;

          if (t < 0.14) {
            final p = Curves.easeOut.transform(t / 0.14);
            scale = 2.0 - 1.06 * p;
            opacity = p;
          } else if (t < 0.22) {
            final p = (t - 0.14) / 0.08;
            scale = 0.94 + 0.06 * p;
          } else if (t > 0.72) {
            opacity = (1.0 - (t - 0.72) / 0.28).clamp(0.0, 1.0);
          }

          return Opacity(
            opacity: opacity,
            child: Center(
              child: Transform.rotate(
                angle: -0.14,
                child: Transform.scale(
                  scale: scale,
                  child: child,
                ),
              ),
            ),
          );
        },
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
          decoration: BoxDecoration(
            color: ScoutColors.card.withValues(alpha: 0.92),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: widget.accentColor, width: 2.5),
          ),
          child: Text(
            'REGISTRATO!',
            style: ScoutTheme.display(
              size: 15,
              weight: FontWeight.w700,
              color: widget.accentColor,
              letterSpacing: 1.4,
            ),
          ),
        ),
      ),
    );
  }
}

class _VerticalPerforation extends StatelessWidget {

  const _VerticalPerforation();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 2,
      child: CustomPaint(
        painter: _VerticalPerforationPainter(),
      ),
    );
  }
}

class _VerticalPerforationPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = ScoutColors.dashedBorder
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round;

    double y = 2;
    while (y < size.height - 2) {
      final endY = math.min(y + 4, size.height - 2);
      canvas.drawLine(Offset(1, y), Offset(1, endY), paint);
      y += 8;
    }
  }

  @override
  bool shouldRepaint(covariant _VerticalPerforationPainter oldDelegate) =>
      false;
}

class _MiniReceiptAction extends StatelessWidget {
  final IconData icon;
  final Color bgColor;
  final Color iconColor;
  final String tooltip;
  final VoidCallback onTap;

  const _MiniReceiptAction({
    required this.icon,
    required this.bgColor,
    required this.iconColor,
    required this.tooltip,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        child: GestureDetector(
          onTap: () {
            HapticFeedback.lightImpact();
            onTap();
          },
          child: Container(
            width: 26,
            height: 26,
            decoration: BoxDecoration(
              color: bgColor,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: ScoutColors.ink, width: 1.4),
            ),
            child: Icon(icon, size: 14, color: iconColor),
          ),
        ),
      ),
    );
  }
}
