import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:home_widget/home_widget.dart';

class HomeWidgetService {
  static const String _androidProviderName = 'ScoutCashWidgetProvider';

  /// Sincronizza saldo e ultimi 6 movimenti con il widget Home Android
  static Future<void> sync({
    required String formattedBalance,
    required List recentItems,
  }) async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;

    try {
      await HomeWidget.saveWidgetData<String>('balance_text', formattedBalance);
      await HomeWidget.saveWidgetData<String>(
        'recent_tx_json',
        jsonEncode(recentItems.take(6).toList()),
      );
      await HomeWidget.updateWidget(androidName: _androidProviderName);
    } catch (e) {
      debugPrint('Errore sync HomeWidget: $e');
    }
  }

  /// Intercetta il click sul pulsante "+" del widget sia a freddo che ad app aperta
  static StreamSubscription<Uri?> listenAddAction(VoidCallback onAddRequested) {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) {
      return const Stream<Uri?>.empty().listen((_) {});
    }

    // 1. App avviata da zero premendo "+"
    HomeWidget.initiallyLaunchedFromHomeWidget().then((uri) {
      if (uri?.host == 'add') {
        onAddRequested();
      }
    });

    // 2. App già in background portata in primo piano premendo "+"
    return HomeWidget.widgetClicked.listen((uri) {
      if (uri?.host == 'add') {
        onAddRequested();
      }
    });
  }
}
