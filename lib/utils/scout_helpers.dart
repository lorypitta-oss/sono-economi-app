import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

/// Stato della cassa per timbri UI e input `mood` (0–3) di ScoutWolfSM.
class CashMood {
  final String label;
  final String icon;
  final int wolfMood; // 0 = al verde, 1 = attenzione, 2 = sereno, 3 = ricca
  final Color textColor;
  final Color bgColor;

  const CashMood({
    required this.label,
    required this.icon,
    required this.wolfMood,
    required this.textColor,
    required this.bgColor,
  });
}

class ScoutHelpers {
  ScoutHelpers._();

  static final NumberFormat _euroFmt = NumberFormat.currency(
    locale: 'it_IT',
    symbol: '€',
    decimalDigits: 2,
  );

  /// Categorie di default allineate al documento Firestore `settings/categories`.
  static const Map<String, List<String>> defaultCategories = {
    'entrata': [
      'Quote cacce',
      'Autofinanziamento',
      'Quote campo',
      'Quota censimento',
      'Donazioni',
      'Altro',
    ],
    'uscita': [
      'Cambusa',
      'Materiale',
      'Trasporti',
      'Sede / Affitto',
      'Attività',
      'Altro',
    ],
  };

  /// Data odierna in formato ISO `YYYY-MM-DD`.
  static String todayIso() {
    final now = DateTime.now();
    final y = now.year.toString();
    final m = now.month.toString().padLeft(2, '0');
    final d = now.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  /// Anno scout (1° settembre – 31 agosto), es. `2026/2027`.
  static String scoutYearFromIso(String isoDate) {
    final chunks = isoDate.split('-');
    final now = DateTime.now();
    final year = chunks.length >= 2 ? (int.tryParse(chunks[0]) ?? now.year) : now.year;
    final month = chunks.length >= 2 ? (int.tryParse(chunks[1]) ?? now.month) : now.month;
    return month >= 9 ? '$year/${year + 1}' : '${year - 1}/$year';
  }

  /// Formatta un importo in valuta italiana (es. `120,50 €`).
  static String formatEuro(num value) => _euroFmt.format(value);

  /// Converte `YYYY-MM-DD` in formato leggibile (es. `19 dic 2026`).
  static String formatDateShort(String isoDate) {
    final parts = isoDate.split('-');
    if (parts.length != 3) return isoDate;
    final day = int.tryParse(parts[2]) ?? 1;
    final month = int.tryParse(parts[1]) ?? 1;
    return '$day ${_shortMonth(month)} ${parts[0]}';
  }

  /// Converte `YYYY-MM` nell'etichetta per le linguette mensili (es. `Dicembre 2026`).
  static String formatMonthTab(String monthKey) {
    final parts = monthKey.split('-');
    if (parts.length != 2) return monthKey;
    final month = int.tryParse(parts[1]) ?? 1;
    return '${_fullMonth(month)} ${parts[0]}';
  }

  /// Restituisce testo, colori e livello `mood` (0–3) del Lupo in base al saldo.
  static CashMood evaluateMood(double balance) {
    if (balance < 0) {
      return const CashMood(
        label: 'Siamo ufficialmente poveri!',
        icon: '🆘',
        wolfMood: 0,
        textColor: Color(0xFFB53D1C),
        bgColor: Color(0xFFFDE7DF),
      );
    }
    if (balance == 0) {
      return const CashMood(
        label: 'Cassa a zero: si parte da capo',
        icon: '🎒',
        wolfMood: 0,
        textColor: Color(0xFF6C5F50),
        bgColor: Color(0xFFEFE7D8),
      );
    }
    if (balance < 50) {
      return const CashMood(
        label: 'Allarme pane e pigne',
        icon: '🌲',
        wolfMood: 1,
        textColor: Color(0xFFB53D1C),
        bgColor: Color(0xFFFDE7DF),
      );
    }
    if (balance < 200) {
      return const CashMood(
        label: 'Si sopravvive con dignità',
        icon: '⛺',
        wolfMood: 1,
        textColor: Color(0xFF8A5D00),
        bgColor: Color(0xFFFDF2CF),
      );
    }
    if (balance < 500) {
      return const CashMood(
        label: 'Cassa serena, cambusa salva',
        icon: '🔥',
        wolfMood: 2,
        textColor: Color(0xFF21543A),
        bgColor: Color(0xFFDFF2E7),
      );
    }
    return const CashMood(
      label: 'Cassa ricca, scatta la torta al campo!',
      icon: '👑',
      wolfMood: 3,
      textColor: Color(0xFF21543A),
      bgColor: Color(0xFFDFF2E7),
    );
  }

  /// Associa un'icona emoji in base al nome della categoria.
  static String emojiForCategory(String category, {required bool isIncome}) {
    final lower = category.toLowerCase();
    for (final entry in _categoryKeywords.entries) {
      if (lower.contains(entry.key)) return entry.value;
    }
    return isIncome ? '💰' : '💸';
  }

  /// Genera il messaggio di riepilogo pronto da copiare su WhatsApp.
  static String buildWhatsAppRecap({
    required String selectedYear,
    required double balance,
    required double totalIncome,
    required double totalExpense,
    required CashMood mood,
  }) {
    final period = selectedYear == 'tutti' ? 'Totale storico' : 'Anno $selectedYear';
    return [
      '🎒 *Sono economi (o poveri?)* — $period',
      '💰 *Saldo:* ${formatEuro(balance)} (${mood.icon} ${mood.label})',
      '📈 Entrate: +${formatEuro(totalIncome)}',
      '📉 Uscite: -${formatEuro(totalExpense)}',
    ].join('\n');
  }

  static const Map<String, String> _categoryKeywords = {
    'cacc': '🐺',
    'autofinanz': '🧁',
    'tort': '🧁',
    'mercat': '🧁',
    'campo': '⛺',
    'tend': '⛺',
    'censiment': '📋',
    'tesser': '📋',
    'donaz': '🎁',
    'regal': '🎁',
    'cambus': '🍝',
    'spes': '🍝',
    'cib': '🍝',
    'material': '🎒',
    'attrezz': '🎒',
    'trasport': '🚌',
    'tren': '🚌',
    'bus': '🚌',
    'sede': '🏠',
    'affitt': '🏠',
    'attivit': '🔥',
    'gioch': '🔥',
  };

  static String _shortMonth(int month) => switch (month) {
        1 => 'gen',
        2 => 'feb',
        3 => 'mar',
        4 => 'apr',
        5 => 'mag',
        6 => 'giu',
        7 => 'lug',
        8 => 'ago',
        9 => 'set',
        10 => 'ott',
        11 => 'nov',
        12 => 'dic',
        _ => '',
      };

  static String _fullMonth(int month) => switch (month) {
        1 => 'Gennaio',
        2 => 'Febbraio',
        3 => 'Marzo',
        4 => 'Aprile',
        5 => 'Maggio',
        6 => 'Giugno',
        7 => 'Luglio',
        8 => 'Agosto',
        9 => 'Settembre',
        10 => 'Ottobre',
        11 => 'Novembre',
        12 => 'Dicembre',
        _ => '',
      };
}
