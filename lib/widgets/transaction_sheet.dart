import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../models/scout_transaction.dart';
import '../services/scout_repository.dart';
import '../theme/scout_theme.dart';
import '../utils/scout_helpers.dart';
import 'scout_ui_kit.dart';

typedef SaveTxCallback = Future<void> Function(ScoutTransaction tx);
typedef CategoryMutationCallback = Future<void> Function(
  String type,
  String name,
);

class TransactionSheet extends StatefulWidget {
  final ValueListenable<CategoryMap> categoriesListenable;
  final SaveTxCallback onSave;
  final CategoryMutationCallback onAddCategory;
  final CategoryMutationCallback onDeleteCategory;
  final ScoutTransaction? editingTx;
  final VoidCallback? onClose;

  const TransactionSheet({
    super.key,
    required this.categoriesListenable,
    required this.onSave,
    required this.onAddCategory,
    required this.onDeleteCategory,
    this.editingTx,
    this.onClose,
  });

  @override
  State<TransactionSheet> createState() => _TransactionSheetState();
}

class _TransactionSheetState extends State<TransactionSheet> {
  late final TextEditingController _amountCtrl;
  late final TextEditingController _noteCtrl;
  late final TextEditingController _newCatCtrl;

  late String _type;
  late String _category;
  late String _dateIso;

  bool _saving = false;
  bool _addingCat = false;
  bool _manageCats = false;
  String? _error;

  bool get _isEditing => widget.editingTx != null;
  bool get _isIncome => _type == 'entrata';

  @override
  void initState() {
    super.initState();
    final tx = widget.editingTx;
    final initialCats = widget.categoriesListenable.value;

    _type = tx?.type ?? 'entrata';
    _dateIso = tx?.date.isNotEmpty == true ? tx!.date : ScoutHelpers.todayIso();

    final listForType = initialCats[_type] ?? const <String>[];
    _category = tx?.category ??
        (listForType.isNotEmpty ? listForType.first : 'Altro');

    _amountCtrl = TextEditingController(
      text: tx != null
          ? tx.amount.toStringAsFixed(2).replaceAll('.', ',')
          : '',
    );
    _noteCtrl = TextEditingController(text: tx?.note ?? '');
    _newCatCtrl = TextEditingController();
  }

  @override
  void dispose() {
    _amountCtrl.dispose();
    _noteCtrl.dispose();
    _newCatCtrl.dispose();
    super.dispose();
  }

  void _closeSheet() {
    if (widget.onClose != null) {
      widget.onClose!.call();
    } else {
      Navigator.of(context).maybePop();
    }
  }

  void _switchType(String nextType) {
    if (_type == nextType) return;
    HapticFeedback.selectionClick();
    final nextList =
        widget.categoriesListenable.value[nextType] ?? const <String>[];
    setState(() {
      _type = nextType;
      _manageCats = false;
      if (!nextList.contains(_category)) {
        _category = nextList.isNotEmpty ? nextList.first : '';
      }
    });
  }

  Future<void> _pickDate() async {
    HapticFeedback.selectionClick();
    final initial = _parseIsoDate(_dateIso);
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2018),
      lastDate: DateTime(2040),
      helpText: 'Scegli data movimento',
      cancelText: 'Annulla',
      confirmText: 'Conferma',
    );
    if (picked == null) return;
    final y = picked.year.toString();
    final m = picked.month.toString().padLeft(2, '0');
    final d = picked.day.toString().padLeft(2, '0');
    setState(() => _dateIso = '$y-$m-$d');
  }

  Future<void> _createCategory() async {
    final clean = _newCatCtrl.text.trim();
    if (clean.isEmpty) return;
    HapticFeedback.lightImpact();
    await widget.onAddCategory(_type, clean);
    if (!mounted) return;
    setState(() {
      _category = clean;
      _newCatCtrl.clear();
      _addingCat = false;
    });
  }

  Future<void> _submit() async {
    final normalized =
        _amountCtrl.text.replaceAll(RegExp(r'\s+'), '').replaceAll(',', '.');
    final parsed = double.tryParse(normalized);

    if (parsed == null || parsed <= 0) {
      HapticFeedback.heavyImpact();
      setState(() => _error = 'Inserisci un importo valido (es. 4,50)');
      return;
    }
    if (_category.trim().isEmpty) {
      HapticFeedback.heavyImpact();
      setState(() => _error = 'Scegli o crea una categoria');
      return;
    }

    setState(() {
      _error = null;
      _saving = true;
    });

    final rounded = (parsed * 100).round() / 100.0;
    final payload = ScoutTransaction(
      id: widget.editingTx?.id ?? '',
      type: _type,
      amount: rounded,
      category: _category,
      date: _dateIso,
      scoutYear: ScoutHelpers.scoutYearFromIso(_dateIso),
      note: _noteCtrl.text.trim(),
      createdAt: widget.editingTx?.createdAt,
      createdBy: widget.editingTx?.createdBy,
    );

    try {
      await widget.onSave(payload);
      HapticFeedback.mediumImpact();
      if (mounted) _closeSheet();
    } catch (_) {
      HapticFeedback.heavyImpact();
      if (mounted) {
        setState(() {
          _error = 'Errore nel salvataggio. Controlla la connessione.';
          _saving = false;
        });
      }
    }
  }

  DateTime _parseIsoDate(String iso) {
    final parts = iso.split('-');
    if (parts.length == 3) {
      final y = int.tryParse(parts[0]);
      final m = int.tryParse(parts[1]);
      final d = int.tryParse(parts[2]);
      if (y != null && m != null && d != null) {
        return DateTime(y, m, d);
      }
    }
    return DateTime.now();
  }

  @override
  Widget build(BuildContext context) {
    final accentColor = _isIncome ? ScoutColors.income : ScoutColors.expense;
    final scoutYearPreview = ScoutHelpers.scoutYearFromIso(_dateIso);

    return Scaffold(
      backgroundColor: ScoutColors.paper,
      body: Container(
        decoration: ScoutTheme.paperBackground,
        child: SafeArea(
          child: Column(
            children: [
              // INTESTAZIONE TACCUINO
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                child: Row(
                  children: [
                    Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        color: accentColor,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: ScoutColors.ink, width: 2),
                      ),
                      child: Icon(
                        _isIncome
                            ? Icons.add_rounded
                            : Icons.remove_rounded,
                        color: ScoutColors.card,
                        size: 22,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _isEditing
                                ? 'Modifica movimento'
                                : 'Nuovo movimento',
                            style: ScoutTheme.display(
                              size: 21,
                              color: ScoutColors.ink,
                              height: 1.1,
                            ),
                          ),
                          Text(
                            'Anno scout $scoutYearPreview',
                            style: ScoutTheme.body(
                              size: 12,
                              weight: FontWeight.w700,
                              color: ScoutColors.inkSoft,
                            ),
                          ),
                        ],
                      ),
                    ),
                    ScoutPressButton(
                      onTap: _closeSheet,
                      backgroundColor: ScoutColors.card,
                      borderRadius: 999,
                      shadowDepth: 2,
                      padding: const EdgeInsets.all(7),
                      tooltip: 'Chiudi',
                      child: const Icon(
                        Icons.close_rounded,
                        size: 18,
                        color: ScoutColors.ink,
                      ),
                    ),
                  ],
                ),
              ),

              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 16),
                child: DashedLine(),
              ),

              // CONTENUTO SCORREVOLE
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // SWITCH ENTRATA / USCITA
                      Row(
                        children: [
                          Expanded(
                            child: ScoutPressButton(
                              onTap: () => _switchType('entrata'),
                              backgroundColor: _isIncome
                                  ? ScoutColors.income
                                  : ScoutColors.card,
                              borderRadius: 14,
                              padding: const EdgeInsets.symmetric(vertical: 11),
                              child: Center(
                                child: Text(
                                  '+ Entrata',
                                  style: ScoutTheme.display(
                                    size: 16,
                                    color: _isIncome
                                        ? ScoutColors.card
                                        : ScoutColors.inkMuted,
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: ScoutPressButton(
                              onTap: () => _switchType('uscita'),
                              backgroundColor: !_isIncome
                                  ? ScoutColors.expense
                                  : ScoutColors.card,
                              borderRadius: 14,
                              padding: const EdgeInsets.symmetric(vertical: 11),
                              child: Center(
                                child: Text(
                                  '- Uscita',
                                  style: ScoutTheme.display(
                                    size: 16,
                                    color: !_isIncome
                                        ? ScoutColors.card
                                        : ScoutColors.inkMuted,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),

                      // IMPORTO GRANDE
                      _FieldLabel('IMPORTO'),
                      const SizedBox(height: 6),
                      Container(
                        decoration: ScoutTheme.receiptDecoration(),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 4,
                        ),
                        child: Row(
                          children: [
                            Text(
                              '€',
                              style: ScoutTheme.display(
                                size: 30,
                                color: accentColor,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: TextField(
                                controller: _amountCtrl,
                                autofocus: !_isEditing,
                                keyboardType:
                                    const TextInputType.numberWithOptions(
                                  decimal: true,
                                ),
                                inputFormatters: [
                                  FilteringTextInputFormatter.allow(
                                    RegExp(r'[0-9.,]'),
                                  ),
                                ],
                                style: ScoutTheme.display(
                                  size: 34,
                                  color: ScoutColors.ink,
                                ),
                                decoration: InputDecoration(
                                  hintText: '0,00',
                                  hintStyle: ScoutTheme.display(
                                    size: 34,
                                    color: ScoutColors.inkHint
                                        .withValues(alpha: 0.45),
                                  ),
                                  filled: false,
                                  border: InputBorder.none,
                                  enabledBorder: InputBorder.none,
                                  focusedBorder: InputBorder.none,
                                  contentPadding: const EdgeInsets.symmetric(
                                    vertical: 8,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 18),

                      // CATEGORIE A TOPPE
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          _FieldLabel('VOCE / CATEGORIA'),
                          GestureDetector(
                            onTap: () {
                              HapticFeedback.selectionClick();
                              setState(() => _manageCats = !_manageCats);
                            },
                            child: Text(
                              _manageCats
                                  ? 'Fine modifica voci'
                                  : 'Gestisci voci',
                              style: ScoutTheme.body(
                                size: 12,
                                weight: FontWeight.w800,
                                color: ScoutColors.inkSoft,
                              ).copyWith(
                                decoration: TextDecoration.underline,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),

                      ValueListenableBuilder<CategoryMap>(
                        valueListenable: widget.categoriesListenable,
                        builder: (context, catMap, _) {
                          final activeList =
                              catMap[_type] ?? const <String>[];
                          return Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              for (final cat in activeList)
                                _CategoryPatchChip(
                                  label: cat,
                                  emoji: ScoutHelpers.emojiForCategory(
                                    cat,
                                    isIncome: _isIncome,
                                  ),
                                  selected: _category == cat,
                                  activeColor: accentColor,
                                  showDelete:
                                      _manageCats && activeList.length > 1,
                                  onSelect: () {
                                    HapticFeedback.selectionClick();
                                    setState(() => _category = cat);
                                  },
                                  onDelete: () async {
                                    HapticFeedback.lightImpact();
                                    await widget.onDeleteCategory(_type, cat);
                                    if (!mounted) return;
                                    if (_category == cat) {
                                      final remaining = activeList
                                          .where((c) => c != cat)
                                          .toList();
                                      setState(() {
                                        _category = remaining.isNotEmpty
                                            ? remaining.first
                                            : '';
                                      });
                                    }
                                  },
                                ),
                              if (!_addingCat)
                                GestureDetector(
                                  onTap: () {
                                    HapticFeedback.selectionClick();
                                    setState(() => _addingCat = true);
                                  },
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 8,
                                    ),
                                    decoration: BoxDecoration(
                                      color: ScoutColors.goldBg,
                                      borderRadius: BorderRadius.circular(999),
                                      border: Border.all(
                                        color: ScoutColors.ink,
                                        width: 1.8,
                                      ),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        const Icon(
                                          Icons.add_rounded,
                                          size: 16,
                                          color: ScoutColors.ink,
                                        ),
                                        const SizedBox(width: 3),
                                        Text(
                                          'Nuova',
                                          style: ScoutTheme.body(
                                            size: 13,
                                            weight: FontWeight.w800,
                                            color: ScoutColors.ink,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                            ],
                          );
                        },
                      ),

                      if (_addingCat) ...[
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            Expanded(
                              child: TextField(
                                controller: _newCatCtrl,
                                autofocus: true,
                                textInputAction: TextInputAction.done,
                                onSubmitted: (_) => _createCategory(),
                                style: ScoutTheme.body(size: 14),
                                decoration: const InputDecoration(
                                  hintText: 'Es. Vendita torte...',
                                  isDense: true,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            ScoutPressButton(
                              onTap: _createCategory,
                              backgroundColor: ScoutColors.gold,
                              borderRadius: 12,
                              shadowDepth: 2,
                              padding: const EdgeInsets.all(10),
                              tooltip: 'Conferma categoria',
                              child: const Icon(
                                Icons.check_rounded,
                                size: 18,
                                color: ScoutColors.ink,
                              ),
                            ),
                            const SizedBox(width: 6),
                            ScoutPressButton(
                              onTap: () {
                                _newCatCtrl.clear();
                                setState(() => _addingCat = false);
                              },
                              backgroundColor: ScoutColors.card,
                              borderRadius: 12,
                              shadowDepth: 2,
                              padding: const EdgeInsets.all(10),
                              tooltip: 'Annulla',
                              child: const Icon(
                                Icons.close_rounded,
                                size: 18,
                                color: ScoutColors.ink,
                              ),
                            ),
                          ],
                        ),
                      ],
                      const SizedBox(height: 18),

                      // DATA E NOTA
                      _FieldLabel('DATA'),
                      const SizedBox(height: 6),
                      ScoutPressButton(
                        onTap: _pickDate,
                        backgroundColor: ScoutColors.card,
                        borderRadius: 14,
                        shadowDepth: 2,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 12,
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.calendar_today_rounded,
                              size: 17,
                              color: ScoutColors.inkMuted,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                ScoutHelpers.formatDateShort(_dateIso),
                                style: ScoutTheme.body(
                                  size: 15,
                                  weight: FontWeight.w800,
                                ),
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: ScoutColors.goldBg,
                                borderRadius: BorderRadius.circular(999),
                                border: Border.all(
                                  color: ScoutColors.ink,
                                  width: 1.3,
                                ),
                              ),
                              child: Text(
                                scoutYearPreview,
                                style: ScoutTheme.body(
                                  size: 11,
                                  weight: FontWeight.w800,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),

                      _FieldLabel('NOTA (OPZIONALE)'),
                      const SizedBox(height: 6),
                      TextField(
                        controller: _noteCtrl,
                        textCapitalization: TextCapitalization.sentences,
                        maxLines: 2,
                        minLines: 1,
                        style: ScoutTheme.body(size: 14),
                        decoration: const InputDecoration(
                          hintText: 'Es. Caccia di primavera',
                        ),
                      ),

                      if (_error != null) ...[
                        const SizedBox(height: 14),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 10,
                          ),
                          decoration: BoxDecoration(
                            color: ScoutColors.expenseBg,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: ScoutColors.expense,
                              width: 2,
                            ),
                          ),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.error_outline_rounded,
                                size: 18,
                                color: ScoutColors.expenseDark,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  _error!,
                                  style: ScoutTheme.body(
                                    size: 12,
                                    weight: FontWeight.w800,
                                    color: ScoutColors.expenseDark,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                      const SizedBox(height: 22),

                      // PULSANTE CONFERMA FINALE
                      ScoutPressButton(
                        onTap: _saving ? null : _submit,
                        enabled: !_saving,
                        backgroundColor: ScoutColors.gold,
                        borderRadius: 16,
                        shadowDepth: 4,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        child: Center(
                          child: Text(
                            _saving
                                ? 'Salvataggio...'
                                : _isEditing
                                    ? 'Salva modifiche'
                                    : 'Registra in cassa',
                            style: ScoutTheme.display(
                              size: 18,
                              color: ScoutColors.ink,
                            ),
                          ),
                        ),
                      ),
                    ],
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

class _FieldLabel extends StatelessWidget {
  final String text;
  const _FieldLabel(this.text);

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: ScoutTheme.body(
        size: 11,
        weight: FontWeight.w800,
        color: ScoutColors.inkMuted,
        letterSpacing: 0.7,
      ),
    );
  }
}

class _CategoryPatchChip extends StatelessWidget {
  final String label;
  final String emoji;
  final bool selected;
  final Color activeColor;
  final bool showDelete;
  final VoidCallback onSelect;
  final VoidCallback onDelete;

  const _CategoryPatchChip({
    required this.label,
    required this.emoji,
    required this.selected,
    required this.activeColor,
    required this.showDelete,
    required this.onSelect,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        MouseRegion(
          cursor: SystemMouseCursors.click,
          child: GestureDetector(
            onTap: onSelect,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 140),
              padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 8),
              decoration: BoxDecoration(
                color: selected ? activeColor : ScoutColors.card,
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: ScoutColors.ink, width: 2),
                boxShadow: selected
                    ? const [
                        BoxShadow(
                          color: ScoutColors.ink,
                          offset: Offset(0, 2),
                        ),
                      ]
                    : null,
              ),
              child: Text(
                '$emoji $label',
                style: ScoutTheme.body(
                  size: 13,
                  weight: FontWeight.w800,
                  color: selected ? ScoutColors.card : ScoutColors.ink,
                ),
              ),
            ),
          ),
        ),
        if (showDelete)
          Transform.translate(
            offset: const Offset(-8, -8),
            child: GestureDetector(
              onTap: onDelete,
              child: Container(
                width: 24,
                height: 24,
                decoration: BoxDecoration(
                  color: ScoutColors.expenseBg,
                  shape: BoxShape.circle,
                  border: Border.all(color: ScoutColors.ink, width: 1.8),
                ),
                child: const Icon(
                  Icons.delete_outline_rounded,
                  size: 13,
                  color: ScoutColors.expenseDark,
                ),
              ),
            ),
          ),
      ],
    );
  }
}
