import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

class ScoutColors {
  ScoutColors._();

  // Carta e inchiostro
  static const Color paper = Color(0xFFF6F1E7);
  static const Color paperWarm = Color(0xFFEFE7D8);
  static const Color card = Color(0xFFFFFDF8);
  static const Color dashedBorder = Color(0xFFDFD5C3);
  static const Color ink = Color(0xFF2B2620);
  static const Color inkMuted = Color(0xFF5A4E41);
  static const Color inkSoft = Color(0xFF6C5F50);
  static const Color inkHint = Color(0xFF857766);

  // Entrate (Verde scout)
  static const Color income = Color(0xFF2F6F4E);
  static const Color incomeDark = Color(0xFF21543A);
  static const Color incomeBg = Color(0xFFDFF2E7);

  // Uscite (Terracotta)
  static const Color expense = Color(0xFFD95D39);
  static const Color expenseDark = Color(0xFFB53D1C);
  static const Color expenseBg = Color(0xFFFDE7DF);

  // Accento / Bottoni (Giallo lupetti)
  static const Color gold = Color(0xFFF2C14E);
  static const Color goldDark = Color(0xFF8A5D00);
  static const Color goldBg = Color(0xFFFDF2CF);
}

class ScoutTheme {
  ScoutTheme._();

  static TextStyle display({
    double size = 20,
    FontWeight weight = FontWeight.w700,
    Color color = ScoutColors.ink,
    double? height,
    double? letterSpacing,
  }) {
    return GoogleFonts.fredoka(
      fontSize: size,
      fontWeight: weight,
      color: color,
      height: height,
      letterSpacing: letterSpacing,
    );
  }

  static TextStyle body({
    double size = 14,
    FontWeight weight = FontWeight.w700,
    Color color = ScoutColors.ink,
    double? height,
    double? letterSpacing,
  }) {
    return GoogleFonts.nunito(
      fontSize: size,
      fontWeight: weight,
      color: color,
      height: height,
      letterSpacing: letterSpacing,
    );
  }

  /// Card stile taccuino (.scout-card)
  static BoxDecoration cardDecoration({
    Color color = ScoutColors.card,
    double radius = 20,
    double shadowOffset = 4,
    Color borderColor = ScoutColors.ink,
  }) {
    return BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(color: borderColor, width: 2),
      boxShadow: [
        BoxShadow(
          color: borderColor,
          offset: Offset(0, shadowOffset),
        ),
      ],
    );
  }

  /// Decorazione ricevuta/foglietto leggermente più snella per la lista movimenti
  static BoxDecoration receiptDecoration({
    Color color = ScoutColors.card,
    double radius = 16,
  }) {
    return BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(color: ScoutColors.ink, width: 2),
      boxShadow: const [
        BoxShadow(
          color: ScoutColors.ink,
          offset: Offset(0, 3),
        ),
      ],
    );
  }

  /// Decorazione timbro ad inchiostro (stato cassa / badge)
  static BoxDecoration stampDecoration({
    required Color bgColor,
    required Color inkColor,
  }) {
    return BoxDecoration(
      color: bgColor,
      borderRadius: BorderRadius.circular(999),
      border: Border.all(color: inkColor.withValues(alpha: 0.45), width: 1.5),
    );
  }

  /// Sfondo carta ripetuta (`assets/images/bg-paper.png`)
  static const BoxDecoration paperBackground = BoxDecoration(
    color: ScoutColors.paper,
    image: DecorationImage(
      image: AssetImage('assets/images/bg-paper.png'),
      repeat: ImageRepeat.repeat,
      scale: 2.0,
      opacity: 0.92,
    ),
  );

  static ThemeData build() {
    final baseText = GoogleFonts.nunitoTextTheme().apply(
      bodyColor: ScoutColors.ink,
      displayColor: ScoutColors.ink,
    );

    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: const BorderSide(color: ScoutColors.ink, width: 2),
    );

    return ThemeData(
      useMaterial3: true,
      scaffoldBackgroundColor: ScoutColors.paper,
      colorScheme: ColorScheme.fromSeed(
        seedColor: ScoutColors.income,
        surface: ScoutColors.paper,
        primary: ScoutColors.income,
        secondary: ScoutColors.gold,
        error: ScoutColors.expense,
      ),
      textTheme: baseText,
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        foregroundColor: ScoutColors.ink,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: ScoutColors.card,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 12,
        ),
        hintStyle: GoogleFonts.nunito(
          fontSize: 14,
          fontWeight: FontWeight.w700,
          color: ScoutColors.inkHint,
        ),
        border: border,
        enabledBorder: border,
        focusedBorder: border.copyWith(
          borderSide: const BorderSide(color: ScoutColors.gold, width: 2.5),
        ),
        errorBorder: border.copyWith(
          borderSide: const BorderSide(color: ScoutColors.expense, width: 2),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: ScoutColors.ink,
        contentTextStyle: GoogleFonts.fredoka(
          color: ScoutColors.card,
          fontSize: 14,
          fontWeight: FontWeight.w600,
        ),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(999),
          side: const BorderSide(color: ScoutColors.ink, width: 2),
        ),
      ),
    );
  }
}
