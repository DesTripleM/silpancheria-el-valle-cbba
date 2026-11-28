import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

abstract final class PaletaSilpancheria {
  static const Color terracota = Color(0xFFC84B31);
  static const Color crema = Color(0xFFFDF8F5);
  static const Color verdeEsmeralda = Color(0xFF16845B);
  static const Color rojoAlerta = Color(0xFFBE3434);
  static const Color tinta = Color(0xFF292522);
  static const Color superficie = Color(0xFFFFFFFF);
}

ThemeData crearTemaAplicacion() {
  final esquema =
      ColorScheme.fromSeed(
        seedColor: PaletaSilpancheria.terracota,
        brightness: Brightness.light,
      ).copyWith(
        primary: PaletaSilpancheria.terracota,
        secondary: PaletaSilpancheria.verdeEsmeralda,
        error: PaletaSilpancheria.rojoAlerta,
        surface: PaletaSilpancheria.crema,
      );
  final familiaPoppins = GoogleFonts.poppins().fontFamily;
  final familiaInter = GoogleFonts.inter().fontFamily;
  final textoBase = ThemeData.light().textTheme.apply(
    fontFamily: familiaPoppins,
  );

  return ThemeData(
    useMaterial3: true,
    colorScheme: esquema,
    scaffoldBackgroundColor: PaletaSilpancheria.crema,
    textTheme: textoBase.copyWith(
      headlineLarge: textoBase.headlineLarge?.copyWith(
        fontFamily: familiaInter,
        fontSize: 30,
        fontWeight: FontWeight.w700,
        color: PaletaSilpancheria.tinta,
      ),
      headlineMedium: textoBase.headlineMedium?.copyWith(
        fontFamily: familiaInter,
        fontSize: 24,
        fontWeight: FontWeight.w700,
        color: PaletaSilpancheria.tinta,
      ),
      titleLarge: textoBase.titleLarge?.copyWith(
        fontFamily: familiaInter,
        fontSize: 19,
        fontWeight: FontWeight.w600,
        color: PaletaSilpancheria.tinta,
      ),
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: PaletaSilpancheria.crema,
      foregroundColor: PaletaSilpancheria.tinta,
      centerTitle: false,
      titleTextStyle: textoBase.titleLarge?.copyWith(
        fontFamily: familiaInter,
        color: PaletaSilpancheria.tinta,
        fontSize: 20,
        fontWeight: FontWeight.w700,
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: PaletaSilpancheria.superficie,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: esquema.outlineVariant),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: esquema.outlineVariant),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(
          color: PaletaSilpancheria.terracota,
          width: 1.5,
        ),
      ),
    ),
    cardTheme: CardThemeData(
      color: PaletaSilpancheria.superficie,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: esquema.outlineVariant.withValues(alpha: 0.55)),
      ),
    ),
  );
}
