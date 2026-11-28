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

    await tester.pumpWidget(const AplicacionPrincipal());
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

  testWidgets('la barra ofrece reinicio y el administrador carga inventario', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1440, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const AplicacionPrincipal());
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.refresh), findsOneWidget);
    expect(find.text('Reiniciar'), findsOneWidget);
    await tester.tap(find.text('Administrador'));
    await tester.pumpAndSettle();

    expect(
      find.textContaining('Stock actual: 2500 g de 2500 g (Mínimo: 1500 g)'),
      findsOneWidget,
    );
    expect(
      find.textContaining('Stock actual: 3500 g de 3500 g (Mínimo: 2000 g)'),
      findsOneWidget,
    );
    expect(
      find.textContaining(
        'Stock actual: 100 unid de 100 unid (Mínimo: 30 unid)',
      ),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('el administrador no desborda en una ventana estrecha', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1000, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const AplicacionPrincipal());
    await tester.pumpAndSettle();
    await tester.tap(find.text('Administrador'));
    await tester.pumpAndSettle();

    expect(find.text('Costos y márgenes en tiempo real'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('el análisis muestra el dashboard de inteligencia', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1440, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const AplicacionPrincipal());
    await tester.pumpAndSettle();
    await tester.tap(find.text('Administrador'));
    await tester.pumpAndSettle();
    final botonAnalisis = find.text('Analizar operación con IA');
    await tester.ensureVisible(botonAnalisis);
    await tester.tap(botonAnalisis);
    await tester.pumpAndSettle();

    expect(find.text('Inteligencia operativa y financiera'), findsOneWidget);
    expect(find.text('Ventas totales'), findsWidgets);
    expect(find.text('Ganancia neta estimada'), findsWidgets);
    expect(find.text('Pérdidas por merma'), findsOneWidget);
    expect(find.text('Ventas por producto'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('administración crea un insumo con su unidad base', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1440, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const AplicacionPrincipal());
    await tester.pumpAndSettle();
    await tester.tap(find.text('Administrador'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('+ Nuevo Ingrediente'));
    await tester.tap(find.text('+ Nuevo Ingrediente'));
    await tester.pumpAndSettle();

    final campos = find.byType(TextFormField);
    await tester.enterText(campos.at(0), 'Queso de prueba');
    await tester.enterText(campos.at(1), 'Lácteos de prueba');
    await tester.enterText(campos.at(2), '0.01');
    await tester.enterText(campos.at(3), '1000');
    await tester.enterText(campos.at(4), '200');
    await tester.tap(find.text('Crear insumo'));
    await tester.pumpAndSettle();

    expect(find.textContaining('INS-14 · Queso de prueba'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('el editor convierte kilogramos a gramos al guardar receta', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1440, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const AplicacionPrincipal());
    await tester.pumpAndSettle();
    await tester.tap(find.text('Administrador'));
    await tester.pumpAndSettle();

    final nombrePlato = find.text('Silpancho Clásico Cochabambino').last;
    await tester.ensureVisible(nombrePlato);
    await tester.tap(nombrePlato);
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Editar Receta'));
    await tester.tap(find.text('Editar Receta'));
    await tester.pumpAndSettle();

    final unidades = find.byType(DropdownButtonFormField<String>);
    await tester.tap(unidades.first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('kg').last);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).first, '1');
    await tester.tap(find.text('Guardar Receta'));
    await tester.pumpAndSettle();

    expect(find.textContaining('Porción: 1000 g'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
