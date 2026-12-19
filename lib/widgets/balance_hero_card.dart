import 'dart:math' as math;

import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/scout_theme.dart';
import '../utils/scout_helpers.dart';
import 'scout_ui_kit.dart';

typedef YearMenuEntry = PopupMenuEntry<String>;

class BalanceHeroCard extends StatelessWidget {
  final double balance;
  final double totalIncome;
  final double totalExpense;
  final double allTimeBalance;
  final String selectedYear;
  final List<String> availableYears;
  final ValueChanged<String> onYearChanged;
  final VoidCallback onShareWhatsApp;
  final bool copiedWhatsApp;

  /// Widget della mascotte Rive appoggiata sul bordo superiore della card.
  final Widget? wolfMascot;

  /// Incrementalo quando viene registrata un'entrata per far saltare/piovere le monete.
  final int incomeBurstToken;

  const BalanceHeroCard({
    super.key,
    required this.balance,
    required this.totalIncome,
    required this.totalExpense,
    required this.allTimeBalance,
    required this.selectedYear,
    required this.availableYears,
    required this.onYearChanged,
    required this.onShareWhatsApp,
    this.copiedWhatsApp = false,
    this.wolfMascot,
    this.incomeBurstToken = 0,
  });

  @override
  Widget build(BuildContext context) {
    final mood = ScoutHelpers.evaluateMood(balance);
    final hasWolf = wolfMascot != null;

    return Stack(
      clipBehavior: Clip.none,
      alignment: Alignment.topCenter,
      children: [
        Padding(
          padding: EdgeInsets.only(top: hasWolf ? 102 : 0),
          child: _TornReceiptCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // PARTE SUPERIORE: monete fisiche + saldo + timbro
                _BalanceCoinsLayer(
                  balance: balance,
                  incomeBurstToken: incomeBurstToken,
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(
                      16,
                      hasWolf ? 30 : 16,
                      16,
                      16,
                    ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Intestazione + selettore anno scout
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'SALDO CASSA',
                                style: ScoutTheme.body(
                                  size: 11,
                                  weight: FontWeight.w800,
                                  color: ScoutColors.inkSoft,
                                  letterSpacing: 0.9,
                                ),
                              ),
                              _ScoutYearPicker(
                                selectedYear: selectedYear,
                                availableYears: availableYears,
                                onChanged: onYearChanged,
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),

                          // Saldo animato + pulsante Condividi WhatsApp
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              Expanded(
                                child: FittedBox(
                                  fit: BoxFit.scaleDown,
                                  alignment: Alignment.centerLeft,
                                  child: AnimatedEuroText(
                                    value: balance,
                                    haloShadow: true,
                                    style: ScoutTheme.display(
                                      size: 38,
                                      weight: FontWeight.w700,
                                      color: ScoutColors.ink,
                                      height: 1.05,
                                      letterSpacing: -0.6,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 10),
                              ScoutPressButton(
                                onTap: onShareWhatsApp,
                                backgroundColor: ScoutColors.paper,
                                borderRadius: 12,
                                shadowDepth: 3,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 7,
                                ),
                                tooltip: 'Copia riepilogo per WhatsApp',
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      copiedWhatsApp
                                          ? Icons.check_rounded
                                          : Icons.share_rounded,
                                      size: 15,
                                      color: copiedWhatsApp
                                          ? ScoutColors.income
                                          : ScoutColors.ink,
                                    ),
                                    const SizedBox(width: 5),
                                    Text(
                                      copiedWhatsApp ? 'Copiato!' : 'Condividi',
                                      style: ScoutTheme.body(
                                        size: 12,
                                        weight: FontWeight.w800,
                                        color: copiedWhatsApp
                                            ? ScoutColors.income
                                            : ScoutColors.ink,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),

                          if (selectedYear != 'tutti') ...[
                            const SizedBox(height: 4),
                            Text.rich(
                              TextSpan(
                                text: 'Totale cassa (tutti gli anni): ',
                                style: ScoutTheme.body(
                                  size: 12,
                                  weight: FontWeight.w700,
                                  color: ScoutColors.inkSoft,
                                ),
                                children: [
                                  TextSpan(
                                    text: ScoutHelpers.formatEuro(allTimeBalance),
                                    style: ScoutTheme.body(
                                      size: 12,
                                      weight: FontWeight.w800,
                                      color: ScoutColors.ink,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],

                          const SizedBox(height: 12),

                          // Timbro stato cassa leggermente inclinato
                          Transform.rotate(
                            angle: -0.02,
                            alignment: Alignment.centerLeft,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 11,
                                vertical: 5,
                              ),
                              decoration: ScoutTheme.stampDecoration(
                                bgColor: mood.bgColor,
                                inkColor: mood.textColor,
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    mood.icon,
                                    style: const TextStyle(fontSize: 13),
                                  ),
                                  const SizedBox(width: 6),
                                  Flexible(
                                    child: Text(
                                      mood.label,
                                      style: ScoutTheme.body(
                                        size: 12,
                                        weight: FontWeight.w800,
                                        color: mood.textColor,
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

                  // LINEA TRATTEGGIATA DA RICEVUTA
                  const DashedLine(),

                  // PARTE INFERIORE: Entrate & Uscite
                  Container(
                    color: ScoutColors.card,
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                    child: Row(
                      children: [
                        Expanded(
                          child: _SummaryMiniBox(
                            label: 'ENTRATE',
                            amount: totalIncome,
                            prefix: '+',
                            icon: Icons.trending_up_rounded,
                            bgColor: ScoutColors.incomeBg.withValues(alpha: 0.72),
                            accentColor: ScoutColors.income,
                            labelColor: ScoutColors.incomeDark,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _SummaryMiniBox(
                            label: 'USCITE',
                            amount: totalExpense,
                            prefix: '-',
                            icon: Icons.trending_down_rounded,
                            bgColor: ScoutColors.expenseBg.withValues(alpha: 0.78),
                            accentColor: ScoutColors.expense,
                            labelColor: ScoutColors.expenseDark,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),

        // LUPO SCOUT 2.5D APPOGGIATO SOPRA IL BORDO DELLA CARD
        if (hasWolf)
          Positioned(
            top: 0,
            child: SizedBox(
              width: 176,
              height: 140,
              child: wolfMascot,
            ),
          ),
      ],
    );
  }
}

class _ScoutYearPicker extends StatelessWidget {
  final String selectedYear;
  final List<String> availableYears;
  final ValueChanged<String> onChanged;

  const _ScoutYearPicker({
    required this.selectedYear,
    required this.availableYears,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final currentLabel =
        selectedYear == 'tutti' ? 'Tutti gli anni' : 'Anno $selectedYear';

    return PopupMenuButton<String>(
      initialValue: selectedYear,
      tooltip: 'Filtra per anno scout',
      color: ScoutColors.card,
      elevation: 0,
      offset: const Offset(0, 36),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: ScoutColors.ink, width: 2),
      ),
      onSelected: (value) {
        HapticFeedback.selectionClick();
        onChanged(value);
      },
      itemBuilder: (context) {
        final entries = <YearMenuEntry>[];
        for (final yr in availableYears) {
          entries.add(
            PopupMenuItem<String>(
              value: yr,
              child: _YearOptionRow(
                label: 'Anno $yr',
                selected: yr == selectedYear,
              ),
            ),
          );
        }
        entries.add(const PopupMenuDivider(height: 8));
        entries.add(
          PopupMenuItem<String>(
            value: 'tutti',
            child: _YearOptionRow(
              label: 'Tutti gli anni',
              selected: selectedYear == 'tutti',
            ),
          ),
        );
        return entries;
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: ScoutColors.goldBg,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: ScoutColors.ink, width: 2),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              currentLabel,
              style: ScoutTheme.body(
                size: 12,
                weight: FontWeight.w800,
                color: ScoutColors.ink,
              ),
            ),
            const SizedBox(width: 3),
            const Icon(
              Icons.keyboard_arrow_down_rounded,
              size: 16,
              color: ScoutColors.ink,
            ),
          ],
        ),
      ),
    );
  }
}

class _YearOptionRow extends StatelessWidget {
  final String label;
  final bool selected;

  const _YearOptionRow({
    required this.label,
    required this.selected,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: ScoutTheme.body(
              size: 13,
              weight: selected ? FontWeight.w800 : FontWeight.w700,
              color: selected ? ScoutColors.incomeDark : ScoutColors.ink,
            ),
          ),
        ),
        if (selected)
          const Icon(
            Icons.check_rounded,
            size: 16,
            color: ScoutColors.income,
          ),
      ],
    );
  }
}

class _SummaryMiniBox extends StatelessWidget {
  final String label;
  final double amount;
  final String prefix;
  final IconData icon;
  final Color bgColor;
  final Color accentColor;
  final Color labelColor;

  const _SummaryMiniBox({
    required this.label,
    required this.amount,
    required this.prefix,
    required this.icon,
    required this.bgColor,
    required this.accentColor,
    required this.labelColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: accentColor.withValues(alpha: 0.22),
          width: 1.5,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 14, color: labelColor),
              const SizedBox(width: 4),
              Text(
                label,
                style: ScoutTheme.body(
                  size: 11,
                  weight: FontWeight.w800,
                  color: labelColor,
                  letterSpacing: 0.5,
                ),
              ),
            ],
          ),
          const SizedBox(height: 2),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: AnimatedEuroText(
              value: amount,
              prefix: prefix,
              style: ScoutTheme.display(
                size: 18,
                weight: FontWeight.w700,
                color: accentColor,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// =============================================================================
// MOTORE FISICO NATIVO: MONETE RIMBALZANTI + FALENA + PUFF
// =============================================================================

class _BalanceCoinsLayer extends StatefulWidget {
  final double balance;
  final int incomeBurstToken;
  final Widget child;

  const _BalanceCoinsLayer({
    required this.balance,
    required this.incomeBurstToken,
    required this.child,
  });

  @override
  State<_BalanceCoinsLayer> createState() => _BalanceCoinsLayerState();
}

class _BalanceCoinsLayerState extends State<_BalanceCoinsLayer>
    with SingleTickerProviderStateMixin {
  final math.Random _rng = math.Random();
  final ValueNotifier<int> _frameTick = ValueNotifier<int>(0);
  final List<_Coin> _coins = [];
  final List<_Puff> _puffs = [];

  late final Ticker _ticker;
  late final TextPainter _euroGlyph;

  Duration _lastElapsed = Duration.zero;
  double _elapsedSeconds = 0;
  double _lastHapticSeconds = -1;
  Size _area = const Size(320, 165);

  @override
  void initState() {
    super.initState();
    _euroGlyph = TextPainter(
      text: TextSpan(
        text: '€',
        style: ScoutTheme.display(
          size: 14,
          weight: FontWeight.w700,
          color: const Color(0xFF7A5108),
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();

    _syncCoinsForBalance(widget.balance);
    _ticker = createTicker(_onTick)..start();
  }

  @override
  void didUpdateWidget(covariant _BalanceCoinsLayer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.balance != widget.balance) {
      _syncCoinsForBalance(widget.balance);
    }
    if (oldWidget.incomeBurstToken != widget.incomeBurstToken) {
      _triggerIncomeShower();
    }
  }

  @override
  void dispose() {
    _ticker.dispose();
    _frameTick.dispose();
    _euroGlyph.dispose();
    super.dispose();
  }

  _Coin _createCoin(double width, {int index = 0}) {
    final r = 11.0 + _rng.nextDouble() * 4.5;
    final minX = math.max(r + 8, width * 0.42);
    final maxX = math.max(minX + 10, width - r - 8);
    return _Coin(
      x: minX + _rng.nextDouble() * (maxX - minX),
      y: -r - index * 14 - _rng.nextDouble() * 30,
      vx: (_rng.nextDouble() - 0.5) * 90,
      vy: _rng.nextDouble() * 40,
      r: r,
      angle: _rng.nextDouble() * math.pi * 2,
    );
  }

  void _syncCoinsForBalance(double balance) {
    final target = balance <= 0
        ? 0
        : math.min(22, math.max(3, (balance / 45).round() + 2));

    if (_coins.length < target) {
      final toAdd = target - _coins.length;
      for (int i = 0; i < toAdd; i++) {
        _coins.add(_createCoin(_area.width, index: i));
      }
    } else if (_coins.length > target) {
      final removed = _coins.sublist(target);
      _coins.removeRange(target, _coins.length);
      for (final c in removed) {
        for (int i = 0; i < 4; i++) {
          final ang = (math.pi * 2 * i) / 4 + _rng.nextDouble() * 0.6;
          _puffs.add(
            _Puff(
              x: c.x,
              y: c.y,
              vx: math.cos(ang) * (50 + _rng.nextDouble() * 50),
              vy: math.sin(ang) * (50 + _rng.nextDouble() * 50) - 35,
              r: 3.5 + _rng.nextDouble() * 2.5,
              life: 1.0,
            ),
          );
        }
      }
    }
  }

  void _triggerIncomeShower() {
    HapticFeedback.mediumImpact();
    // Fai rimbalzare verso l'alto le monete esistenti e lascia cadere qualche moneta dall'alto
    for (int i = 0; i < _coins.length; i++) {
      final c = _coins[i];
      if (i % 3 == 0) {
        c.y = -c.r - i * 10;
        c.vy = 40 + _rng.nextDouble() * 60;
        c.vx = (_rng.nextDouble() - 0.5) * 140;
      } else {
        c.vy -= 220 + _rng.nextDouble() * 140;
        c.vx += (_rng.nextDouble() - 0.5) * 150;
      }
    }
  }

  void _applyImpulse(Offset localPos, {required bool isTap}) {
    final radius = isTap ? 110.0 : 68.0;
    bool hitAny = false;

    for (final c in _coins) {
      final dx = c.x - localPos.dx;
      final dy = c.y - localPos.dy;
      final dist = math.sqrt(dx * dx + dy * dy);
      if (dist < radius) {
        hitAny = true;
        final force = (1 - dist / radius) * (isTap ? 340 : 190);
        final nx = dist > 1 ? dx / dist : (_rng.nextDouble() - 0.5);
        final ny = dist > 1 ? dy / dist : -1.0;
        c.vx += nx * force;
        c.vy += ny * force - (isTap ? 180 : 65);
      }
    }

    if (hitAny && (_elapsedSeconds - _lastHapticSeconds) > 0.14) {
      _lastHapticSeconds = _elapsedSeconds;
      HapticFeedback.selectionClick();
    }
  }

  void _onTick(Duration elapsed) {
    final dtRaw = (elapsed - _lastElapsed).inMicroseconds / 1000000.0;
    _lastElapsed = elapsed;
    final dt = dtRaw.clamp(0.0, 0.032);
    _elapsedSeconds += dt;

    final w = _area.width;
    final h = _area.height;
    if (w <= 0 || h <= 0) return;

    // Fisica monete
    for (final c in _coins) {
      c.vy += 940 * dt;
      c.x += c.vx * dt;
      c.y += c.vy * dt;
      c.angle += (c.vx * dt) / c.r;

      // Pavimento
      if (c.y + c.r > h - 3) {
        c.y = h - 3 - c.r;
        if (c.vy.abs() > 45) {
          c.vy *= -0.42;
        } else {
          c.vy = 0;
        }
        c.vx *= 0.91;
      }

      // Pareti laterali
      if (c.x - c.r < 4) {
        c.x = 4 + c.r;
        c.vx = c.vx.abs() * 0.55;
      } else if (c.x + c.r > w - 4) {
        c.x = w - 4 - c.r;
        c.vx = -c.vx.abs() * 0.55;
      }
    }

    // Collisioni tra monete (2 passaggi)
    for (int pass = 0; pass < 2; pass++) {
      for (int i = 0; i < _coins.length; i++) {
        for (int j = i + 1; j < _coins.length; j++) {
          final a = _coins[i];
          final b = _coins[j];
          final dx = b.x - a.x;
          final dy = b.y - a.y;
          final dist = math.max(0.001, math.sqrt(dx * dx + dy * dy));
          final minDist = a.r + b.r + 1;

          if (dist < minDist) {
            final overlap = (minDist - dist) * 0.5;
            final nx = dx / dist;
            final ny = dy / dist;
            a.x -= nx * overlap;
            a.y -= ny * overlap;
            b.x += nx * overlap;
            b.y += ny * overlap;

            final rvx = b.vx - a.vx;
            final rvy = b.vy - a.vy;
            final sep = rvx * nx + rvy * ny;
            if (sep < 0) {
              final imp = -0.65 * sep;
              a.vx -= imp * nx;
              a.vy -= imp * ny;
              b.vx += imp * nx;
              b.vy += imp * ny;
            }
          }
        }
      }
    }

    // Nuvolette quando cala il saldo
    for (int i = _puffs.length - 1; i >= 0; i--) {
      final p = _puffs[i];
      p.x += p.vx * dt;
      p.y += p.vy * dt;
      p.life -= dt * 2.4;
      if (p.life <= 0) {
        _puffs.removeAt(i);
      }
    }

    _frameTick.value++;
  }

  @override
  Widget build(BuildContext context) {
    return Listener(
      behavior: HitTestBehavior.translucent,
      onPointerDown: (event) => _applyImpulse(event.localPosition, isTap: true),
      onPointerMove: (event) {
        if (event.buttons > 0) {
          _applyImpulse(event.localPosition, isTap: false);
        }
      },
      child: Stack(
        children: [
          Positioned.fill(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final nextSize = Size(
                  constraints.maxWidth,
                  constraints.maxHeight,
                );
                if (nextSize.width > 0 && nextSize.height > 0) {
                  _area = nextSize;
                }
                return RepaintBoundary(
                  child: CustomPaint(
                    painter: _BalanceCoinsPainter(
                      coins: _coins,
                      puffs: _puffs,
                      showMoth: widget.balance <= 0,
                      euroGlyph: _euroGlyph,
                      getTime: () => _elapsedSeconds,
                      repaint: _frameTick,
                    ),
                  ),
                );
              },
            ),
          ),
          widget.child,
        ],
      ),
    );
  }
}

class _Coin {
  double x;
  double y;
  double vx;
  double vy;
  final double r;
  double angle;

  _Coin({
    required this.x,
    required this.y,
    required this.vx,
    required this.vy,
    required this.r,
    required this.angle,
  });
}

class _Puff {
  double x;
  double y;
  double vx;
  double vy;
  final double r;
  double life;

  _Puff({
    required this.x,
    required this.y,
    required this.vx,
    required this.vy,
    required this.r,
    required this.life,
  });
}

class _BalanceCoinsPainter extends CustomPainter {
  final List<_Coin> coins;
  final List<_Puff> puffs;
  final bool showMoth;
  final TextPainter euroGlyph;
  final double Function() getTime;

  _BalanceCoinsPainter({
    required this.coins,
    required this.puffs,
    required this.showMoth,
    required this.euroGlyph,
    required this.getTime,
    required Listenable repaint,
  }) : super(repaint: repaint);

  @override
  void paint(Canvas canvas, Size size) {
    if (coins.isNotEmpty) {
      // Leggera trasparenza complessiva per massima leggibilità del saldo
      canvas.saveLayer(
        Offset.zero & size,
        Paint()..color = const Color(0xB8FFFFFF),
      );
      for (final c in coins) {
        _drawCoin(canvas, c);
      }
      canvas.restore();
    }

    if (showMoth) {
      _drawMoth(canvas, getTime(), size);
    }

    final puffPaint = Paint()..style = PaintingStyle.fill;
    for (final p in puffs) {
      puffPaint.color = ScoutColors.expense.withValues(
        alpha: (p.life * 0.7).clamp(0.0, 1.0),
      );
      canvas.drawCircle(
        Offset(p.x, p.y),
        p.r * (1.4 - p.life * 0.4),
        puffPaint,
      );
    }
  }

  void _drawCoin(Canvas canvas, _Coin c) {
    canvas.save();
    canvas.translate(c.x, c.y);
    canvas.rotate(c.angle);

    // Corpo moneta
    canvas.drawCircle(
      Offset.zero,
      c.r,
      Paint()..color = ScoutColors.gold,
    );
    canvas.drawCircle(
      Offset.zero,
      c.r,
      Paint()
        ..color = ScoutColors.ink
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.8,
    );

    // Bordo interno
    canvas.drawCircle(
      Offset.zero,
      c.r * 0.72,
      Paint()
        ..color = const Color(0xFFC88D19)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2,
    );

    // Riflesso chiaro
    canvas.drawCircle(
      Offset(-c.r * 0.25, -c.r * 0.25),
      c.r * 0.24,
      Paint()..color = const Color(0xBFFFFAE0),
    );

    // Simbolo € scalato dal TextPainter in cache
    final glyphScale = (c.r * 0.92) / 14.0;
    canvas.save();
    canvas.scale(glyphScale);
    euroGlyph.paint(
      canvas,
      Offset(-euroGlyph.width / 2, -euroGlyph.height / 2 + 0.5),
    );
    canvas.restore();

    canvas.restore();
  }

  void _drawMoth(Canvas canvas, double t, Size size) {
    final mx = size.width * 0.74 + math.sin(t * 1.4) * (size.width * 0.14);
    final my = size.height * 0.56 + math.sin(t * 2.8) * (size.height * 0.18);
    final flap = 0.45 + math.sin(t * 14).abs() * 0.55;

    canvas.save();
    canvas.translate(mx, my);
    canvas.rotate(math.cos(t * 1.4) * 0.25);

    final wingFill = Paint()..color = const Color(0xFFE8DFD0);
    final wingStroke = Paint()
      ..color = ScoutColors.ink
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;

    // Ala sinistra
    canvas.save();
    canvas.translate(-6, -2);
    canvas.rotate(-0.35);
    final leftRect = Rect.fromCenter(
      center: Offset.zero,
      width: 16,
      height: 10 * flap,
    );
    canvas.drawOval(leftRect, wingFill);
    canvas.drawOval(leftRect, wingStroke);
    canvas.restore();

    // Ala destra
    canvas.save();
    canvas.translate(6, -2);
    canvas.rotate(0.35);
    final rightRect = Rect.fromCenter(
      center: Offset.zero,
      width: 16,
      height: 10 * flap,
    );
    canvas.drawOval(rightRect, wingFill);
    canvas.drawOval(rightRect, wingStroke);
    canvas.restore();

    // Corpo
    canvas.drawOval(
      Rect.fromCenter(center: Offset.zero, width: 4.6, height: 13),
      Paint()..color = ScoutColors.inkMuted,
    );

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _BalanceCoinsPainter oldDelegate) {
    return oldDelegate.showMoth != showMoth;
  }
}

// =============================================================================
// CORNICE SCONTRINO STRAPPATO (DENTELLATURA + BORDO CONTINUO + OMBRA SOLIDA)
// =============================================================================

Path _buildTornReceiptPath(Size size) {
  const inset = 1.0;
  const r = 19.0;
  const toothHeight = 7.0;
  const targetToothWidth = 14.0;

  final left = inset;
  final top = inset;
  final right = size.width - inset;
  final bottom = size.height - inset;
  final baseY = bottom - toothHeight;
  final usableWidth = right - left;

  final path = Path()
    ..moveTo(left, top + r)
    ..quadraticBezierTo(left, top, left + r, top)
    ..lineTo(right - r, top)
    ..quadraticBezierTo(right, top, right, top + r)
    ..lineTo(right, baseY);

  final count = math.max(10, (usableWidth / targetToothWidth).round());
  final step = usableWidth / count;

  for (int i = 0; i < count; i++) {
    final xRight = right - i * step;
    final xMid = xRight - step * 0.5;
    final xLeft = xRight - step;
    path.lineTo(xMid, bottom);
    path.lineTo(xLeft, baseY);
  }

  path.close();
  return path;
}

class _TornReceiptCard extends StatelessWidget {
  final Widget child;
  const _TornReceiptCard({required this.child});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 5),
      child: CustomPaint(
        painter: const _TornReceiptShadowPainter(),
        foregroundPainter: const _TornReceiptBorderPainter(),
        child: ClipPath(
          clipper: const _TornReceiptClipper(),
          child: ColoredBox(
            color: ScoutColors.card,
            child: child,
          ),
        ),
      ),
    );
  }
}

class _TornReceiptClipper extends CustomClipper<Path> {
  const _TornReceiptClipper();

  @override
  Path getClip(Size size) => _buildTornReceiptPath(size);

  @override
  bool shouldReclip(covariant _TornReceiptClipper oldClipper) => false;
}

class _TornReceiptShadowPainter extends CustomPainter {
  const _TornReceiptShadowPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final path = _buildTornReceiptPath(size);
    canvas.save();
    canvas.translate(0, 4.5);
    canvas.drawPath(
      path,
      Paint()
        ..color = ScoutColors.ink
        ..style = PaintingStyle.fill,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _TornReceiptShadowPainter oldDelegate) => false;
}

class _TornReceiptBorderPainter extends CustomPainter {
  const _TornReceiptBorderPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final path = _buildTornReceiptPath(size);
    canvas.drawPath(
      path,
      Paint()
        ..color = ScoutColors.ink
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.2
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(covariant _TornReceiptBorderPainter oldDelegate) => false;
}
