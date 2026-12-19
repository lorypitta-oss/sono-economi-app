import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../models/scout_transaction.dart';
import '../theme/scout_theme.dart';
import '../utils/scout_helpers.dart';
import 'patch_bubble_canvas.dart';
import 'scout_ui_kit.dart';

class SummaryView extends StatelessWidget {
  final List<ScoutTransaction> transactions;
  final String selectedYear;
  final CategorySelectCallback onSelectCategory;
  final ValueChanged<String>? onShowMessage;

  const SummaryView({
    super.key,
    required this.transactions,
    required this.selectedYear,
    required this.onSelectCategory,
    this.onShowMessage,
  });

  Future<void> _copyCsvToClipboard() async {
    const header = 'Data;Anno Scout;Tipo;Categoria;Importo (€);Note';
    final lines = <String>[header];

    for (final t in transactions) {
      final signed = t.isIncome ? t.amount.abs() : -t.amount.abs();
      final amountText = signed.toStringAsFixed(2).replaceAll('.', ',');
      final safeCat = t.category.replaceAll('"', '""');
      final safeNote = t.note.replaceAll('"', '""');
      final year = t.scoutYear.isNotEmpty
          ? t.scoutYear
          : ScoutHelpers.scoutYearFromIso(t.date);

      lines.add(
        '${t.date};$year;${t.isIncome ? 'Entrata' : 'Uscita'};"$safeCat";$amountText;"$safeNote"',
      );
    }

    await Clipboard.setData(ClipboardData(text: lines.join('\n')));
    HapticFeedback.mediumImpact();
    onShowMessage?.call('CSV copiato! Incollalo su Excel o Fogli Google.');
  }

  @override
  Widget build(BuildContext context) {
    final incomeAcc = <String, _MutableCategoryAcc>{};
    final expenseAcc = <String, _MutableCategoryAcc>{};
    double totalIncome = 0;
    double totalExpense = 0;

    for (final tx in transactions) {
      final bucket = tx.isIncome ? incomeAcc : expenseAcc;
      final current = bucket.putIfAbsent(
        tx.category,
        () => _MutableCategoryAcc(tx.category),
      );
      current.total += tx.amount;
      current.count += 1;

      if (tx.isIncome) {
        totalIncome += tx.amount;
      } else {
        totalExpense += tx.amount;
      }
    }

    final incomeItems = incomeAcc.values.map((e) => e.toStat()).toList()
      ..sort((a, b) => b.total.compareTo(a.total));
    final expenseItems = expenseAcc.values.map((e) => e.toStat()).toList()
      ..sort((a, b) => b.total.compareTo(a.total));

    final periodLabel = selectedYear == 'tutti'
        ? 'tutti gli anni'
        : 'anno $selectedYear';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _CategoryBreakdownCard(
          title: 'Entrate per voce',
          icon: Icons.trending_up_rounded,
          items: incomeItems,
          total: totalIncome,
          accentColor: ScoutColors.income,
          txType: 'entrata',
          onSelectCategory: onSelectCategory,
        ),
        const SizedBox(height: 14),
        _CategoryBreakdownCard(
          title: 'Uscite per voce',
          icon: Icons.trending_down_rounded,
          items: expenseItems,
          total: totalExpense,
          accentColor: ScoutColors.expense,
          txType: 'uscita',
          onSelectCategory: onSelectCategory,
        ),
        const SizedBox(height: 14),

        // CARD ESPORTAZIONE CSV
        Container(
          decoration: ScoutTheme.cardDecoration(),
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: ScoutColors.goldBg,
                      borderRadius: BorderRadius.circular(11),
                      border: Border.all(color: ScoutColors.ink, width: 2),
                    ),
                    child: const Icon(
                      Icons.table_chart_outlined,
                      size: 19,
                      color: ScoutColors.ink,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Copia tabella per Excel',
                          style: ScoutTheme.display(size: 16),
                        ),
                        Text(
                          'Esporta i ${transactions.length} movimenti visualizzati ($periodLabel).',
                          style: ScoutTheme.body(
                            size: 12,
                            weight: FontWeight.w600,
                            color: ScoutColors.inkSoft,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              ScoutPressButton(
                onTap: transactions.isEmpty ? null : _copyCsvToClipboard,
                enabled: transactions.isNotEmpty,
                backgroundColor: ScoutColors.gold,
                borderRadius: 12,
                shadowDepth: 3,
                padding: const EdgeInsets.symmetric(vertical: 11),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(
                      Icons.copy_all_rounded,
                      size: 17,
                      color: ScoutColors.ink,
                    ),
                    const SizedBox(width: 7),
                    Text(
                      'Copia CSV',
                      style: ScoutTheme.display(
                        size: 15,
                        color: ScoutColors.ink,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _MutableCategoryAcc {
  final String category;
  double total = 0;
  int count = 0;

  _MutableCategoryAcc(this.category);

  CategoryStat toStat() =>
      CategoryStat(category: category, total: total, count: count);
}

enum _BreakdownMode { patches, bars }

class _CategoryBreakdownCard extends StatefulWidget {
  final String title;
  final IconData icon;
  final List<CategoryStat> items;
  final double total;
  final Color accentColor;
  final String txType;
  final CategorySelectCallback onSelectCategory;

  const _CategoryBreakdownCard({
    required this.title,
    required this.icon,
    required this.items,
    required this.total,
    required this.accentColor,
    required this.txType,
    required this.onSelectCategory,
  });

  @override
  State<_CategoryBreakdownCard> createState() => _CategoryBreakdownCardState();
}

class _CategoryBreakdownCardState extends State<_CategoryBreakdownCard> {
  _BreakdownMode _mode = _BreakdownMode.patches;

  bool get _isIncome => widget.txType == 'entrata';

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: ScoutTheme.cardDecoration(),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Intestazione card
          Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: widget.accentColor,
                  borderRadius: BorderRadius.circular(11),
                  border: Border.all(color: ScoutColors.ink, width: 2),
                ),
                child: Icon(widget.icon, size: 18, color: ScoutColors.card),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  widget.title,
                  style: ScoutTheme.display(size: 18),
                ),
              ),
              Text(
                ScoutHelpers.formatEuro(widget.total),
                style: ScoutTheme.display(
                  size: 18,
                  color: widget.accentColor,
                ),
              ),
            ],
          ),

          if (widget.items.isNotEmpty) ...[
            const SizedBox(height: 10),
            Align(
              alignment: Alignment.centerRight,
              child: Container(
                padding: const EdgeInsets.all(2.5),
                decoration: BoxDecoration(
                  color: ScoutColors.paper,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: ScoutColors.ink, width: 2),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _ModeChip(
                      label: 'Toppe',
                      selected: _mode == _BreakdownMode.patches,
                      onTap: () {
                        HapticFeedback.selectionClick();
                        setState(() => _mode = _BreakdownMode.patches);
                      },
                    ),
                    _ModeChip(
                      label: 'Barre',
                      selected: _mode == _BreakdownMode.bars,
                      onTap: () {
                        HapticFeedback.selectionClick();
                        setState(() => _mode = _BreakdownMode.bars);
                      },
                    ),
                  ],
                ),
              ),
            ),
          ],

          const SizedBox(height: 12),

          if (widget.items.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 16),
              child: Text(
                'Nessun movimento registrato in questo periodo.',
                textAlign: TextAlign.center,
                style: ScoutTheme.body(
                  size: 13,
                  weight: FontWeight.w600,
                  color: ScoutColors.inkHint,
                ),
              ),
            )
          else if (_mode == _BreakdownMode.patches)
            PatchBubbleCanvas(
              items: widget.items,
              total: widget.total,
              txType: widget.txType,
              onSelectCategory: widget.onSelectCategory,
            )
          else
            Column(
              children: [
                for (int i = 0; i < widget.items.length; i++) ...[
                  if (i > 0) const SizedBox(height: 10),
                  _CategoryBarRow(
                    item: widget.items[i],
                    total: widget.total,
                    isIncome: _isIncome,
                    barColor: widget.accentColor,
                    onTap: () {
                      HapticFeedback.lightImpact();
                      widget.onSelectCategory(
                        widget.items[i].category,
                        widget.txType,
                      );
                    },
                  ),
                ],
              ],
            ),
        ],
      ),
    );
  }
}

class _ModeChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _ModeChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            color: selected ? ScoutColors.ink : Colors.transparent,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text(
            label,
            style: ScoutTheme.body(
              size: 11,
              weight: FontWeight.w800,
              color: selected ? ScoutColors.card : ScoutColors.inkMuted,
            ),
          ),
        ),
      ),
    );
  }
}

class _CategoryBarRow extends StatelessWidget {
  final CategoryStat item;
  final double total;
  final bool isIncome;
  final Color barColor;
  final VoidCallback onTap;

  const _CategoryBarRow({
    required this.item,
    required this.total,
    required this.isIncome,
    required this.barColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final pct = total > 0 ? ((item.total / total) * 100).round() : 0;
    final fillRatio = (pct / 100.0).clamp(0.04, 1.0);
    final emoji = ScoutHelpers.emojiForCategory(
      item.category,
      isIncome: isIncome,
    );

    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        splashColor: ScoutColors.goldBg,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Row(
                      children: [
                        Flexible(
                          child: Text(
                            '$emoji ${item.category}',
                            overflow: TextOverflow.ellipsis,
                            style: ScoutTheme.body(
                              size: 14,
                              weight: FontWeight.w800,
                              color: ScoutColors.ink,
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 1,
                          ),
                          decoration: BoxDecoration(
                            color: ScoutColors.paperWarm,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            '${item.count}',
                            style: ScoutTheme.body(
                              size: 11,
                              weight: FontWeight.w800,
                              color: ScoutColors.inkSoft,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    ScoutHelpers.formatEuro(item.total),
                    style: ScoutTheme.body(
                      size: 14,
                      weight: FontWeight.w800,
                      color: ScoutColors.ink,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    '$pct%',
                    style: ScoutTheme.body(
                      size: 12,
                      weight: FontWeight.w700,
                      color: ScoutColors.inkSoft,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Container(
                height: 12,
                decoration: BoxDecoration(
                  color: ScoutColors.paper,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: ScoutColors.ink, width: 2),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(999),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: TweenAnimationBuilder<double>(
                      tween: Tween<double>(end: fillRatio),
                      duration: const Duration(milliseconds: 360),
                      curve: Curves.easeOutCubic,
                      builder: (context, ratio, _) => FractionallySizedBox(
                        widthFactor: ratio,
                        heightFactor: 1,
                        child: Container(
                          decoration: BoxDecoration(
                            color: barColor,
                            borderRadius: BorderRadius.circular(999),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
