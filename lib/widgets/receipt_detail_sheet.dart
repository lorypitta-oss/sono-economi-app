import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../models/scout_transaction.dart';
import '../theme/scout_theme.dart';
import '../utils/scout_helpers.dart';
import 'scout_ui_kit.dart';

Future<void> showReceiptDetailSheet({
  required BuildContext context,
  required ScoutTransaction tx,
  required bool canEdit,
  VoidCallback? onEdit,
  VoidCallback? onDelete,
  ValueChanged<String>? onShowMessage,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    barrierColor: ScoutColors.ink.withValues(alpha: 0.58),
    builder: (ctx) => _ReceiptDetailSheet(
      tx: tx,
      canEdit: canEdit,
      onEdit: onEdit,
      onDelete: onDelete,
      onShowMessage: onShowMessage,
    ),
  );
}

class _ReceiptDetailSheet extends StatelessWidget {
  final ScoutTransaction tx;
  final bool canEdit;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;
  final ValueChanged<String>? onShowMessage;

  const _ReceiptDetailSheet({
    required this.tx,
    required this.canEdit,
    this.onEdit,
    this.onDelete,
    this.onShowMessage,
  });

  String _formatCreatedAt(DateTime dt) {
    final d = dt.day.toString().padLeft(2, '0');
    final m = dt.month.toString().padLeft(2, '0');
    final h = dt.hour.toString().padLeft(2, '0');
    final min = dt.minute.toString().padLeft(2, '0');
    return '$d/$m/${dt.year} alle $h:$min';
  }

  Future<void> _copySingleReceipt(BuildContext context) async {
    final isIncome = tx.isIncome;
    final sign = isIncome ? '+' : '-';
    final emoji = ScoutHelpers.emojiForCategory(tx.category, isIncome: isIncome);
    final year = tx.scoutYear.isNotEmpty
        ? tx.scoutYear
        : ScoutHelpers.scoutYearFromIso(tx.date);

    final lines = <String>[
      '🧾 *Ricevuta cassa scout* ($year)',
      '$emoji *${tx.category}*: $sign${ScoutHelpers.formatEuro(tx.amount)}',
      '📅 Data: ${ScoutHelpers.formatDateShort(tx.date)}',
      if (tx.note.trim().isNotEmpty) '📝 Note: ${tx.note.trim()}',
    ];

    await Clipboard.setData(ClipboardData(text: lines.join('\n')));
    HapticFeedback.mediumImpact();
    onShowMessage?.call('Ricevuta copiata negli appunti!');
  }

  @override
  Widget build(BuildContext context) {
    final isIncome = tx.isIncome;
    final accentColor = isIncome ? ScoutColors.income : ScoutColors.expense;
    final softBg = isIncome ? ScoutColors.incomeBg : ScoutColors.expenseBg;
    final emoji = ScoutHelpers.emojiForCategory(tx.category, isIncome: isIncome);
    final year = tx.scoutYear.isNotEmpty
        ? tx.scoutYear
        : ScoutHelpers.scoutYearFromIso(tx.date);
    final author = (tx.createdBy != null && tx.createdBy!.trim().isNotEmpty)
        ? tx.createdBy!.trim()
        : 'Economo';

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
        child: Container(
          decoration: ScoutTheme.cardDecoration(radius: 22),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // TESTATA TAGLIANDO CON MANIGLIA E TIMBRO CIRCOLARE
                  Container(
                    color: softBg.withValues(alpha: 0.65),
                    padding: const EdgeInsets.fromLTRB(18, 10, 18, 16),
                    child: Column(
                      children: [
                        Container(
                          width: 42,
                          height: 4.5,
                          decoration: BoxDecoration(
                            color: ScoutColors.ink.withValues(alpha: 0.28),
                            borderRadius: BorderRadius.circular(999),
                          ),
                        ),
                        const SizedBox(height: 14),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'TAGLIANDO DI CASSA',
                                    style: ScoutTheme.body(
                                      size: 10.5,
                                      weight: FontWeight.w800,
                                      color: ScoutColors.inkSoft,
                                      letterSpacing: 1.0,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    '$emoji ${tx.category}',
                                    style: ScoutTheme.display(
                                      size: 22,
                                      height: 1.15,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    '${isIncome ? '+' : '-'}${ScoutHelpers.formatEuro(tx.amount)}',
                                    style: ScoutTheme.display(
                                      size: 30,
                                      color: accentColor,
                                      height: 1.05,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 12),
                            _CircularInkStamp(
                              label: isIncome ? 'ENTRATA' : 'USCITA',
                              color: accentColor,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),

                  const DashedLine(color: ScoutColors.ink, strokeWidth: 1.8),

                  // CORPO DETTAGLI
                  Padding(
                    padding: const EdgeInsets.fromLTRB(18, 14, 18, 18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _DetailRow(
                          icon: Icons.calendar_today_rounded,
                          label: 'Data movimento',
                          value: ScoutHelpers.formatDateShort(tx.date),
                        ),
                        const SizedBox(height: 10),
                        _DetailRow(
                          icon: Icons.explore_outlined,
                          label: 'Anno scout',
                          value: year,
                        ),
                        const SizedBox(height: 10),
                        _DetailRow(
                          icon: Icons.badge_outlined,
                          label: 'Registrato da',
                          value: author,
                        ),
                        if (tx.createdAt != null) ...[
                          const SizedBox(height: 10),
                          _DetailRow(
                            icon: Icons.schedule_rounded,
                            label: 'Segnato il',
                            value: _formatCreatedAt(tx.createdAt!),
                          ),
                        ],
                        if (tx.note.trim().isNotEmpty) ...[
                          const SizedBox(height: 14),
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: ScoutColors.paper,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: ScoutColors.dashedBorder,
                                width: 1.8,
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'APPUNTI',
                                  style: ScoutTheme.body(
                                    size: 10,
                                    weight: FontWeight.w800,
                                    color: ScoutColors.inkSoft,
                                    letterSpacing: 0.8,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  tx.note.trim(),
                                  style: ScoutTheme.body(
                                    size: 14,
                                    weight: FontWeight.w700,
                                    color: ScoutColors.ink,
                                    height: 1.35,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                        const SizedBox(height: 16),

                        // PULSANTE COPIA RICEVUTA
                        ScoutPressButton(
                          onTap: () => _copySingleReceipt(context),
                          backgroundColor: ScoutColors.paper,
                          borderRadius: 13,
                          shadowDepth: 3,
                          padding: const EdgeInsets.symmetric(vertical: 11),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Icon(
                                Icons.copy_rounded,
                                size: 17,
                                color: ScoutColors.ink,
                              ),
                              const SizedBox(width: 7),
                              Text(
                                'Copia ricevuta',
                                style: ScoutTheme.display(
                                  size: 15,
                                  color: ScoutColors.ink,
                                ),
                              ),
                            ],
                          ),
                        ),

                        // AZIONI RAPIDE ECONOMO
                        if (canEdit) ...[
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              Expanded(
                                child: ScoutPressButton(
                                  onTap: () {
                                    Navigator.of(context).pop();
                                    onEdit?.call();
                                  },
                                  backgroundColor: ScoutColors.gold,
                                  borderRadius: 13,
                                  shadowDepth: 3,
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 10,
                                  ),
                                  child: Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      const Icon(
                                        Icons.edit_rounded,
                                        size: 16,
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
                              const SizedBox(width: 10),
                              Expanded(
                                child: ScoutPressButton(
                                  onTap: () {
                                    Navigator.of(context).pop();
                                    onDelete?.call();
                                  },
                                  backgroundColor: ScoutColors.expense,
                                  borderRadius: 13,
                                  shadowDepth: 3,
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 10,
                                  ),
                                  child: Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      const Icon(
                                        Icons.delete_outline_rounded,
                                        size: 16,
                                        color: ScoutColors.card,
                                      ),
                                      const SizedBox(width: 6),
                                      Text(
                                        'Elimina',
                                        style: ScoutTheme.display(
                                          size: 14,
                                          color: ScoutColors.card,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _DetailRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 16, color: ScoutColors.inkSoft),
        const SizedBox(width: 8),
        Text(
          label,
          style: ScoutTheme.body(
            size: 13,
            weight: FontWeight.w700,
            color: ScoutColors.inkSoft,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            value,
            textAlign: TextAlign.right,
            overflow: TextOverflow.ellipsis,
            style: ScoutTheme.body(
              size: 13,
              weight: FontWeight.w800,
              color: ScoutColors.ink,
            ),
          ),
        ),
      ],
    );
  }
}

/// Timbro circolare ad inchiostro con anello tratteggiato interno.
class _CircularInkStamp extends StatelessWidget {
  final String label;
  final Color color;

  const _CircularInkStamp({
    required this.label,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Transform.rotate(
      angle: -0.18,
      child: SizedBox(
        width: 76,
        height: 76,
        child: CustomPaint(
          painter: _StampRingPainter(color: color),
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  '★ ★ ★',
                  style: TextStyle(
                    fontSize: 8,
                    color: color.withValues(alpha: 0.8),
                    height: 1.0,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  label,
                  style: ScoutTheme.display(
                    size: 11.5,
                    weight: FontWeight.w700,
                    color: color,
                    letterSpacing: 0.7,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'CASSA',
                  style: ScoutTheme.body(
                    size: 8.5,
                    weight: FontWeight.w800,
                    color: color.withValues(alpha: 0.78),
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

class _StampRingPainter extends CustomPainter {
  final Color color;
  const _StampRingPainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final outerR = size.width / 2 - 2;
    final innerR = outerR - 5.5;

    // Cerchio esterno pieno
    canvas.drawCircle(
      center,
      outerR,
      Paint()
        ..color = color.withValues(alpha: 0.85)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.4,
    );

    // Anello interno tratteggiato
    final dashPaint = Paint()
      ..color = color.withValues(alpha: 0.55)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4
      ..strokeCap = StrokeCap.round;

    const dashes = 20;
    const step = (math.pi * 2) / dashes;
    final rect = Rect.fromCircle(center: center, radius: innerR);
    for (int i = 0; i < dashes; i++) {
      canvas.drawArc(rect, i * step, step * 0.5, false, dashPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _StampRingPainter oldDelegate) =>
      oldDelegate.color != color;
}
