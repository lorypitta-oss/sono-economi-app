import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../models/scout_transaction.dart';
import '../theme/scout_theme.dart';
import '../utils/scout_helpers.dart';
import 'scout_ui_kit.dart';

typedef EconomoLoginCallback = Future<void> Function(
  String email,
  String password,
);

/// Apre il dialog di Accesso Economo con supporto al Lupo che si copre gli occhi.
Future<bool> showEconomoLoginDialog({
  required BuildContext context,
  required EconomoLoginCallback onLogin,
  Widget? wolfMascot,
  ValueChanged<bool>? onPasswordFocusChanged,
}) async {
  final result = await showDialog<bool>(
    context: context,
    barrierColor: ScoutColors.ink.withValues(alpha: 0.62),
    builder: (ctx) => _EconomoLoginDialog(
      onLogin: onLogin,
      wolfMascot: wolfMascot,
      onPasswordFocusChanged: onPasswordFocusChanged,
    ),
  );
  onPasswordFocusChanged?.call(false);
  return result ?? false;
}

class _EconomoLoginDialog extends StatefulWidget {
  final EconomoLoginCallback onLogin;
  final Widget? wolfMascot;
  final ValueChanged<bool>? onPasswordFocusChanged;

  const _EconomoLoginDialog({
    required this.onLogin,
    this.wolfMascot,
    this.onPasswordFocusChanged,
  });

  @override
  State<_EconomoLoginDialog> createState() => _EconomoLoginDialogState();
}

class _EconomoLoginDialogState extends State<_EconomoLoginDialog> {
  final TextEditingController _emailCtrl = TextEditingController();
  final TextEditingController _passwordCtrl = TextEditingController();
  final FocusNode _passwordFocus = FocusNode();

  bool _loading = false;
  bool _obscurePassword = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _passwordFocus.addListener(_syncEyes);
  }

  @override
  void dispose() {
    widget.onPasswordFocusChanged?.call(false);
    _passwordFocus.removeListener(_syncEyes);
    _passwordFocus.dispose();
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    super.dispose();
  }

  void _syncEyes() {
    final shouldHide = _passwordFocus.hasFocus && _obscurePassword;
    widget.onPasswordFocusChanged?.call(shouldHide);
  }

  Future<void> _submit() async {
    final email = _emailCtrl.text.trim();
    final password = _passwordCtrl.text;
    if (email.isEmpty || password.isEmpty) {
      setState(() => _error = 'Inserisci email e password.');
      return;
    }

    setState(() {
      _error = null;
      _loading = true;
    });

    try {
      await widget.onLogin(email, password);
      HapticFeedback.mediumImpact();
      if (mounted) Navigator.of(context).pop(true);
    } catch (_) {
      HapticFeedback.heavyImpact();
      if (mounted) {
        setState(() {
          _error = 'Email o password non valide. Riprova!';
          _loading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final hasWolf = widget.wolfMascot != null;

    return Dialog(
      backgroundColor: Colors.transparent,
      elevation: 0,
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 360),
        child: Stack(
          clipBehavior: Clip.none,
          alignment: Alignment.topCenter,
          children: [
            Padding(
              padding: EdgeInsets.only(top: hasWolf ? 76 : 0),
              child: Container(
                decoration: ScoutTheme.cardDecoration(),
                padding: EdgeInsets.fromLTRB(20, hasWolf ? 28 : 20, 20, 20),
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // HEADER
                      Row(
                        children: [
                          Container(
                            width: 38,
                            height: 38,
                            decoration: BoxDecoration(
                              color: ScoutColors.gold,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: ScoutColors.ink,
                                width: 2,
                              ),
                            ),
                            child: const Icon(
                              Icons.lock_rounded,
                              size: 20,
                              color: ScoutColors.ink,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Accesso Economo',
                                  style: ScoutTheme.display(
                                    size: 18,
                                    height: 1.1,
                                  ),
                                ),
                                Text(
                                  'Sblocca aggiunta e modifica',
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
                            onTap: () => Navigator.of(context).pop(false),
                            backgroundColor: ScoutColors.paper,
                            borderRadius: 999,
                            shadowDepth: 2,
                            padding: const EdgeInsets.all(6),
                            tooltip: 'Chiudi',
                            child: const Icon(
                              Icons.close_rounded,
                              size: 16,
                              color: ScoutColors.ink,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),

                      // EMAIL
                      Text(
                        'EMAIL',
                        style: ScoutTheme.body(
                          size: 11,
                          weight: FontWeight.w800,
                          color: ScoutColors.inkMuted,
                          letterSpacing: 0.7,
                        ),
                      ),
                      const SizedBox(height: 5),
                      TextField(
                        controller: _emailCtrl,
                        keyboardType: TextInputType.emailAddress,
                        textInputAction: TextInputAction.next,
                        autofillHints: const [AutofillHints.email],
                        style: ScoutTheme.body(size: 14),
                        decoration: const InputDecoration(
                          hintText: 'economo@scout.it',
                        ),
                      ),
                      const SizedBox(height: 12),

                      // PASSWORD (copre gli occhi al lupo)
                      Text(
                        'PASSWORD',
                        style: ScoutTheme.body(
                          size: 11,
                          weight: FontWeight.w800,
                          color: ScoutColors.inkMuted,
                          letterSpacing: 0.7,
                        ),
                      ),
                      const SizedBox(height: 5),
                      TextField(
                        controller: _passwordCtrl,
                        focusNode: _passwordFocus,
                        obscureText: _obscurePassword,
                        textInputAction: TextInputAction.done,
                        autofillHints: const [AutofillHints.password],
                        onSubmitted: (_) => _submit(),
                        style: ScoutTheme.body(size: 14),
                        decoration: InputDecoration(
                          hintText: '••••••••',
                          suffixIcon: IconButton(
                            onPressed: () {
                              setState(
                                () => _obscurePassword = !_obscurePassword,
                              );
                              _syncEyes();
                            },
                            icon: Icon(
                              _obscurePassword
                                  ? Icons.visibility_outlined
                                  : Icons.visibility_off_outlined,
                              size: 19,
                              color: ScoutColors.inkSoft,
                            ),
                          ),
                        ),
                      ),

                      if (_error != null) ...[
                        const SizedBox(height: 12),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 8,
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
                                size: 17,
                                color: ScoutColors.expenseDark,
                              ),
                              const SizedBox(width: 7),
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
                      const SizedBox(height: 16),

                      ScoutPressButton(
                        onTap: _loading ? null : _submit,
                        enabled: !_loading,
                        backgroundColor: ScoutColors.income,
                        borderRadius: 14,
                        shadowDepth: 3,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        child: Center(
                          child: Text(
                            _loading
                                ? 'Controllo le chiavi...'
                                : 'Sblocca cassa',
                            style: ScoutTheme.display(
                              size: 16,
                              color: ScoutColors.card,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),

            // LUPO APPOGGIATO IN CIMA AL DIALOG DI LOGIN
            if (hasWolf)
              Positioned(
                top: 0,
                child: SizedBox(
                  width: 124,
                  height: 102,
                  child: widget.wolfMascot,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Dialog di conferma eliminazione ricevuta.
Future<bool> showDeleteConfirmDialog({
  required BuildContext context,
  required ScoutTransaction tx,
  required Future<void> Function() onConfirmDelete,
}) async {
  final result = await showDialog<bool>(
    context: context,
    barrierColor: ScoutColors.ink.withValues(alpha: 0.62),
    builder: (ctx) => _DeleteConfirmDialog(
      tx: tx,
      onConfirmDelete: onConfirmDelete,
    ),
  );
  return result ?? false;
}

class _DeleteConfirmDialog extends StatefulWidget {
  final ScoutTransaction tx;
  final Future<void> Function() onConfirmDelete;

  const _DeleteConfirmDialog({
    required this.tx,
    required this.onConfirmDelete,
  });

  @override
  State<_DeleteConfirmDialog> createState() => _DeleteConfirmDialogState();
}

class _DeleteConfirmDialogState extends State<_DeleteConfirmDialog> {
  bool _deleting = false;

  Future<void> _handleDelete() async {
    setState(() => _deleting = true);
    try {
      await widget.onConfirmDelete();
      HapticFeedback.mediumImpact();
      if (mounted) Navigator.of(context).pop(true);
    } catch (_) {
      HapticFeedback.heavyImpact();
      if (mounted) setState(() => _deleting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final tx = widget.tx;

    return Dialog(
      backgroundColor: Colors.transparent,
      elevation: 0,
      insetPadding: const EdgeInsets.symmetric(horizontal: 28),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 310),
        child: Container(
          decoration: ScoutTheme.cardDecoration(),
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 50,
                height: 50,
                decoration: BoxDecoration(
                  color: ScoutColors.expenseBg,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: ScoutColors.ink, width: 2),
                ),
                child: const Icon(
                  Icons.delete_outline_rounded,
                  size: 26,
                  color: ScoutColors.expenseDark,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                'Eliminare movimento?',
                textAlign: TextAlign.center,
                style: ScoutTheme.display(size: 19),
              ),
              const SizedBox(height: 6),
              Text.rich(
                TextSpan(
                  children: [
                    TextSpan(
                      text: tx.category,
                      style: ScoutTheme.body(
                        size: 14,
                        weight: FontWeight.w800,
                        color: ScoutColors.ink,
                      ),
                    ),
                    TextSpan(
                      text:
                          ' (${ScoutHelpers.formatEuro(tx.amount)}) del ${ScoutHelpers.formatDateShort(tx.date)}',
                      style: ScoutTheme.body(
                        size: 14,
                        weight: FontWeight.w600,
                        color: ScoutColors.inkMuted,
                      ),
                    ),
                  ],
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 18),
              Row(
                children: [
                  Expanded(
                    child: ScoutPressButton(
                      onTap: _deleting
                          ? null
                          : () => Navigator.of(context).pop(false),
                      enabled: !_deleting,
                      backgroundColor: ScoutColors.paper,
                      borderRadius: 12,
                      shadowDepth: 3,
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      child: Center(
                        child: Text(
                          'Annulla',
                          style: ScoutTheme.display(
                            size: 14,
                            color: ScoutColors.ink,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: ScoutPressButton(
                      onTap: _deleting ? null : _handleDelete,
                      enabled: !_deleting,
                      backgroundColor: ScoutColors.expense,
                      borderRadius: 12,
                      shadowDepth: 3,
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      child: Center(
                        child: Text(
                          _deleting ? 'Elimino...' : 'Elimina',
                          style: ScoutTheme.display(
                            size: 14,
                            color: ScoutColors.card,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
