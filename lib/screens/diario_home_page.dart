import 'dart:async';
import 'dart:ui';

import 'package:animations/animations.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../models/scout_transaction.dart';
import '../services/home_widget_service.dart';
import '../services/scout_repository.dart';
import '../theme/scout_theme.dart';
import '../utils/scout_helpers.dart';
import '../widgets/balance_hero_card.dart';
import '../widgets/campfire_atmosphere.dart';
import '../widgets/economo_dialogs.dart';
import '../widgets/floating_nav_pill.dart';
import '../widgets/ink_stamp_overlay.dart';
import '../widgets/receipt_detail_sheet.dart';
import '../widgets/receipt_tx_card.dart';
import '../widgets/scout_ui_kit.dart';
import '../widgets/scout_wolf_mascot.dart';
import '../widgets/summary_view.dart';
import '../widgets/transaction_sheet.dart';

class DiarioHomePage extends StatefulWidget {
  const DiarioHomePage({super.key});

  @override
  State<DiarioHomePage> createState() => _DiarioHomePageState();
}

class _DiarioHomePageState extends State<DiarioHomePage> {
  final ScoutRepository _repo = ScoutRepository();
  final ScoutWolfController _heroWolfCtrl = ScoutWolfController();
  final ScrollController _scrollCtrl = ScrollController();
  final TextEditingController _searchCtrl = TextEditingController();

  final ValueNotifier<CategoryMap> _categoriesNotifier =
      ValueNotifier<CategoryMap>({
    'entrata': List<String>.from(ScoutHelpers.defaultCategories['entrata']!),
    'uscita': List<String>.from(ScoutHelpers.defaultCategories['uscita']!),
  });
  final ValueNotifier<double> _scrollImpulse = ValueNotifier<double>(0.0);
  final ValueNotifier<bool> _showStickyBar = ValueNotifier<bool>(false);

  StreamSubscription<User?>? _authSub;
  StreamSubscription<TransactionList>? _txSub;
  StreamSubscription<CategoryMap>? _catSub;
  StreamSubscription<Uri?>? _widgetSub;
  Timer? _scrollDecayTimer;
  Timer? _copiedResetTimer;
  Timer? _freshStampTimer;
  Timer? _stampDelayTimer;

  User? _user;
  TransactionList _transactions = const [];
  bool _loading = true;
  String? _loadError;

  ScoutNavTab _activeTab = ScoutNavTab.movimenti;
  String _selectedYear = ScoutHelpers.scoutYearFromIso(ScoutHelpers.todayIso());
  String _typeFilter = 'tutti'; // 'tutti' | 'entrata' | 'uscita'
  String _searchQuery = '';
  bool _copiedWA = false;
  int _incomeBurstToken = 0;
  int _lastWolfMood = -1;
  String? _freshStampedTxId;
  int _stampToken = 0;
  StampOverlayData? _activeStamp;

  bool get _isEconomo => _user != null;

  @override
  void initState() {
    super.initState();
    _user = _repo.currentUser;

    _authSub = _repo.watchAuthState().listen((currentUser) {
      if (!mounted) return;
      setState(() => _user = currentUser);
    });

    _txSub = _repo.watchTransactions().listen(
      (list) {
        if (!mounted) return;
        setState(() {
          _transactions = list;
          _loading = false;
          _loadError = null;
        });
        _syncHomeWidget();
      },
      onError: (_) {
        if (!mounted) return;
        setState(() {
          _loading = false;
          _loadError = 'Impossibile leggere i movimenti da Firestore.';
        });
      },
    );

    _catSub = _repo.watchCategories().listen((cats) {
      _categoriesNotifier.value = cats;
    });

    _widgetSub = HomeWidgetService.listenAddAction(_handleWidgetAddRequest);
  }

  @override
  void dispose() {
    _authSub?.cancel();
    _txSub?.cancel();
    _catSub?.cancel();
    _widgetSub?.cancel();
    _scrollDecayTimer?.cancel();
    _copiedResetTimer?.cancel();
    _freshStampTimer?.cancel();
    _stampDelayTimer?.cancel();
    _scrollCtrl.dispose();
    _categoriesNotifier.dispose();
    _scrollImpulse.dispose();
    _showStickyBar.dispose();
    super.dispose();
  }

  // --- DATI DERIVATI ---

  List<String> _computeAvailableYears() {
    final years = <String>{
      ScoutHelpers.scoutYearFromIso(ScoutHelpers.todayIso()),
    };
    for (final tx in _transactions) {
      final y = tx.scoutYear.isNotEmpty
          ? tx.scoutYear
          : ScoutHelpers.scoutYearFromIso(tx.date);
      years.add(y);
    }
    final sorted = years.toList()..sort((a, b) => b.compareTo(a));
    return sorted;
  }

  TransactionList _computeYearTransactions() {
    if (_selectedYear == 'tutti') return _transactions;
    return _transactions.where((tx) {
      final y = tx.scoutYear.isNotEmpty
          ? tx.scoutYear
          : ScoutHelpers.scoutYearFromIso(tx.date);
      return y == _selectedYear;
    }).toList();
  }

  TransactionList _computeFiltered(TransactionList yearTx) {
    final q = _searchQuery.trim().toLowerCase();
    return yearTx.where((tx) {
      if (_typeFilter != 'tutti' && tx.type != _typeFilter) return false;
      if (q.isEmpty) return true;
      return tx.category.toLowerCase().contains(q) ||
          tx.note.toLowerCase().contains(q);
    }).toList();
  }

  void _syncWolfMood(double balance) {
    final mood = ScoutHelpers.evaluateMood(balance);
    if (mood.wolfMood != _lastWolfMood) {
      _lastWolfMood = mood.wolfMood;
      _heroWolfCtrl.setMood(mood.wolfMood);
    }
  }

  // --- AZIONI & FEEDBACK ---

  void _showToast(String message) {
    if (!mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    messenger.clearSnackBars();
    messenger.showSnackBar(
      SnackBar(
        content: Text(message, textAlign: TextAlign.center),
        duration: const Duration(milliseconds: 2300),
        margin: const EdgeInsets.fromLTRB(24, 0, 24, 88),
      ),
    );
  }

  void _syncHomeWidget() {
    final yearTx = _computeYearTransactions();
    double balance = 0;
    for (final tx in yearTx) {
      balance += tx.isIncome ? tx.amount : -tx.amount;
    }

    final recentItems = yearTx.take(6).map((tx) {
      final title = tx.note.trim().isNotEmpty
          ? '${tx.category} · ${tx.note.trim()}'
          : tx.category;
      return <String, String>{
        'type': tx.type,
        'title': title,
        'amount': ScoutHelpers.formatEuro(tx.amount),
      };
    }).toList();

    HomeWidgetService.sync(
      formattedBalance: ScoutHelpers.formatEuro(balance),
      recentItems: recentItems,
    );
  }

  void _handleWidgetAddRequest() {
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      if (_isEconomo) {
        await _openNewTransaction();
      } else {
        final loggedIn = await _openLoginDialog(
          _lastWolfMood < 0 ? 0 : _lastWolfMood,
        );
        if (loggedIn && mounted) {
          await _openNewTransaction();
        }
      }
    });
  }

  Future<void> _openNewTransaction() async {
    if (!_isEconomo) return;
    await Navigator.of(context).push<void>(
      PageRouteBuilder<void>(
        transitionDuration: const Duration(milliseconds: 340),
        reverseTransitionDuration: const Duration(milliseconds: 260),
        pageBuilder: (ctx, anim, secAnim) => TransactionSheet(
          categoriesListenable: _categoriesNotifier,
          onSave: _handleSaveTransaction,
          onAddCategory: _handleAddCategory,
          onDeleteCategory: _handleDeleteCategory,
        ),
        transitionsBuilder: (ctx, anim, secAnim, child) => SharedAxisTransition(
          animation: anim,
          secondaryAnimation: secAnim,
          transitionType: SharedAxisTransitionType.scaled,
          fillColor: ScoutColors.paper,
          child: child,
        ),
      ),
    );
  }

  Future<bool> _openLoginDialog(int currentWolfMood) async {
    final loginWolfCtrl = ScoutWolfController()..setMood(currentWolfMood);
    final loggedIn = await showEconomoLoginDialog(
      context: context,
      onLogin: (email, password) => _repo.signInEconomo(
        email: email,
        password: password,
      ),
      wolfMascot: ScoutWolfMascot(
        controller: loginWolfCtrl,
        height: 102,
      ),
      onPasswordFocusChanged: loginWolfCtrl.setHidingEyes,
    );

    if (loggedIn && mounted) {
      _heroWolfCtrl.triggerPet();
      _showToast('Modalità Economo sbloccata!');
    }
    return loggedIn;
  }

  Future<void> _signOut() async {
    HapticFeedback.lightImpact();
    await _repo.signOutEconomo();
    _showToast('Tornato in modalità sola lettura');
  }

  Future<void> _handleSaveTransaction(ScoutTransaction tx) async {
    final isNew = tx.id.isEmpty;
    final savedId = await _repo.saveTransaction(tx);

    if (!mounted) return;
    if (isNew) {
      _freshStampTimer?.cancel();
      _stampDelayTimer?.cancel();

      // Attende 240 ms così il foglio si richiude e si vedono bene timbro, Lupo e monete
      _stampDelayTimer = Timer(const Duration(milliseconds: 240), () {
        if (!mounted) return;
        setState(() {
          _freshStampedTxId = savedId;
          _stampToken++;
          _activeStamp = StampOverlayData(
            token: _stampToken,
            isIncome: tx.isIncome,
            amount: tx.amount,
            category: tx.category,
          );
          if (tx.isIncome) _incomeBurstToken++;
        });

        if (tx.isIncome) {
          _heroWolfCtrl.triggerIncome();
        } else {
          _heroWolfCtrl.triggerExpense();
        }

        _freshStampTimer = Timer(const Duration(milliseconds: 2600), () {
          if (mounted) setState(() => _freshStampedTxId = null);
        });
      });

      _showToast('Segnato in cassa!');
    } else {
      _showToast('Movimento aggiornato!');
    }
  }

  void _openReceiptDetail(ScoutTransaction tx) {
    showReceiptDetailSheet(
      context: context,
      tx: tx,
      canEdit: _isEconomo,
      onEdit: () => _openEditTransaction(tx),
      onDelete: () => _handleDeleteTransaction(tx),
      onShowMessage: _showToast,
    );
  }

  Future<void> _openEditTransaction(ScoutTransaction tx) async {
    if (!_isEconomo) return;
    await Navigator.of(context).push<void>(
      PageRouteBuilder<void>(
        transitionDuration: const Duration(milliseconds: 340),
        reverseTransitionDuration: const Duration(milliseconds: 260),
        pageBuilder: (ctx, anim, secAnim) => TransactionSheet(
          categoriesListenable: _categoriesNotifier,
          editingTx: tx,
          onSave: _handleSaveTransaction,
          onAddCategory: _handleAddCategory,
          onDeleteCategory: _handleDeleteCategory,
        ),
        transitionsBuilder: (ctx, anim, secAnim, child) => SharedAxisTransition(
          animation: anim,
          secondaryAnimation: secAnim,
          transitionType: SharedAxisTransitionType.scaled,
          fillColor: ScoutColors.paper,
          child: child,
        ),
      ),
    );
  }

  Future<void> _handleDeleteTransaction(ScoutTransaction tx) async {
    if (!_isEconomo) return;
    final deleted = await showDeleteConfirmDialog(
      context: context,
      tx: tx,
      onConfirmDelete: () => _repo.deleteTransaction(tx.id),
    );
    if (deleted && mounted) {
      _heroWolfCtrl.triggerExpense();
      _showToast('Movimento eliminato');
    }
  }

  Future<void> _handleAddCategory(String type, String name) async {
    await _repo.addCategory(
      type: type,
      name: name,
      current: _categoriesNotifier.value,
    );
  }

  Future<void> _handleDeleteCategory(String type, String name) async {
    await _repo.deleteCategory(
      type: type,
      name: name,
      current: _categoriesNotifier.value,
    );
  }

  Future<void> _handleCopyWhatsApp({
    required double balance,
    required double totalIncome,
    required double totalExpense,
  }) async {
    final mood = ScoutHelpers.evaluateMood(balance);
    final text = ScoutHelpers.buildWhatsAppRecap(
      selectedYear: _selectedYear,
      balance: balance,
      totalIncome: totalIncome,
      totalExpense: totalExpense,
      mood: mood,
    );

    await Clipboard.setData(ClipboardData(text: text));
    HapticFeedback.mediumImpact();

    _copiedResetTimer?.cancel();
    setState(() => _copiedWA = true);
    _copiedResetTimer = Timer(const Duration(milliseconds: 2200), () {
      if (mounted) setState(() => _copiedWA = false);
    });
    _showToast('Riepilogo copiato per WhatsApp!');
  }

  void _handleJumpToCategory(String catName, String txType) {
    setState(() {
      _typeFilter = txType;
      _searchQuery = catName;
      _searchCtrl.text = catName;
      _activeTab = ScoutNavTab.movimenti;
    });
    if (_scrollCtrl.hasClients) {
      _scrollCtrl.animateTo(
        0,
        duration: const Duration(milliseconds: 360),
        curve: Curves.easeOutCubic,
      );
    }
  }

  void _clearFilters() {
    HapticFeedback.selectionClick();
    _searchCtrl.clear();
    setState(() {
      _searchQuery = '';
      _typeFilter = 'tutti';
    });
  }

  void _scrollToTop() {
    if (!_scrollCtrl.hasClients) return;
    HapticFeedback.selectionClick();
    _scrollCtrl.animateTo(
      0,
      duration: const Duration(milliseconds: 380),
      curve: Curves.easeOutCubic,
    );
  }

  bool _onScrollNotification(ScrollNotification notification) {
    if (notification.metrics.axis != Axis.vertical) return false;

    final shouldShowSticky = notification.metrics.pixels > 280;
    if (_showStickyBar.value != shouldShowSticky) {
      _showStickyBar.value = shouldShowSticky;
    }

    if (notification is ScrollUpdateNotification) {
      final delta = notification.scrollDelta ?? 0.0;
      final normalized = (delta / 26.0).clamp(-1.0, 1.0);
      _scrollImpulse.value = _scrollImpulse.value * 0.45 + normalized * 0.55;

      _scrollDecayTimer?.cancel();
      _scrollDecayTimer = Timer(const Duration(milliseconds: 90), () {
        if (mounted) _scrollImpulse.value = 0.0;
      });
    } else if (notification is ScrollEndNotification) {
      _scrollDecayTimer?.cancel();
      _scrollImpulse.value = 0.0;
    }
    return false;
  }

  // --- BUILD ---

  @override
  Widget build(BuildContext context) {
    final availableYears = _computeAvailableYears();
    final yearTransactions = _computeYearTransactions();

    double totalIncome = 0;
    double totalExpense = 0;
    for (final tx in yearTransactions) {
      if (tx.isIncome) {
        totalIncome += tx.amount;
      } else {
        totalExpense += tx.amount;
      }
    }
    final balance = totalIncome - totalExpense;

    double allTimeBalance = 0;
    for (final tx in _transactions) {
      allTimeBalance += tx.isIncome ? tx.amount : -tx.amount;
    }

    _syncWolfMood(balance);
    final currentMood = ScoutHelpers.evaluateMood(balance);
    final filteredTransactions = _computeFiltered(yearTransactions);

    // Conteggio e bilancio netto per mese (usati nelle linguette segnapagina)
    final monthCounts = <String, int>{};
    final monthNets = <String, double>{};
    for (final tx in filteredTransactions) {
      if (tx.monthKey.isNotEmpty) {
        monthCounts[tx.monthKey] = (monthCounts[tx.monthKey] ?? 0) + 1;
        final delta = tx.isIncome ? tx.amount : -tx.amount;
        monthNets[tx.monthKey] = (monthNets[tx.monthKey] ?? 0.0) + delta;
      }
    }

    return Scaffold(
      backgroundColor: ScoutColors.paper,
      body: Stack(
        children: [
          // 1. SFONDO CARTA DEL TACCUINO
          const Positioned.fill(
            child: DecoratedBox(decoration: ScoutTheme.paperBackground),
          ),

          // 2. ATMOSFERA FAVILLE / FOGLIE SECCHE
          Positioned.fill(
            child: CampfireAtmosphere(balance: balance),
          ),

          // 2B. RILEGATURA VERTICALE DEL TACCUINO SUL BORDO SINISTRO
          const Positioned(
            left: 0,
            top: 0,
            bottom: 0,
            child: _NotebookSpineBinding(),
          ),

          // 3. CONTENUTO PRINCIPALE SCORREVOLE
          SafeArea(
            bottom: false,
            child: NotificationListener<ScrollNotification>(
              onNotification: _onScrollNotification,
              child: SingleChildScrollView(
                controller: _scrollCtrl,
                physics: const BouncingScrollPhysics(
                  parent: AlwaysScrollableScrollPhysics(),
                ),
                padding: const EdgeInsets.fromLTRB(20, 10, 16, 112),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // HEADER: logo banner in alto a sinistra + badge Economo a destra
                    _buildHeader(currentMood.wolfMood),
                    const SizedBox(height: 2),

                    // HERO SALDO + LUPO SCOUT + MONETE FISICHE
                    BalanceHeroCard(
                      balance: balance,
                      totalIncome: totalIncome,
                      totalExpense: totalExpense,
                      allTimeBalance: allTimeBalance,
                      selectedYear: _selectedYear,
                      availableYears: availableYears,
                      onYearChanged: (yr) {
                        setState(() => _selectedYear = yr);
                        _syncHomeWidget();
                      },
                      onShareWhatsApp: () => _handleCopyWhatsApp(
                        balance: balance,
                        totalIncome: totalIncome,
                        totalExpense: totalExpense,
                      ),
                      copiedWhatsApp: _copiedWA,
                      incomeBurstToken: _incomeBurstToken,
                      wolfMascot: ScoutWolfMascot(
                        controller: _heroWolfCtrl,
                        height: 140,
                      ),
                    ),
                    const SizedBox(height: 14),

                    // AVVISO MODALITÀ SOLA LETTURA
                    if (!_isEconomo) ...[
                      _buildReadOnlyBanner(currentMood.wolfMood),
                      const SizedBox(height: 14),
                    ],

                    // CONTENUTO TAB ATTIVA
                    if (_loading)
                      _buildStatusCard(
                        title: 'Sto contando gli spiccioli...',
                        subtitle: 'Sincronizzazione del taccuino in corso',
                      )
                    else if (_loadError != null)
                      _buildStatusCard(
                        title: 'Connessione interrotta',
                        subtitle: _loadError!,
                      )
                    else if (_activeTab == ScoutNavTab.divisioni)
                      SummaryView(
                        transactions: yearTransactions,
                        selectedYear: _selectedYear,
                        onSelectCategory: _handleJumpToCategory,
                        onShowMessage: _showToast,
                      )
                    else
                      _buildMovimentiSection(
                        filteredTransactions: filteredTransactions,
                        monthCounts: monthCounts,
                        monthNets: monthNets,
                      ),
                  ],
                ),
              ),
            ),
          ),

          // 3B. BARRA STICKY COMPATTA ALLO SCROLL
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: ValueListenableBuilder<bool>(
              valueListenable: _showStickyBar,
              builder: (context, visible, _) => _StickyBalanceBar(
                visible: visible,
                balance: balance,
                selectedYear: _selectedYear,
                isEconomo: _isEconomo,
                onTapHeader: _scrollToTop,
                onAuthAction: _isEconomo
                    ? _signOut
                    : () => _openLoginDialog(currentMood.wolfMood),
              ),
            ),
          ),

          // 4. PILLOLA FLOTTANTE IN BASSO + MORPHING OpenContainer
          Align(
            alignment: Alignment.bottomCenter,
            child: FloatingNavPill(
              activeTab: _activeTab,
              onChangeTab: (tab) => setState(() => _activeTab = tab),
              canAdd: _isEconomo,
              addSheetBuilder: (ctx, closeContainer) => TransactionSheet(
                categoriesListenable: _categoriesNotifier,
                onSave: _handleSaveTransaction,
                onAddCategory: _handleAddCategory,
                onDeleteCategory: _handleDeleteCategory,
                onClose: closeContainer,
              ),
            ),
          ),

          // 5. TIMBRO ANIMATO ALLA REGISTRAZIONE
          if (_activeStamp != null)
            Positioned.fill(
              child: InkStampOverlay(
                key: ValueKey(_activeStamp!.token),
                data: _activeStamp!,
                onFinished: () {
                  if (mounted) setState(() => _activeStamp = null);
                },
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildHeader(int currentWolfMood) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Align(
            alignment: Alignment.topLeft,
            child: Image.asset(
              'assets/images/logo-banner.png',
              height: 112,
              fit: BoxFit.contain,
              alignment: Alignment.centerLeft,
              errorBuilder: (context, error, stackTrace) => Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Sono economi',
                      style: ScoutTheme.display(
                        size: 28,
                        color: ScoutColors.income,
                        height: 1.0,
                      ),
                    ),
                    Text(
                      '(o poveri?)',
                      style: ScoutTheme.display(
                        size: 15,
                        color: ScoutColors.expense,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: 8),
        Padding(
          padding: const EdgeInsets.only(top: 4),
          child: _isEconomo
              ? ScoutPressButton(
                  onTap: _signOut,
                  backgroundColor: ScoutColors.incomeBg,
                  borderRadius: 999,
                  shadowDepth: 2,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 11,
                    vertical: 5,
                  ),
                  tooltip:
                      'Loggato come ${_user?.email ?? 'Economo'} — Tocca per uscire',
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.lock_open_rounded,
                        size: 14,
                        color: ScoutColors.incomeDark,
                      ),
                      const SizedBox(width: 5),
                      Text(
                        'Economo',
                        style: ScoutTheme.body(
                          size: 12,
                          weight: FontWeight.w800,
                          color: ScoutColors.incomeDark,
                        ),
                      ),
                      const SizedBox(width: 5),
                      Icon(
                        Icons.logout_rounded,
                        size: 14,
                        color: ScoutColors.incomeDark.withValues(alpha: 0.72),
                      ),
                    ],
                  ),
                )
              : ScoutPressButton(
                  onTap: () => _openLoginDialog(currentWolfMood),
                  backgroundColor: ScoutColors.card,
                  borderRadius: 999,
                  shadowDepth: 2,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 11,
                    vertical: 5,
                  ),
                  tooltip: 'Accedi per modificare la cassa',
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.lock_rounded,
                        size: 14,
                        color: ScoutColors.inkMuted,
                      ),
                      const SizedBox(width: 5),
                      Text(
                        'Accedi',
                        style: ScoutTheme.body(
                          size: 12,
                          weight: FontWeight.w800,
                          color: ScoutColors.inkMuted,
                        ),
                      ),
                    ],
                  ),
                ),
        ),
      ],
    );
  }

  Widget _buildReadOnlyBanner(int currentWolfMood) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
      decoration: BoxDecoration(
        color: ScoutColors.paperWarm.withValues(alpha: 0.85),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: ScoutColors.ink.withValues(alpha: 0.22),
          width: 1.8,
        ),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.visibility_outlined,
            size: 17,
            color: ScoutColors.inkMuted,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'Modalità visualizzazione (sola lettura)',
              style: ScoutTheme.body(
                size: 12,
                weight: FontWeight.w700,
                color: ScoutColors.inkMuted,
              ),
            ),
          ),
          MouseRegion(
            cursor: SystemMouseCursors.click,
            child: GestureDetector(
              onTap: () => _openLoginDialog(currentWolfMood),
              child: Text(
                'Sblocca',
                style: ScoutTheme.body(
                  size: 12,
                  weight: FontWeight.w800,
                  color: ScoutColors.income,
                ).copyWith(decoration: TextDecoration.underline),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatusCard({
    required String title,
    required String subtitle,
  }) {
    return Container(
      decoration: ScoutTheme.cardDecoration(),
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 28),
      child: Column(
        children: [
          Text(
            title,
            textAlign: TextAlign.center,
            style: ScoutTheme.display(size: 18, color: ScoutColors.ink),
          ),
          const SizedBox(height: 4),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            style: ScoutTheme.body(
              size: 13,
              weight: FontWeight.w600,
              color: ScoutColors.inkSoft,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMovimentiSection({
    required TransactionList filteredTransactions,
    required Map<String, int> monthCounts,
    required Map<String, double> monthNets,
  }) {
    final hasFilter = _searchQuery.isNotEmpty || _typeFilter != 'tutti';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // RICERCA
        TextField(
          controller: _searchCtrl,
          onChanged: (val) => setState(() => _searchQuery = val),
          style: ScoutTheme.body(size: 14, weight: FontWeight.w700),
          decoration: InputDecoration(
            hintText: 'Cerca voce o nota...',
            isDense: true,
            prefixIcon: const Icon(
              Icons.search_rounded,
              size: 19,
              color: ScoutColors.inkSoft,
            ),
            suffixIcon: _searchQuery.isNotEmpty
                ? IconButton(
                    onPressed: _clearFilters,
                    icon: const Icon(
                      Icons.close_rounded,
                      size: 18,
                      color: ScoutColors.inkMuted,
                    ),
                  )
                : null,
          ),
        ),
        const SizedBox(height: 8),

        // FILTRI RAPIDI (Tutti / Entrate / Uscite)
        Row(
          children: [
            _FilterPill(
              label: 'Tutti',
              selected: _typeFilter == 'tutti',
              onTap: () => _setTypeFilter('tutti'),
            ),
            const SizedBox(width: 6),
            _FilterPill(
              label: 'Entrate',
              selected: _typeFilter == 'entrata',
              onTap: () => _setTypeFilter('entrata'),
            ),
            const SizedBox(width: 6),
            _FilterPill(
              label: 'Uscite',
              selected: _typeFilter == 'uscita',
              onTap: () => _setTypeFilter('uscita'),
            ),
          ],
        ),

        // BARRA ESCI DAL FILTRO
        if (hasFilter) ...[
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: ScoutColors.goldBg,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: ScoutColors.ink, width: 2),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    'Filtro: ${_searchQuery.isNotEmpty ? '"$_searchQuery"' : (_typeFilter == 'entrata' ? 'Solo Entrate' : 'Solo Uscite')}',
                    overflow: TextOverflow.ellipsis,
                    style: ScoutTheme.body(
                      size: 12,
                      weight: FontWeight.w800,
                      color: ScoutColors.ink,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                ScoutPressButton(
                  onTap: _clearFilters,
                  backgroundColor: ScoutColors.card,
                  borderRadius: 9,
                  shadowDepth: 2,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 4,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.close_rounded,
                        size: 14,
                        color: ScoutColors.ink,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        'Esci dal filtro',
                        style: ScoutTheme.body(
                          size: 11,
                          weight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],

        const SizedBox(height: 12),

        // LISTA RICEVUTE CON LINGUETTE MENSILI
        if (filteredTransactions.isEmpty)
          _buildStatusCard(
            title: 'Tutto tace nel taccuino',
            subtitle: _isEconomo
                ? 'Tocca il pulsante + in basso per segnare il primo movimento.'
                : 'Nessun movimento corrisponde ai filtri scelti.',
          )
        else ...[
          if (_isEconomo)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Text(
                'Trascina una ricevuta → modifica · ← elimina',
                textAlign: TextAlign.center,
                style: ScoutTheme.body(
                  size: 11,
                  weight: FontWeight.w700,
                  color: ScoutColors.inkHint,
                ),
              ),
            ),
          for (int i = 0; i < filteredTransactions.length; i++) ...[
            if (_isNewMonth(filteredTransactions, i))
              MonthBookmarkTab(
                monthKey: filteredTransactions[i].monthKey,
                count: monthCounts[filteredTransactions[i].monthKey],
                monthNet: monthNets[filteredTransactions[i].monthKey],
                isFirst: i == 0,
              ),
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: ReceiptTxCard(
                key: ValueKey(filteredTransactions[i].id),
                tx: filteredTransactions[i],
                canEdit: _isEconomo,
                onTap: () => _openReceiptDetail(filteredTransactions[i]),
                onEdit: _openEditTransaction,
                onDelete: _handleDeleteTransaction,
                scrollImpulse: _scrollImpulse,
                index: i,
                showFreshStamp:
                    filteredTransactions[i].id == _freshStampedTxId,
              ),
            ),
          ],
        ],
      ],
    );
  }

  bool _isNewMonth(TransactionList list, int index) {
    final curr = list[index].monthKey;
    if (curr.isEmpty) return false;
    if (index == 0) return true;
    return curr != list[index - 1].monthKey;
  }

  void _setTypeFilter(String value) {
    if (_typeFilter == value) return;
    HapticFeedback.selectionClick();
    setState(() => _typeFilter = value);
  }
}

class _FilterPill extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _FilterPill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        child: GestureDetector(
          onTap: onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 150),
            padding: const EdgeInsets.symmetric(vertical: 8),
            decoration: BoxDecoration(
              color: selected ? ScoutColors.ink : ScoutColors.card,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: ScoutColors.ink, width: 2),
            ),
            child: Text(
              label,
              textAlign: TextAlign.center,
              style: ScoutTheme.body(
                size: 12,
                weight: FontWeight.w800,
                color: selected ? ScoutColors.card : ScoutColors.inkMuted,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Rilegatura cucita verticale lungo il dorso sinistro del Diario di Caccia.
class _NotebookSpineBinding extends StatelessWidget {
  const _NotebookSpineBinding();

  @override
  Widget build(BuildContext context) {
    return const IgnorePointer(
      child: SizedBox(
        width: 11,
        child: CustomPaint(
          painter: _NotebookSpinePainter(),
        ),
      ),
    );
  }
}

class _NotebookSpinePainter extends CustomPainter {
  const _NotebookSpinePainter();

  @override
  void paint(Canvas canvas, Size size) {
    // Leggera ombra della piega di rilegatura
    final spineGradient = LinearGradient(
      colors: [
        ScoutColors.ink.withValues(alpha: 0.14),
        ScoutColors.ink.withValues(alpha: 0.03),
        Colors.transparent,
      ],
      stops: const [0.0, 0.55, 1.0],
    );

    canvas.drawRect(
      Offset.zero & size,
      Paint()..shader = spineGradient.createShader(Offset.zero & size),
    );

    // Linea verticale di piega
    canvas.drawLine(
      const Offset(8.5, 0),
      Offset(8.5, size.height),
      Paint()
        ..color = ScoutColors.ink.withValues(alpha: 0.14)
        ..strokeWidth = 1.0,
    );

    // Punti di cucitura a filo caldo
    final stitchPaint = Paint()
      ..color = ScoutColors.inkMuted.withValues(alpha: 0.34)
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round;

    double y = 14;
    while (y < size.height - 14) {
      canvas.drawLine(Offset(4.5, y), Offset(4.5, y + 7), stitchPaint);
      y += 16;
    }
  }

  @override
  bool shouldRepaint(covariant _NotebookSpinePainter oldDelegate) => false;
}

/// Barra superiore compatta che scende allo scroll mostrando icona, saldo live e lucchetto.
class _StickyBalanceBar extends StatelessWidget {
  final bool visible;
  final double balance;
  final String selectedYear;
  final bool isEconomo;
  final VoidCallback onTapHeader;
  final VoidCallback onAuthAction;

  const _StickyBalanceBar({
    required this.visible,
    required this.balance,
    required this.selectedYear,
    required this.isEconomo,
    required this.onTapHeader,
    required this.onAuthAction,
  });

  @override
  Widget build(BuildContext context) {
    final balanceColor =
        balance < 0 ? ScoutColors.expense : ScoutColors.incomeDark;
    final yearLabel =
        selectedYear == 'tutti' ? 'Tutti gli anni' : 'Anno $selectedYear';

    return IgnorePointer(
      ignoring: !visible,
      child: AnimatedSlide(
        offset: visible ? Offset.zero : const Offset(0, -1.15),
        duration: const Duration(milliseconds: 260),
        curve: Curves.easeOutCubic,
        child: AnimatedOpacity(
          opacity: visible ? 1.0 : 0.0,
          duration: const Duration(milliseconds: 200),
          child: Container(
            decoration: const BoxDecoration(
              boxShadow: [
                BoxShadow(
                  color: ScoutColors.ink,
                  offset: Offset(0, 3),
                ),
              ],
            ),
            child: ClipRect(
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                child: Container(
                  decoration: BoxDecoration(
                    color: ScoutColors.card.withValues(alpha: 0.94),
                    border: const Border(
                      bottom: BorderSide(color: ScoutColors.ink, width: 2),
                    ),
                  ),
                  child: SafeArea(
                    bottom: false,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(14, 8, 14, 9),
                      child: Row(
                        children: [
                          // Icona + Saldo live (tocca per tornare in cima)
                          Expanded(
                            child: MouseRegion(
                              cursor: SystemMouseCursors.click,
                              child: GestureDetector(
                                behavior: HitTestBehavior.opaque,
                                onTap: onTapHeader,
                                child: Row(
                                  children: [
                                    Container(
                                      width: 32,
                                      height: 32,
                                      decoration: BoxDecoration(
                                        color: ScoutColors.paper,
                                        borderRadius: BorderRadius.circular(10),
                                        border: Border.all(
                                          color: ScoutColors.ink,
                                          width: 1.8,
                                        ),
                                      ),
                                      child: ClipRRect(
                                        borderRadius: BorderRadius.circular(8),
                                        child: Image.asset(
                                          'assets/images/icon-512.png',
                                          fit: BoxFit.cover,
                                          errorBuilder: (ctx, err, st) =>
                                              const Icon(
                                            Icons.savings_rounded,
                                            size: 18,
                                            color: ScoutColors.income,
                                          ),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Text(
                                            ScoutHelpers.formatEuro(balance),
                                            overflow: TextOverflow.ellipsis,
                                            style: ScoutTheme.display(
                                              size: 18,
                                              color: balanceColor,
                                              height: 1.05,
                                            ),
                                          ),
                                          Text(
                                            '$yearLabel · Tocca per tornare su',
                                            overflow: TextOverflow.ellipsis,
                                            style: ScoutTheme.body(
                                              size: 10.5,
                                              weight: FontWeight.w700,
                                              color: ScoutColors.inkSoft,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),

                          // Lucchetto Economo rapido
                          ScoutPressButton(
                            onTap: onAuthAction,
                            backgroundColor: isEconomo
                                ? ScoutColors.incomeBg
                                : ScoutColors.paper,
                            borderRadius: 999,
                            shadowDepth: 2,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 5,
                            ),
                            tooltip: isEconomo
                                ? 'Modalità Economo attiva — Tocca per uscire'
                                : 'Accedi come Economo',
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  isEconomo
                                      ? Icons.lock_open_rounded
                                      : Icons.lock_rounded,
                                  size: 14,
                                  color: isEconomo
                                      ? ScoutColors.incomeDark
                                      : ScoutColors.inkMuted,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  isEconomo ? 'Economo' : 'Accedi',
                                  style: ScoutTheme.body(
                                    size: 11.5,
                                    weight: FontWeight.w800,
                                    color: isEconomo
                                        ? ScoutColors.incomeDark
                                        : ScoutColors.inkMuted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
