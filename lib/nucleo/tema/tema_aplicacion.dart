import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Paleta de color de sistema de Apple (Human Interface Guidelines).
///
/// Valores exactos para los modos claro y oscuro de iOS / macOS. Los colores
/// que son dinámicos en Apple (cambian entre light/dark) se resuelven al
/// construir cada [ThemeData]; aquí se exponen las constantes base.
abstract final class AppleSystemColors {
  // Acento de sistema (usamos `systemBlue` como referencia; el accent real de
  // la app va aparte, ver [PaletaSilpancheria.terracota]).
  static const Color systemBlue = Color(0xFF007AFF);
  static const Color systemBlueDark = Color(0xFF0A84FF);
  static const Color systemGreen = Color(0xFF34C759);
  static const Color systemGreenDark = Color(0xFF30D158);
  static const Color systemRed = Color(0xFFFF3B30);
  static const Color systemRedDark = Color(0xFFFF453A);
  static const Color systemOrange = Color(0xFFFF9500);
  static const Color systemOrangeDark = Color(0xFFFF9F0A);
  static const Color systemYellow = Color(0xFFFFCC00);
  static const Color systemYellowDark = Color(0xFFFFD60A);
  static const Color systemPurple = Color(0xFFAF52DE);
  static const Color systemPurpleDark = Color(0xFFBF5AF2);
  static const Color systemPink = Color(0xFFFF2D55);
  static const Color systemPinkDark = Color(0xFFFF375F);
  static const Color systemTeal = Color(0xFF30B0C7);
  static const Color systemTealDark = Color(0xFF40C8E0);
  static const Color systemIndigo = Color(0xFF5856D6);
  static const Color systemIndigoDark = Color(0xFF5E5CE6);
  static const Color systemMint = Color(0xFF00C7BE);
  static const Color systemMintDark = Color(0xFF63E6E2);
  static const Color systemCyan = Color(0xFF32ADE6);
  static const Color systemCyanDark = Color(0xFF64D2FF);
  static const Color systemBrown = Color(0xFFA2845E);
  static const Color systemBrownDark = Color(0xFFAC8E68);
  static const Color systemGray = Color(0xFF8E8E93);
  static const Color systemGrayDark = Color(0xFF8E8E93);

  // Etiquetas y separadores (Apple "label" / "separator").
  static const Color label = Color(0xFF000000);
  static const Color labelDark = Color(0xFFFFFFFF);
  static const Color secondaryLabel = Color(0x993C3C43);
  static const Color secondaryLabelDark = Color(0x99EBEBF5);
  static const Color tertiaryLabel = Color(0x4C3C3C43);
  static const Color tertiaryLabelDark = Color(0x4CEBEBF5);
  static const Color quaternaryLabel = Color(0x2D3C3C43);
  static const Color quaternaryLabelDark = Color(0x28EBEBF5);
  static const Color placeholderText = Color(0x4C3C3C43);
  static const Color placeholderTextDark = Color(0x4CEBEBF5);

  // Fondos de sistema. Estilo "grouped inset" de iOS (Settings, listas).
  static const Color systemBackground = Color(0xFFFFFFFF);
  static const Color systemBackgroundDark = Color(0xFF000000);
  static const Color secondarySystemBackground = Color(0xFFF2F2F7);
  static const Color secondarySystemBackgroundDark = Color(0xFF1C1C1E);
  static const Color tertiarySystemBackground = Color(0xFFFFFFFF);
  static const Color tertiarySystemBackgroundDark = Color(0xFF2C2C2E);

  static const Color systemGroupedBackground = Color(0xFFF2F2F7);
  static const Color systemGroupedBackgroundDark = Color(0xFF000000);
  static const Color secondarySystemGroupedBackground = Color(0xFFFFFFFF);
  static const Color secondarySystemGroupedBackgroundDark = Color(0xFF1C1C1E);
  static const Color tertiarySystemGroupedBackground = Color(0xFFF2F2F7);
  static const Color tertiarySystemGroupedBackgroundDark = Color(0xFF2C2C2E);

  // Separadores.
  static const Color separator = Color(0x4A3C3C43);
  static const Color separatorDark = Color(0x99545458);
  static const Color opaqueSeparator = Color(0xFFC6C6C8);
  static const Color opaqueSeparatorDark = Color(0xFF38383A);

  // Rellenos de sistema.
  static const Color systemFill = Color(0x33787880);
  static const Color systemFillDark = Color(0x5C787880);
  static const Color secondarySystemFill = Color(0x29787880);
  static const Color secondarySystemFillDark = Color(0x52787880);
  static const Color tertiarySystemFill = Color(0x1F767680);
  static const Color tertiarySystemFillDark = Color(0x3D767680);
  static const Color quaternarySystemFill = Color(0x14747480);
  static const Color quaternarySystemFillDark = Color(0x2D767680);

  static const Color white = Color(0xFFFFFFFF);
  static const Color black = Color(0xFF000000);
}

/// Paleta de marca de Silpanchería El Valle, expresada con el lenguaje Apple.
///
/// Mantiene los nombres históricos (`terracota`, `verdeEsmeralda`,
/// `rojoAlerta`, ...) para no romper la estructura del proyecto, pero redefine
/// los valores con colores de sistema Apple + un acento de marca propio.
abstract final class PaletaSilpancheria {
  /// Acento de marca ("tint" de Apple). Sustituye a la paleta Material anterior.
  static const Color terracota = Color(0xFFC84B31);

  // Alias histórico del acento.
  static const Color acento = terracota;

  /// Fondo claro de grupo (Apple `systemGroupedBackground` light).
  static const Color crema = AppleSystemColors.systemGroupedBackground;

  /// Texto principal (Apple `label` light).
  static const Color tinta = AppleSystemColors.label;

  /// Superficie de tarjeta/lista (Apple `secondarySystemGroupedBackground`).
  static const Color superficie = AppleSystemColors.secondarySystemGroupedBackground;

  /// Apple `systemGreen`.
  static const Color verdeEsmeralda = AppleSystemColors.systemGreen;

  /// Apple `systemRed`.
  static const Color rojoAlerta = AppleSystemColors.systemPink;

  /// Apple `systemOrange`.
  static const Color naranjaAlerta = AppleSystemColors.systemOrange;
}

/// Paleta de colores de la app **Apple Health / Salud**.
///
/// Apple Health no fija una marca propia: usa fondos Apple neutros, una paleta
/// **pequeña y semántica** de acentos por categoría, color con moderación
/// ("color is data, not decoration"; gris apagado para comparación) y
/// `systemPink` como acento de la app. Apple no publica HEX oficiales para cada
/// categoría; se usan colores de sistema Apple verificados + los anillos de
/// Actividad conocidos. Acento dinámico light/dark.
abstract final class AppleHealthPalette {
  // ==== Colores base y neutros de interfaz (extraídos de Apple Health) ====
  /// Blanco — fondo principal en modo claro.
  static const Color blanco = Color(0xFFFFFFFF);

  /// Gris claro / Gris Atenas — superficies, tarjetas y separadores.
  static const Color grisClaro = Color(0xFFF5F5F7); // Gris Atenas
  static const Color grisClaroSecundario = Color(0xFFE5E5EA);

  /// Gris oscuro / Carbón — superficies y textos en modo oscuro.
  static const Color grisOscuro = Color(0xFF1C1C1E); // Carbón
  static const Color grisOscuroAlt = Color(0xFF1D1D1F);

  // ==== Colores de acento y categorías ====
  /// Rojo / Coral intenso — ícono Apple Salud + métricas de frecuencia
  /// cardíaca / signos vitales. Aquí: acento de app + alertas de inventario.
  static const Color rojoCoral = Color(0xFFFF2D55);

  /// Azul iOS — controles interactivos, enlaces y métricas de actividad o
  /// movimiento. `#0A84FF` (dark) / `#0066CC` (light).
  static const Color azulIOS = Color(0xFF0A84FF);
  static const Color azulIOSLight = Color(0xFF0066CC);

  // Acento histórico (alias).
  static const Color acento = rojoCoral;
  static const Color acentoOscuro = rojoCoral;

  // --- Acentos por categoría / semántica (Apple Health), relevante a la app ---
  static const Color movimiento = azulIOS; // actividad / movimiento
  static const Color ritmoCardiaco = rojoCoral; // vitales / alertas
  static const Color alertaInventario = rojoCoral; // inventario crítico (esta app)
  static const Color operacion = azulIOS; // acciones operativas (esta app)
  static const Color nutricion = AppleSystemColors.systemOrange;
  static const Color positivo = AppleSystemColors.systemGreen;
  static const Color negativo = rojoCoral;
  static const Color advertencia = AppleSystemColors.systemOrange;
  static const Color info = azulIOS;
  /// Gris apagado para periodos de comparación (no color decorativo).
  static const Color comparacion = AppleSystemColors.systemGray;

  // --- Fondos (grupo inset Apple Health) ---
  static const Color fondoClaro = grisClaro;
  static const Color fondoOscuro = grisOscuro;
  static const Color superficieClara = blanco;
  static const Color superficieOscura = grisOscuro;
}

/// Constantes de movimiento estilo Apple (ver WWDC "Designing Fluid
/// Interfaces"). Damping 1.0 = críticamente amortiguado, sin rebote; ~0.8 sólo
/// cuando el gesto aportó momentum. `response` no es "duration".
abstract final class AppleMotion {
  // Defaults de Apple.
  static const Duration muyRapido = Duration(milliseconds: 120);
  static const Duration rapido = Duration(milliseconds: 180);
  static const Duration estandar = Duration(milliseconds: 300);
  static const Duration lento = Duration(milliseconds: 420);

  /// Spring críticamente amortiguado por defecto (sin rebote).
  static const SpringDescription springPorDefecto = SpringDescription(
    mass: 1,
    stiffness: 380,
    damping: 36, // ratio ~1.0
  );

  /// Spring con leve rebote; sólo para movimiento con momentum.
  static const SpringDescription springConRebote = SpringDescription(
    mass: 1,
    stiffness: 380,
    damping: 30, // ratio ~0.8
  );

  /// Curva Apple para transiciones no físicas (fades, cross-fades).
  static const Curve curvaApple = Cubic(0.25, 0.1, 0.25, 1.0);
}

/// Radios de esquina estilo Apple.
abstract final class AppleRadii {
  static const double control = 8.0; // botones, chips
  static const double boton = 10.0;
  static const double tarjeta = 12.0; // inset grouped cells
  static const double grupo = 16.0;
  static const double hoja = 14.0; // alerts / sheets
  static const double dialogo = 14.0;
  static const double capsula = 999.0; // pills / Capsule
}

/// Tokens de "material" translúcido Apple (aproximación de Liquid Glass).
abstract final class AppleMaterials {
  static const double blurBarra = 20.0;
  static const double blurTarjeta = 24.0;
  static const double saturacion = 1.8;

  static Color barraTranslucida(bool oscuro) => oscuro
      ? const Color(0xCC000000)
      : const Color(0xCCF9F9F9);

  static Color barraTranslucidaSutil(bool oscuro) => oscuro
      ? const Color(0x99000000)
      : const Color(0x99F2F2F7);
}

bool _esOscuro(Brightness b) => b == Brightness.dark;

/// Construye el [ThemeData] estilo Apple (Cupertino-first híbrido).
///
/// `brightness` selecciona el esquema Apple light/dark; en `main.dart` se
/// conecta a `ThemeMode.system` para seguir el ajuste del sistema. No cambia
/// ninguna lógica ni flujo; sólo apariencia. La fuente es la del sistema
/// (SF Pro en iOS/macOS); se elimina Poppins/Inter.
ThemeData crearTemaAplicacion({Brightness brightness = Brightness.light}) {
  final oscuro = _esOscuro(brightness);

  // --- Colores Apple Health resueltos para el modo ---
  // Light: blanco #FFFFFF + gris claro/Atenas #F5F5F7. Dark: carbón
  // #1C1C1E / #1D1D1F. Separadores: gris claro #E5E5EA / carbón.
  final fondoGrupo = oscuro
      ? AppleHealthPalette.grisOscuroAlt // #1D1D1F
      : AppleHealthPalette.grisClaro; // #F5F5F7
  final superficie = oscuro
      ? AppleHealthPalette.grisOscuro // #1C1C1E
      : AppleHealthPalette.blanco; // #FFFFFF
  final superficieElevada = oscuro
      ? AppleSystemColors.tertiarySystemGroupedBackgroundDark
      : AppleHealthPalette.grisClaroSecundario;
  final superficieSistema = oscuro
      ? AppleHealthPalette.grisOscuroAlt
      : AppleHealthPalette.blanco;
  final etiqueta = oscuro ? AppleSystemColors.labelDark : AppleSystemColors.label;
  final etiquetaSecundaria = oscuro
      ? AppleSystemColors.secondaryLabelDark
      : AppleSystemColors.secondaryLabel;
  final etiquetaTerciaria = oscuro
      ? AppleSystemColors.tertiaryLabelDark
      : AppleSystemColors.tertiaryLabel;
  final relleno = oscuro
      ? AppleSystemColors.systemFillDark
      : AppleSystemColors.systemFill;
  final rellenoSecundario = oscuro
      ? AppleSystemColors.secondarySystemFillDark
      : AppleSystemColors.secondarySystemFill;
  final separador = oscuro
      ? AppleSystemColors.separatorDark
      : AppleSystemColors.separator;
  final separadorOpaco = oscuro
      ? AppleSystemColors.opaqueSeparatorDark
      : AppleSystemColors.opaqueSeparator;
  final placeholder = oscuro
      ? AppleSystemColors.placeholderTextDark
      : AppleSystemColors.placeholderText;
  final sistemaVerde =
      oscuro ? AppleSystemColors.systemGreenDark : AppleSystemColors.systemGreen;
  final sistemaRojo = AppleHealthPalette.rojoCoral;

  // Paleta extraída de Apple Health + relevante a esta app:
  //  - `primary`/controles interactivos/enlaces + métricas de actividad = Azul iOS
  //    (#0066CC light / #0A84FF dark).
  //  - `rojoCoral` #FF2D55 = ícono Salud + vitales + alerta de inventario.
  //  - `acentoSalud` expuesto; `PaletaSilpancheria.terracota` sigue disponible.
  final accent =
      oscuro ? AppleHealthPalette.azulIOS : AppleHealthPalette.azulIOSLight;
  final accentSuave = accent.withValues(alpha: oscuro ? 0.24 : 0.14);

  // --- Esquema de color estilo Apple sobre base Material 3 ---
  final esquema =
      ColorScheme.fromSeed(seedColor: accent, brightness: brightness).copyWith(
        brightness: brightness,
        // Azul iOS ("tint" Apple Health) para controles interactivos.
        primary: accent,
        onPrimary: AppleSystemColors.white,
        primaryContainer: accentSuave,
        onPrimaryContainer: accent,
        // Apple Health: azul para actividad/movimiento y controles.
        secondary: accent,
        onSecondary: AppleSystemColors.white,
        secondaryContainer: accent.withValues(alpha: oscuro ? 0.22 : 0.14),
        onSecondaryContainer: accent,
        // Apple `systemTeal`/extra; mantiene compatibilidad con usos `tertiary`.
        tertiary:
            oscuro ? AppleSystemColors.systemTealDark : AppleSystemColors.systemTeal,
        onTertiary: AppleSystemColors.white,
        tertiaryContainer: sistemaVerde.withValues(alpha: oscuro ? 0.22 : 0.14),
        onTertiaryContainer: sistemaVerde,
        // Fondos Apple "grouped inset".
        surface: superficie,
        onSurface: etiqueta,
        surfaceDim: oscuro ? const Color(0xFF000000) : const Color(0xFFD1D1D6),
        surfaceBright: oscuro ? superficieElevada : superficieSistema,
        surfaceContainerLowest: oscuro ? const Color(0xFF000000) : superficieSistema,
        surfaceContainerLow: superficie,
        surfaceContainer: superficie,
        surfaceContainerHigh: superficieElevada,
        surfaceContainerHighest:
            oscuro ? const Color(0xFF3A3A3C) : const Color(0xFFE5E5EA),
        onSurfaceVariant: etiquetaSecundaria,
        inverseSurface: oscuro ? const Color(0xFFFFFFFF) : const Color(0xFF1C1C1E),
        onInverseSurface: oscuro ? const Color(0xFF000000) : const Color(0xFFFFFFFF),
        inversePrimary: accent,
        // Errores Apple `systemRed`.
        error: sistemaRojo,
        onError: AppleSystemColors.white,
        errorContainer: sistemaRojo.withValues(alpha: oscuro ? 0.22 : 0.14),
        onErrorContainer: sistemaRojo,
        // Separadores Apple.
        outline: separadorOpaco,
        outlineVariant: separador,
        shadow: const Color(0xFF000000),
        scrim: const Color(0xFF000000),
        surfaceTint: const Color(0x00000000),
        // Compatibilidad con campos "inverse" recientes.
        onPrimaryFixed: AppleSystemColors.white,
        primaryFixed: accent,
        primaryFixedDim: accent,
        onPrimaryFixedVariant: AppleSystemColors.white,
        secondaryFixed: sistemaVerde,
        onSecondaryFixed: AppleSystemColors.white,
        secondaryFixedDim: sistemaVerde,
        onSecondaryFixedVariant: AppleSystemColors.white,
        tertiaryFixed:
            oscuro ? AppleSystemColors.systemTealDark : AppleSystemColors.systemTeal,
        onTertiaryFixed: AppleSystemColors.white,
        tertiaryFixedDim:
            oscuro ? AppleSystemColors.systemTealDark : AppleSystemColors.systemTeal,
        onTertiaryFixedVariant: AppleSystemColors.white,
      );

  // --- Tipografía Apple (SF Pro). Fuente del sistema; tracking por tamaño. ---
  // Sin `fontFamily` => Flutter usa SF en Apple y la fuente del sistema en el
  // resto; NUNCA se embebe Poppins/Inter ni SF Pro sin licencia.
  final texto = ThemeData(brightness: brightness).textTheme;
  final textTheme = texto
      .copyWith(
        displayLarge: texto.displayLarge?.copyWith(
          fontSize: 34,
          fontWeight: FontWeight.w700,
          height: 1.1,
          letterSpacing: -0.4,
          color: etiqueta,
        ),
        displayMedium: texto.displayMedium?.copyWith(
          fontSize: 28,
          fontWeight: FontWeight.w700,
          height: 1.12,
          letterSpacing: -0.3,
          color: etiqueta,
        ),
        displaySmall: texto.displaySmall?.copyWith(
          fontSize: 22,
          fontWeight: FontWeight.w700,
          height: 1.18,
          letterSpacing: -0.2,
          color: etiqueta,
        ),
        headlineLarge: texto.headlineLarge?.copyWith(
          fontSize: 34, // Apple largeTitle
          fontWeight: FontWeight.w700,
          height: 1.12,
          letterSpacing: -0.4,
          color: etiqueta,
        ),
        headlineMedium: texto.headlineMedium?.copyWith(
          fontSize: 28, // Apple title1
          fontWeight: FontWeight.w700,
          height: 1.15,
          letterSpacing: -0.3,
          color: etiqueta,
        ),
        headlineSmall: texto.headlineSmall?.copyWith(
          fontSize: 22, // Apple title2
          fontWeight: FontWeight.w700,
          height: 1.2,
          letterSpacing: -0.2,
          color: etiqueta,
        ),
        titleLarge: texto.titleLarge?.copyWith(
          fontSize: 22, // Apple title2
          fontWeight: FontWeight.w700,
          height: 1.22,
          letterSpacing: -0.2,
          color: etiqueta,
        ),
        titleMedium: texto.titleMedium?.copyWith(
          fontSize: 17, // Apple headline
          fontWeight: FontWeight.w600,
          height: 1.3,
          letterSpacing: -0.2,
          color: etiqueta,
        ),
        titleSmall: texto.titleSmall?.copyWith(
          fontSize: 15, // Apple subhead
          fontWeight: FontWeight.w600,
          height: 1.3,
          letterSpacing: -0.1,
          color: etiqueta,
        ),
        bodyLarge: texto.bodyLarge?.copyWith(
          fontSize: 17, // Apple body
          fontWeight: FontWeight.w400,
          height: 1.4,
          letterSpacing: -0.2,
          color: etiqueta,
        ),
        bodyMedium: texto.bodyMedium?.copyWith(
          fontSize: 16, // Apple callout-ish; denso operativo
          fontWeight: FontWeight.w400,
          height: 1.4,
          letterSpacing: -0.1,
          color: etiqueta,
        ),
        bodySmall: texto.bodySmall?.copyWith(
          fontSize: 13, // Apple footnote
          fontWeight: FontWeight.w400,
          height: 1.35,
          letterSpacing: 0.1,
          color: etiquetaSecundaria,
        ),
        labelLarge: texto.labelLarge?.copyWith(
          fontSize: 17, // Apple button
          fontWeight: FontWeight.w600,
          height: 1.2,
          letterSpacing: -0.2,
          color: etiqueta,
        ),
        labelMedium: texto.labelMedium?.copyWith(
          fontSize: 12, // Apple caption1
          fontWeight: FontWeight.w500,
          height: 1.25,
          letterSpacing: 0.3,
          color: etiquetaSecundaria,
        ),
        labelSmall: texto.labelSmall?.copyWith(
          fontSize: 11, // Apple caption2
          fontWeight: FontWeight.w500,
          height: 1.2,
          letterSpacing: 0.4,
          color: etiquetaTerciaria,
        ),
      )
      .apply(fontFamily: null);

  // --- Movimiento estilo Apple: sin ripple, transición Cupertino, springs ---
  const transicionCupertino = CupertinoPageTransitionsBuilder();
  final pageTransitions = PageTransitionsTheme(
    builders: const {
      TargetPlatform.android: transicionCupertino,
      TargetPlatform.iOS: transicionCupertino,
      TargetPlatform.macOS: transicionCupertino,
      TargetPlatform.linux: transicionCupertino,
      TargetPlatform.windows: transicionCupertino,
      TargetPlatform.fuchsia: transicionCupertino,
    },
  );

  // --- Material translúcido Apple ("Liquid Glass" aproximado) ---
  final barraTranslucida = AppleMaterials.barraTranslucida(oscuro);
  final barraSutil = AppleMaterials.barraTranslucidaSutil(oscuro);

  // Botones Apple: sin sombra, sin ripple, objetivo táctil generoso.
  ButtonStyle appleBoton({
    required Color fondo,
    required Color frente,
    Color? borde,
    BorderRadius? radio,
    EdgeInsets? padding,
  }) {
    return ButtonStyle(
      backgroundColor: WidgetStatePropertyAll(fondo),
      foregroundColor: WidgetStatePropertyAll(frente),
      overlayColor: const WidgetStatePropertyAll(Color(0x00000000)),
      elevation: const WidgetStatePropertyAll(0),
      shadowColor: const WidgetStatePropertyAll(Color(0x00000000)),
      surfaceTintColor: const WidgetStatePropertyAll(Color(0x00000000)),
      shape: WidgetStatePropertyAll(
        RoundedRectangleBorder(
          borderRadius: radio ?? BorderRadius.circular(AppleRadii.boton),
          side: borde != null ? BorderSide(color: borde) : BorderSide.none,
        ),
      ),
      padding: WidgetStatePropertyAll(
        padding ?? const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      ),
      textStyle: const WidgetStatePropertyAll(
        TextStyle(fontSize: 17, fontWeight: FontWeight.w600, letterSpacing: -0.2),
      ),
      animationDuration: AppleMotion.muyRapido,
      visualDensity: VisualDensity.standard,
      tapTargetSize: MaterialTapTargetSize.padded,
    );
  }

  final filledStyle = appleBoton(fondo: accent, frente: AppleSystemColors.white);
  final outlinedStyle = appleBoton(
    fondo: const Color(0x00000000),
    frente: accent,
    borde: separadorOpaco,
  );
  final textStyle = appleBoton(
    fondo: const Color(0x00000000),
    frente: accent,
    radio: BorderRadius.circular(AppleRadii.control),
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
  );

  return ThemeData(
    useMaterial3: true,
    brightness: brightness,
    colorScheme: esquema,
    // Fuente del sistema (SF Pro en Apple). Sin google_fonts.
    fontFamily: null,
    // Apple no tiñe superficies.
    canvasColor: superficieSistema,
    scaffoldBackgroundColor: fondoGrupo,
    disabledColor: etiquetaTerciaria,
    dividerColor: separador,
    shadowColor: const Color(0x33000000),
    // Sin "splash" Material; feedback Apple = cambio de estado instantáneo.
    splashFactory: NoSplash.splashFactory,
    splashColor: const Color(0x00000000),
    highlightColor: const Color(0x00000000),
    hoverColor: oscuro ? const Color(0x14FFFFFF) : const Color(0x0A000000),
    focusColor: oscuro ? const Color(0x1FFFFFFF) : const Color(0x1F000000),
    materialTapTargetSize: MaterialTapTargetSize.padded,
    visualDensity: VisualDensity.standard,
    pageTransitionsTheme: pageTransitions,
    textTheme: textTheme,
    // --- Iconografía Apple: SF Symbols vía CupertinoIcons; trazo fino. ---
    iconTheme: IconThemeData(color: etiqueta, size: 24, opacity: 1.0),
    primaryIconTheme: IconThemeData(color: accent, size: 24),
    // --- Barras / navegación Apple (translúcidas) ---
    appBarTheme: AppBarTheme(
      backgroundColor: barraTranslucida,
      foregroundColor: etiqueta,
      elevation: 0,
      scrolledUnderElevation: 0,
      shadowColor: const Color(0x00000000),
      surfaceTintColor: const Color(0x00000000),
      centerTitle: false,
      titleSpacing: 16,
      titleTextStyle: textTheme.titleLarge?.copyWith(color: etiqueta),
      toolbarTextStyle: textTheme.bodyMedium?.copyWith(color: etiqueta),
      iconTheme: IconThemeData(color: accent, size: 24),
      actionsIconTheme: IconThemeData(color: accent, size: 24),
      systemOverlayStyle: oscuro
          ? const SystemUiOverlayStyle(
              statusBarColor: Color(0x00000000),
              statusBarIconBrightness: Brightness.light,
              statusBarBrightness: Brightness.dark,
            )
          : const SystemUiOverlayStyle(
              statusBarColor: Color(0x00000000),
              statusBarIconBrightness: Brightness.dark,
              statusBarBrightness: Brightness.light,
            ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: barraTranslucida,
      elevation: 0,
      shadowColor: const Color(0x00000000),
      surfaceTintColor: const Color(0x00000000),
      indicatorColor: accentSuave,
      height: 64,
      labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
      labelTextStyle: WidgetStateProperty.resolveWith((states) {
        final selected = states.contains(WidgetState.selected);
        return textTheme.labelSmall?.copyWith(
          fontSize: 11,
          fontWeight:
              selected ? FontWeight.w600 : FontWeight.w500, // Apple tab bar
          letterSpacing: 0.4,
          color: selected ? accent : etiquetaSecundaria,
        );
      }),
      iconTheme: WidgetStateProperty.resolveWith((states) {
        final selected = states.contains(WidgetState.selected);
        return IconThemeData(
          size: 25, // Apple tab bar icons
          color: selected ? accent : etiquetaSecundaria,
        );
      }),
      overlayColor: const WidgetStatePropertyAll(Color(0x00000000)),
    ),
    navigationRailTheme: NavigationRailThemeData(
      backgroundColor: superficie,
      elevation: 0,
      indicatorColor: accentSuave,
      selectedIconTheme: IconThemeData(color: accent),
      unselectedIconTheme: IconThemeData(color: etiquetaSecundaria),
      selectedLabelTextStyle: textTheme.labelMedium?.copyWith(color: accent),
      unselectedLabelTextStyle:
          textTheme.labelMedium?.copyWith(color: etiquetaSecundaria),
    ),
    // --- Tarjetas Apple "inset grouped": sin sombra, esquinas redondeadas ---
    cardTheme: CardThemeData(
      color: superficie,
      elevation: 0,
      shadowColor: const Color(0x00000000),
      surfaceTintColor: const Color(0x00000000),
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppleRadii.tarjeta),
      ),
    ),
    // --- Botones Apple ---
    filledButtonTheme: FilledButtonThemeData(style: filledStyle),
    outlinedButtonTheme: OutlinedButtonThemeData(style: outlinedStyle),
    textButtonTheme: TextButtonThemeData(style: textStyle),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: appleBoton(fondo: superficie, frente: accent),
    ),
    iconButtonTheme: IconButtonThemeData(
      style: ButtonStyle(
        foregroundColor: WidgetStatePropertyAll(accent),
        overlayColor: const WidgetStatePropertyAll(Color(0x00000000)),
        shape: const WidgetStatePropertyAll(CircleBorder()),
        padding: const WidgetStatePropertyAll(EdgeInsets.all(8)),
        minimumSize: const WidgetStatePropertyAll(Size(44, 44)), // objetivo táctil Apple
      ),
    ),
    // --- Campos de texto Apple (rounded rect, relleno sutil) ---
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: rellenoSecundario,
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppleRadii.control),
        borderSide: BorderSide.none,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppleRadii.control),
        borderSide: BorderSide.none,
      ),
      disabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppleRadii.control),
        borderSide: BorderSide.none,
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppleRadii.control),
        borderSide: BorderSide(color: accent, width: 2),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppleRadii.control),
        borderSide: BorderSide(color: sistemaRojo, width: 1.5),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppleRadii.control),
        borderSide: BorderSide(color: sistemaRojo, width: 2),
      ),
      hintStyle: TextStyle(color: placeholder, fontSize: 16),
      labelStyle: TextStyle(color: etiquetaSecundaria, fontSize: 16),
      floatingLabelStyle: TextStyle(color: accent, fontSize: 14),
      prefixIconColor: etiquetaSecundaria,
      suffixIconColor: etiquetaSecundaria,
    ),
    // --- Chips Apple "pill" ---
    chipTheme: ChipThemeData(
      backgroundColor: relleno,
      selectedColor: accentSuave,
      disabledColor: rellenoSecundario,
      checkmarkColor: accent,
      deleteIconColor: etiquetaSecundaria,
      labelStyle: textTheme.labelMedium?.copyWith(color: etiqueta),
      secondaryLabelStyle:
          textTheme.labelMedium?.copyWith(color: etiquetaSecundaria),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      labelPadding: const EdgeInsets.symmetric(horizontal: 4),
      shape: const StadiumBorder(side: BorderSide.none),
      side: BorderSide.none,
      elevation: 0,
      pressElevation: 0,
      shadowColor: const Color(0x00000000),
      surfaceTintColor: const Color(0x00000000),
      brightness: brightness,
      iconTheme: const IconThemeData(size: 16),
    ),
    // --- Diálogos Apple (alerta centrada, esquinas 14, hairline) ---
    dialogTheme: DialogThemeData(
      backgroundColor: oscuro ? const Color(0xFF1C1C1E) : AppleSystemColors.white,
      elevation: 0,
      shadowColor: const Color(0x00000000),
      surfaceTintColor: const Color(0x00000000),
      barrierColor: const Color(0x66000000), // dimming scrim
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppleRadii.dialogo),
      ),
      alignment: Alignment.center,
      titleTextStyle: textTheme.titleLarge?.copyWith(
        fontSize: 17,
        fontWeight: FontWeight.w600,
        letterSpacing: -0.2,
        color: etiqueta,
      ),
      contentTextStyle: textTheme.bodyMedium?.copyWith(
        fontSize: 13,
        color: etiquetaSecundaria,
      ),
      iconColor: accent,
      actionsPadding: const EdgeInsets.all(0),
      insetPadding: const EdgeInsets.symmetric(horizontal: 40, vertical: 24),
    ),
    // --- Snackbar Apple (flotante, redondeada, sutil) ---
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor:
          oscuro ? const Color(0xFF2C2C2E) : const Color(0xFF1C1C1E),
      contentTextStyle:
          textTheme.bodyMedium?.copyWith(color: AppleSystemColors.white, fontSize: 15),
      actionTextColor: oscuro ? AppleSystemColors.systemBlueDark : const Color(0xFF64B5F6),
      disabledActionTextColor: AppleSystemColors.secondaryLabelDark,
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      insetPadding: const EdgeInsets.all(16),
      width: null,
      showCloseIcon: false,
      dismissDirection: DismissDirection.horizontal,
      actionOverflowThreshold: 0.25,
    ),
    // --- Divisores Apple hairline ---
    dividerTheme: DividerThemeData(
      color: separador,
      thickness: 0.5,
      space: 0.5,
      indent: 0,
      endIndent: 0,
    ),
    // --- ExpansionTile Apple ---
    expansionTileTheme: ExpansionTileThemeData(
      backgroundColor: const Color(0x00000000),
      collapsedBackgroundColor: const Color(0x00000000),
      tilePadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      childrenPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      iconColor: etiquetaSecundaria,
      collapsedIconColor: etiquetaSecundaria,
      textColor: etiqueta,
      collapsedTextColor: etiqueta,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppleRadii.tarjeta)),
      collapsedShape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppleRadii.tarjeta)),
      expandedAlignment: Alignment.topLeft,
      expansionAnimationStyle: AnimationStyle(duration: AppleMotion.rapido, curve: AppleMotion.curvaApple),
    ),
    // --- Tooltips Apple ---
    tooltipTheme: TooltipThemeData(
      decoration: BoxDecoration(
        color: oscuro ? const Color(0xFF2C2C2E) : const Color(0xFF1C1C1E),
        borderRadius: BorderRadius.circular(8),
      ),
      textStyle: const TextStyle(color: AppleSystemColors.white, fontSize: 12),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      waitDuration: const Duration(milliseconds: 500),
    ),
    // --- Progress / switch / slider Apple ---
    progressIndicatorTheme: ProgressIndicatorThemeData(
      color: accent,
      linearTrackColor: relleno,
      circularTrackColor: relleno,
    ),
    switchTheme: SwitchThemeData(
      thumbColor: const WidgetStatePropertyAll(AppleSystemColors.white),
      trackColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.selected)) {
          return sistemaVerde; // Apple switch = systemGreen
        }
        return relleno;
      }),
      trackOutlineColor: const WidgetStatePropertyAll(Color(0x00000000)),
      materialTapTargetSize: MaterialTapTargetSize.padded,
    ),
    sliderTheme: SliderThemeData(
      activeTrackColor: accent,
      inactiveTrackColor: relleno,
      thumbColor: accent,
      overlayColor: accent.withValues(alpha: 0.12),
      valueIndicatorColor: accent,
      trackHeight: 4,
    ),
    // --- Selección de texto Apple ---
    textSelectionTheme: TextSelectionThemeData(
      cursorColor: accent,
      selectionColor: accent.withValues(alpha: 0.24),
      selectionHandleColor: accent,
    ),
    // --- Cupertino híbrido: que los widgets Cupertino también usen Apple ---
    cupertinoOverrideTheme: CupertinoThemeData(
      brightness: brightness,
      primaryColor: accent,
      scaffoldBackgroundColor: fondoGrupo,
      barBackgroundColor: barraSutil,
      applyThemeToAll: true,
    ),
    // --- Scrollbar Apple sutil ---
    scrollbarTheme: ScrollbarThemeData(
      thickness: const WidgetStatePropertyAll(3),
      radius: const Radius.circular(2),
      thumbColor: WidgetStatePropertyAll(etiquetaTerciaria),
      trackColor: const WidgetStatePropertyAll(Color(0x00000000)),
      trackBorderColor: const WidgetStatePropertyAll(Color(0x00000000)),
      interactive: true,
    ),
  );
}
