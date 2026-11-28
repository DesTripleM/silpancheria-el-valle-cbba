import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hackaton/main.dart';

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  testWidgets('la app navega entre perfiles y cambia el idioma', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const AplicacionSilpancheria());
    await tester.pumpAndSettle();

    expect(find.text('Silpanchería El Valle — Cochabamba'), findsOneWidget);
    expect(find.text('Menú del día'), findsOneWidget);

    await tester.tap(find.text('Administrador'));
    await tester.pumpAndSettle();
    expect(find.text('Panel de administración'), findsOneWidget);

    await tester.tap(find.text('ES / EN'));
    await tester.pumpAndSettle();
    expect(find.text('Administration dashboard'), findsOneWidget);
    expect(find.text('EN / ES'), findsOneWidget);
  });

  testWidgets('la demo de escritorio muestra las alertas de inventario', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1440, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const AplicacionSilpancheria());
    await tester.pumpAndSettle();
    await tester.tap(find.text('Demo Caso Práctico'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Administrador'));
    await tester.pumpAndSettle();

    expect(find.textContaining('Stock: 440 g'), findsOneWidget);
    expect(find.textContaining('Stock: 500 g'), findsOneWidget);
    expect(find.textContaining('Stock: 92 unid'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
