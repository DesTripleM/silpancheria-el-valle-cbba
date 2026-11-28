import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hackaton/main.dart';
import 'package:hackaton/dominio/entidades/tipo_consulta_offline_ia.dart';
import 'package:hackaton/presentacion/modulos/administrador/pantallas/pantalla_administrador.dart';
import 'package:hackaton/presentacion/modulos/mesero_caja/controladores/controlador_silpancheria.dart';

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

    expect(find.text('Bs 0.00'), findsOneWidget);
    expect(find.text('0 pedidos registrados'), findsOneWidget);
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

  testWidgets(
    'administración registra una merma y la muestra en el historial',
    (tester) async {
      tester.view.physicalSize = const Size(1440, 1200);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(const AplicacionPrincipal());
      await tester.pumpAndSettle();
      await tester.tap(find.text('Administrador'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Control de Mermas y Desperdicios'));
      await tester.ensureVisible(find.text('+ Registrar Merma'));
      await tester.tap(find.text('+ Registrar Merma'));
      await tester.pumpAndSettle();

      final campos = find.byType(TextFormField);
      await tester.enterText(campos.at(0), '15');
      await tester.enterText(campos.at(1), 'Error de cocción');
      await tester.tap(find.text('Registrar Merma'));
      await tester.pumpAndSettle();

      expect(find.textContaining('MER-07 ·'), findsOneWidget);
      expect(find.textContaining('15 g · Error de cocción'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('el análisis abre las consultas locales y su historia', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1440, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final controlador = ControladorSilpancheria();
    addTearDown(controlador.dispose);
    controlador.consultarAnalisisOffline(TipoConsultaOfflineIa.visionFutura);

    await tester.pumpWidget(
      MaterialApp(
        home: AnimatedBuilder(
          animation: controlador,
          builder: (context, _) =>
              Scaffold(body: PantallaAdministrador(controlador: controlador)),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Visión Futura'), findsWidgets);
    expect(find.text('Estado Actual'), findsWidgets);
    expect(find.text('Historia'), findsWidgets);
    await tester.ensureVisible(find.text('Historia'));
    await tester.tap(find.text('Historia'));
    await tester.pumpAndSettle();
    expect(find.text('Dashboard Histórico'), findsWidgets);
    expect(find.text('Ventas por producto'), findsOneWidget);
    expect(find.text('Ventas totales'), findsWidgets);
    expect(find.text('Insumo con mayor merma'), findsWidgets);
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
