import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rive/rive.dart';

import 'firebase_options.dart';
import 'screens/diario_home_page.dart';
import 'theme/scout_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  String? startupError;

  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    ).timeout(const Duration(seconds: 8));
  } catch (e, st) {
    startupError = 'Errore Firebase:\n$e\n\n$st';
  }

  if (startupError == null) {
    try {
      await RiveNative.init().timeout(const Duration(seconds: 8));
    } catch (e, st) {
      startupError = 'Errore RiveNative:\n$e\n\n$st';
    }
  }

  runApp(
    startupError != null
        ? _StartupErrorApp(error: startupError)
        : const SonoEconomiApp(),
  );
}

class SonoEconomiApp extends StatelessWidget {
  const SonoEconomiApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Sono Economi',
      debugShowCheckedModeBanner: false,
      theme: ScoutTheme.build(),
      builder: (context, child) =>
          _WebPhoneFrame(child: child ?? const SizedBox.shrink()),
      home: const DiarioHomePage(),
    );
  }
}

class _StartupErrorApp extends StatelessWidget {
  final String error;
  const _StartupErrorApp({required this.error});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      home: Scaffold(
        backgroundColor: const Color(0xFFF6F1E7),
        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: SelectableText(
              error,
              style: const TextStyle(
                color: Color(0xFFB53D1C),
                fontSize: 13,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Mostra l'app dentro una cornice smartphone 412x892 quando gira su Chrome desktop;
/// su Android o schermi stretti lascia tutto a schermo intero.
class _WebPhoneFrame extends StatelessWidget {
  final Widget child;
  const _WebPhoneFrame({required this.child});

  @override
  Widget build(BuildContext context) {
    if (!kIsWeb) return child;
    final mq = MediaQuery.of(context);
    if (mq.size.width <= 500) return child;

    const phoneSize = Size(412, 892);
    return ColoredBox(
      color: const Color(0xFF1E1B18),
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: FittedBox(
            fit: BoxFit.contain,
            child: Container(
              width: phoneSize.width + 16,
              height: phoneSize.height + 16,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(38),
                border: Border.all(
                  color: const Color(0xFF3E3832),
                  width: 8,
                ),
                boxShadow: const [
                  BoxShadow(
                    color: Colors.black54,
                    blurRadius: 32,
                    offset: Offset(0, 14),
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(30),
                child: MediaQuery(
                  data: mq.copyWith(
                    size: phoneSize,
                    padding: const EdgeInsets.only(top: 16, bottom: 16),
                    viewPadding: const EdgeInsets.only(top: 16, bottom: 16),
                  ),
                  child: child,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
