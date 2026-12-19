import 'dart:ui';

import 'package:animations/animations.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/scout_theme.dart';

enum ScoutNavTab { movimenti, divisioni }

typedef AddSheetBuilder = Widget Function(
  BuildContext context,
  VoidCallback closeContainer,
);

class FloatingNavPill extends StatelessWidget {
  final ScoutNavTab activeTab;
  final ValueChanged<ScoutNavTab> onChangeTab;
  final bool canAdd;

  /// Quando fornito, il `+` giallo centrale si apre con morphing fisico `OpenContainer`.
  final AddSheetBuilder? addSheetBuilder;

  /// Callback alternativo se non si usa `OpenContainer`.
  final VoidCallback? onAddTap;

  /// Notifica opzionale alla chiusura del foglio `OpenContainer`.
  final VoidCallback? onAddClosed;

  const FloatingNavPill({
    super.key,
    required this.activeTab,
    required this.onChangeTab,
    required this.canAdd,
    this.addSheetBuilder,
    this.onAddTap,
    this.onAddClosed,
  });

  @override
  Widget build(BuildContext context) {
    final isDivisioni = activeTab == ScoutNavTab.divisioni;
    final tabWidth = canAdd ? 114.0 : 126.0;
    final centerGap = canAdd ? 62.0 : 0.0;
    const innerPad = 4.0;
    const borderWidth = 2.0;
    final pillWidth =
        tabWidth * 2 + centerGap + innerPad * 2 + borderWidth * 2;
    final indicatorLeft = isDivisioni
        ? innerPad + tabWidth + centerGap
        : innerPad;

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.only(bottom: 14, left: 12, right: 12),
        child: SizedBox(
          width: pillWidth,
          height: 64,
          child: Stack(
            clipBehavior: Clip.none,
            alignment: Alignment.bottomCenter,
            children: [
              // PILLOLA DI NAVIGAZIONE VETRATA CON BORDO TACCUINO
              Container(
                width: pillWidth,
                height: 50,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: ScoutColors.ink, width: 2),
                  boxShadow: const [
                    BoxShadow(
                      color: ScoutColors.ink,
                      offset: Offset(0, 4),
                    ),
                  ],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(999),
                  child: BackdropFilter(
                    filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                    child: Container(
                      color: ScoutColors.card.withValues(alpha: 0.94),
                      child: Stack(
                        children: [
                          // Indicatore elastico scuro che scivola dietro al +
                          AnimatedPositioned(
                            duration: const Duration(milliseconds: 320),
                            curve: Curves.easeOutBack,
                            left: indicatorLeft,
                            top: innerPad,
                            bottom: innerPad,
                            width: tabWidth,
                            child: Container(
                              decoration: BoxDecoration(
                                color: ScoutColors.ink,
                                borderRadius: BorderRadius.circular(999),
                              ),
                            ),
                          ),

                          // Voci di navigazione
                          Padding(
                            padding: const EdgeInsets.all(innerPad),
                            child: Row(
                              children: [
                                _PillTabButton(
                                  width: tabWidth,
                                  icon: Icons.receipt_long_rounded,
                                  label: 'Movimenti',
                                  selected: !isDivisioni,
                                  onTap: () {
                                    HapticFeedback.selectionClick();
                                    onChangeTab(ScoutNavTab.movimenti);
                                  },
                                ),
                                if (canAdd) SizedBox(width: centerGap),
                                _PillTabButton(
                                  width: tabWidth,
                                  icon: Icons.pie_chart_rounded,
                                  label: 'Divisioni',
                                  selected: isDivisioni,
                                  onTap: () {
                                    HapticFeedback.selectionClick();
                                    onChangeTab(ScoutNavTab.divisioni);
                                  },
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

              // PULSANTE + GIALLO RIALZATO CON MORPHING OpenContainer
              if (canAdd)
                Positioned(
                  top: 0,
                  child: _MorphingAddButton(
                    addSheetBuilder: addSheetBuilder,
                    onFallbackTap: onAddTap,
                    onClosed: onAddClosed,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PillTabButton extends StatelessWidget {
  final double width;
  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _PillTabButton({
    required this.width,
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final fgColor = selected ? ScoutColors.card : ScoutColors.inkMuted;

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: SizedBox(
          width: width,
          height: double.infinity,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 17, color: fgColor),
              const SizedBox(width: 6),
              AnimatedDefaultTextStyle(
                duration: const Duration(milliseconds: 180),
                style: ScoutTheme.body(
                  size: 12,
                  weight: FontWeight.w800,
                  color: fgColor,
                ),
                child: Text(label),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MorphingAddButton extends StatefulWidget {
  final AddSheetBuilder? addSheetBuilder;
  final VoidCallback? onFallbackTap;
  final VoidCallback? onClosed;

  const _MorphingAddButton({
    this.addSheetBuilder,
    this.onFallbackTap,
    this.onClosed,
  });

  @override
  State<_MorphingAddButton> createState() => _MorphingAddButtonState();
}

class _MorphingAddButtonState extends State<_MorphingAddButton> {
  bool _hovered = false;
  bool _pressed = false;

  Widget _buildPlusFace(VoidCallback? trigger) {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => setState(() => _pressed = true),
        onTapUp: (_) => setState(() => _pressed = false),
        onTapCancel: () => setState(() => _pressed = false),
        onTap: () {
          HapticFeedback.mediumImpact();
          trigger?.call();
        },
        child: SizedBox(
          width: 52,
          height: 52,
          child: Center(
            child: AnimatedRotation(
              turns: _hovered ? 0.25 : 0.0,
              duration: const Duration(milliseconds: 220),
              curve: Curves.easeOutBack,
              child: const Icon(
                Icons.add_rounded,
                size: 30,
                color: ScoutColors.ink,
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final offsetY = _pressed ? 3.0 : 0.0;
    final builder = widget.addSheetBuilder;

    return Tooltip(
      message: 'Aggiungi movimento',
      child: SizedBox(
        width: 52,
        height: 56,
        child: Stack(
          clipBehavior: Clip.none,
          alignment: Alignment.topCenter,
          children: [
            // Ombra solida sottostante (resta fissa mentre il bottone affonda)
            Positioned(
              top: 3,
              child: Container(
                width: 52,
                height: 52,
                decoration: const BoxDecoration(
                  color: ScoutColors.ink,
                  shape: BoxShape.circle,
                ),
              ),
            ),

            // Cerchio giallo con bordo: se c'è `addSheetBuilder` fa morphing OpenContainer
            AnimatedPositioned(
              duration: const Duration(milliseconds: 90),
              curve: Curves.easeOut,
              top: offsetY,
              child: builder != null
                  ? OpenContainer(
                      closedElevation: 0,
                      openElevation: 0,
                      closedColor: ScoutColors.gold,
                      openColor: ScoutColors.paper,
                      middleColor: ScoutColors.goldBg,
                      transitionDuration: const Duration(milliseconds: 420),
                      transitionType: ContainerTransitionType.fadeThrough,
                      closedShape: const CircleBorder(
                        side: BorderSide(color: ScoutColors.ink, width: 2),
                      ),
                      openShape: const RoundedRectangleBorder(),
                      onClosed: (_) => widget.onClosed?.call(),
                      closedBuilder: (context, openContainer) =>
                          _buildPlusFace(openContainer),
                      openBuilder: (context, closeContainer) =>
                          builder(context, closeContainer),
                    )
                  : Container(
                      width: 52,
                      height: 52,
                      decoration: BoxDecoration(
                        color: ScoutColors.gold,
                        shape: BoxShape.circle,
                        border: Border.all(color: ScoutColors.ink, width: 2),
                      ),
                      child: _buildPlusFace(widget.onFallbackTap),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
