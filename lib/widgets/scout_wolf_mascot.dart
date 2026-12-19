// ignore_for_file: deprecated_member_use
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:rive/rive.dart';

/// Controller riutilizzabile in tutta l'app per pilotare ScoutWolfSM.
class ScoutWolfController {
  NumberInput? _mood;
  TriggerInput? _onIncome;
  TriggerInput? _onExpense;
  TriggerInput? _onPet;
  BooleanInput? _isHidingEyes;

  double _currentMood = 2;
  bool _currentHiding = false;

  void _attach({
    required NumberInput? mood,
    required TriggerInput? onIncome,
    required TriggerInput? onExpense,
    required TriggerInput? onPet,
    required BooleanInput? isHidingEyes,
  }) {
    _mood = mood;
    _onIncome = onIncome;
    _onExpense = onExpense;
    _onPet = onPet;
    _isHidingEyes = isHidingEyes;

    // Applica subito lo stato corrente appena il file .riv termina il caricamento
    _mood?.value = _currentMood;
    _isHidingEyes?.value = _currentHiding;
  }

  void _detach() {
    _mood = null;
    _onIncome = null;
    _onExpense = null;
    _onPet = null;
    _isHidingEyes = null;
  }

  /// 0 = al verde, 1 = attenzione, 2 = sereno, 3 = cassa ricca
  void setMood(int level) {
    _currentMood = level.clamp(0, 3).toDouble();
    _mood?.value = _currentMood;
  }

  void triggerIncome() => _onIncome?.fire();

  void triggerExpense() => _onExpense?.fire();

  void triggerPet() => _onPet?.fire();

  void setHidingEyes(bool hiding) {
    _currentHiding = hiding;
    _isHidingEyes?.value = hiding;
  }
}

class ScoutWolfMascot extends StatefulWidget {
  final ScoutWolfController controller;
  final double height;
  final VoidCallback? onTapPet;

  const ScoutWolfMascot({
    super.key,
    required this.controller,
    this.height = 220,
    this.onTapPet,
  });

  @override
  State<ScoutWolfMascot> createState() => _ScoutWolfMascotState();
}

class _ScoutWolfMascotState extends State<ScoutWolfMascot> {
  late final FileLoader _fileLoader;

  @override
  void initState() {
    super.initState();
    _fileLoader = FileLoader.fromAsset(
      'assets/rive/scout_wolf.riv',
      riveFactory: Factory.rive,
    );
  }

  @override
  void dispose() {
    widget.controller._detach();
    _fileLoader.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: widget.height,
      width: double.infinity,
      child: GestureDetector(
        behavior: HitTestBehavior.translucent,
        onTap: () {
          HapticFeedback.lightImpact();
          widget.controller.triggerPet();
          widget.onTapPet?.call();
        },
        child: RiveWidgetBuilder(
          fileLoader: _fileLoader,
          artboardSelector: ArtboardSelector.byName('ScoutWolf'),
          stateMachineSelector: StateMachineSelector.byName('ScoutWolfSM'),
          onLoaded: (state) {
            final sm = state.controller.stateMachine;
            widget.controller._attach(
              mood: sm.number('mood'),
              onIncome: sm.trigger('onIncome'),
              onExpense: sm.trigger('onExpense'),
              onPet: sm.trigger('onPet'),
              isHidingEyes: sm.boolean('isHidingEyes'),
            );
          },
          builder: (context, state) => switch (state) {
            RiveLoading() => const Center(
                child: CircularProgressIndicator(color: Color(0xFF2F6F4E)),
              ),
            RiveFailed() => Center(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text(
                    'Errore Rive: ${state.error}',
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Color(0xFFD95D39)),
                  ),
                ),
              ),
            RiveLoaded() => RiveWidget(
                controller: state.controller,
                fit: Fit.contain,
              ),
          },
        ),
      ),
    );
  }
}
