import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hackaton/dominio/entidades/pedido.dart';
import 'package:hackaton/dominio/entidades/producto_menu.dart';
import 'package:hackaton/dominio/entidades/tipo_consulta_offline_ia.dart';
import 'package:hackaton/main.dart';
import 'package:hackaton/presentacion/modulos/mesero_caja/controladores/controlador_silpancheria.dart';

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  test('los costos base oficiales de platos se calculan correctamente', () {
    final controlador = ControladorSilpancheria();
    addTearDown(controlador.dispose);

    expect(_costo(controlador, 'PROD-01').toStringAsFixed(2), '11.40');
    expect(_costo(controlador, 'PROD-02').toStringAsFixed(2), '15.40');
    expect(_costo(controlador, 'PROD-03').toStringAsFixed(2), '9.55');
  });

  test('rechaza pedidos que superan el stock y no modifica inventario', () {
    final controlador = ControladorSilpancheria();
    addTearDown(controlador.dispose);
    final stockInicial = controlador.insumos
        .firstWhere((insumo) => insumo.id == 'INS-01')
        .stockActual;
    final pedidosIniciales = controlador.pedidos.length;
    const items = [
      ItemPedido(idProducto: 'PROD-01', cantidad: 18, precioUnitario: 28),
    ];

    expect(
      controlador.validarDisponibilidadPedido(
        modalidad: 'Mesa 1',
        items: items,
      ),
      contains('disponible 2500 g, requerido 2520 g'),
    );
    expect(
      () => controlador.registrarPedido(modalidad: 'Mesa 1', items: items),
      throwsA(
        isA<StateError>().having(
          (error) => error.message.toString(),
          'mensaje',
          contains('disponible 2500 g, requerido 2520 g'),
        ),
      ),
    );

    expect(
      controlador.insumos
          .firstWhere((insumo) => insumo.id == 'INS-01')
          .stockActual,
      stockInicial,
    );
    expect(controlador.pedidos, hasLength(pedidosIniciales));
  });

  test('el progreso conserva el stock inicial y refleja el consumo real', () {
    final controlador = ControladorSilpancheria();
    addTearDown(controlador.dispose);

    controlador.registrarPedido(
      modalidad: 'Mesa 1',
      items: const [
        ItemPedido(idProducto: 'PROD-01', cantidad: 17, precioUnitario: 28),
      ],
    );
    final arroz = controlador.insumos.firstWhere(
      (insumo) => insumo.id == 'INS-02',
    );

    expect(arroz.stockInicial, 5000);
    expect(arroz.stockActual, 2960);
    expect(arroz.stockMinimo, 2000);
  });

  test('los nuevos pedidos usan IDs correlativos cortos', () {
    final controlador = ControladorSilpancheria();
    addTearDown(controlador.dispose);
    expect(controlador.pedidos, isEmpty);
    const items = [
      ItemPedido(idProducto: 'PROD-05', cantidad: 1, precioUnitario: 8),
    ];

    final primerPedido = controlador.registrarPedido(
      modalidad: 'Mesa 1',
      items: items,
    );
    final segundoPedido = controlador.registrarPedido(
      modalidad: 'Mesa 1',
      items: items,
    );

    expect(primerPedido.id, 'PED-1');
    expect(segundoPedido.id, 'PED-2');
  });

  test('el modo offline ofrece sus tres análisis con datos actuales', () {
    final controlador = ControladorSilpancheria();
    addTearDown(controlador.dispose);
    expect(controlador.pedidos, isEmpty);

    controlador.consultarAnalisisOffline(TipoConsultaOfflineIa.visionFutura);
    final vision = controlador.respuestaOffline!;
    controlador.consultarAnalisisOffline(TipoConsultaOfflineIa.estadoActual);
    final estado = controlador.respuestaOffline!;
    controlador.consultarAnalisisOffline(TipoConsultaOfflineIa.historia);
    final historia = controlador.respuestaOffline!;

    expect(vision, contains('VISIÓN FUTURA'));
    expect(vision, contains('Mermas acumuladas'));
    expect(estado, contains('ESTADO ACTUAL'));
    expect(estado, contains('ALERTA FORMAL DE AUDITORÍA'));
    expect(estado, contains('no hay ventas registradas'));
    expect(historia, contains('Veredicto ejecutivo'));
    final metricasHistoricas = controlador.recomendacionActual!;
    expect(metricasHistoricas.ventasTotalesBs, 0);
    expect(metricasHistoricas.diaTope, 'Sin ventas registradas');
    expect(metricasHistoricas.perdidasMermasBs, greaterThan(0));
    expect(metricasHistoricas.productoMayorMargen, isNotEmpty);
    expect(metricasHistoricas.ingredienteMasCaro, isNotEmpty);
  });

  test('registrar merma descuenta stock y actualiza los análisis offline', () {
    final controlador = ControladorSilpancheria();
    addTearDown(controlador.dispose);
    final carneInicial = controlador.insumos.firstWhere(
      (insumo) => insumo.id == 'INS-01',
    );
    final cantidadMermasInicial = controlador.mermas.length;

    expect(
      controlador.registrarMerma(
        idInsumo: 'INS-01',
        cantidadPerdida: carneInicial.stockActual + 1,
        motivo: 'Producto dañado',
      ),
      contains('Stock insuficiente'),
    );
    expect(
      controlador.insumos
          .firstWhere((insumo) => insumo.id == 'INS-01')
          .stockActual,
      carneInicial.stockActual,
    );

    expect(
      controlador.registrarMerma(
        idInsumo: 'INS-01',
        cantidadPerdida: 1000,
        motivo: 'Error de preparación',
      ),
      isNull,
    );
    final carneActualizada = controlador.insumos.firstWhere(
      (insumo) => insumo.id == 'INS-01',
    );
    expect(carneActualizada.stockActual, carneInicial.stockActual - 1000);
    expect(controlador.mermas, hasLength(cantidadMermasInicial + 1));
    expect(controlador.mermas.first.id, 'MER-07');
    expect(controlador.mermas.first.nombreInsumo, carneInicial.nombre);
    expect(controlador.mermas.first.cantidadPerdida, 1000);

    controlador.consultarAnalisisOffline(TipoConsultaOfflineIa.visionFutura);
    expect(
      controlador.respuestaOffline,
      contains('Carne de res (filete para apanar) — 1180 g · Bs 56.64'),
    );
    controlador.consultarAnalisisOffline(TipoConsultaOfflineIa.estadoActual);
    expect(controlador.respuestaOffline, contains('Pérdidas por merma: Bs'));
    controlador.consultarAnalisisOffline(TipoConsultaOfflineIa.historia);
    expect(
      controlador.respuestaOffline,
      contains('Insumo con mayor merma: Carne de res (filete para apanar)'),
    );
    expect(
      controlador.recomendacionActual!.insumoMayorMerma,
      contains('1180 g · Bs 56.64'),
    );
  });

  test(
    'el caso práctico ejecutado paso a paso conserva sus cifras oficiales',
    () {
      final controlador = ControladorSilpancheria();
      addTearDown(controlador.dispose);

      controlador.actualizarPrecioInsumo(
        'INS-01',
        0.0560,
        '56.00 Bs/kg — Alza +16.67% Caso Práctico',
      );
      controlador.registrarPedido(
        modalidad: 'Mesa 3',
        idPersonalizado: 'PED-101',
        items: const [
          ItemPedido(idProducto: 'PROD-01', cantidad: 6, precioUnitario: 28),
          ItemPedido(idProducto: 'PROD-04', cantidad: 4, precioUnitario: 10),
        ],
        estadoInicial: 'Pendiente',
      );
      controlador.registrarPedido(
        modalidad: 'Para llevar',
        idPersonalizado: 'PED-102',
        items: const [
          ItemPedido(idProducto: 'PROD-01', cantidad: 4, precioUnitario: 28),
          ItemPedido(idProducto: 'PROD-03', cantidad: 4, precioUnitario: 22),
          ItemPedido(idProducto: 'PROD-05', cantidad: 2, precioUnitario: 8),
        ],
        estadoInicial: 'En preparación',
      );
      controlador.registrarPedido(
        modalidad: 'Mesa 1',
        idPersonalizado: 'PED-103',
        items: const [
          ItemPedido(idProducto: 'PROD-03', cantidad: 2, precioUnitario: 22),
          ItemPedido(idProducto: 'PROD-04', cantidad: 2, precioUnitario: 10),
          ItemPedido(idProducto: 'PROD-05', cantidad: 2, precioUnitario: 8),
        ],
        estadoInicial: 'Listo',
      );

      final carne = controlador.insumos.firstWhere(
        (insumo) => insumo.id == 'INS-01',
      );
      final naranja = controlador.insumos.firstWhere(
        (insumo) => insumo.id == 'INS-11',
      );
      final soda = controlador.insumos.firstWhere(
        (insumo) => insumo.id == 'INS-12',
      );
      final envases = controlador.insumos.firstWhere(
        (insumo) => insumo.id == 'INS-13',
      );

      expect(carne.stockActual, 440.0);
      expect(carne.estaEnAlerta, isTrue);
      expect(naranja.stockActual, 500.0);
      expect(naranja.estaEnAlerta, isTrue);
      expect(soda.stockActual, 44.0);
      expect(soda.estaEnAlerta, isFalse);
      expect(envases.stockActual, 92.0);

      expect(_costo(controlador, 'PROD-01').toStringAsFixed(2), '12.52');
      expect(_costo(controlador, 'PROD-02').toStringAsFixed(2), '17.00');
      expect(_costo(controlador, 'PROD-03').toStringAsFixed(2), '10.43');
      expect(_margen(controlador, 'PROD-01'), closeTo(55.3, 0.1));
      expect(_margen(controlador, 'PROD-02'), closeTo(51.4, 0.1));
      expect(_margen(controlador, 'PROD-03'), closeTo(52.6, 0.1));
    },
  );

  test('la recomendación IA requiere aprobación humana explícita', () async {
    final controlador = ControladorSilpancheria();
    addTearDown(controlador.dispose);

    await controlador.consultarInteligenciaArtificial();
    final recomendacion = controlador.recomendacionActual;

    expect(recomendacion, isNotNull);
    expect(recomendacion!.titulo.trim(), isNotEmpty);
    expect(recomendacion.planComprasSugerido.trim(), isNotEmpty);
    expect(
      recomendacion.comparacionReglaTradicional,
      contains('Regla Tradicional'),
    );
    expect(recomendacion.aprobadaPorAdmin, isFalse);

    controlador.aprobarRecomendacionIa();

    expect(controlador.recomendacionActual!.aprobadaPorAdmin, isTrue);
  });

  testWidgets('la aplicación carga perfiles y alterna ES / EN sin errores', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const AplicacionPrincipal());
    await tester.pumpAndSettle();
    expect(find.text('Menú del día'), findsOneWidget);

    await tester.tap(find.text('Cocina / Barra'));
    await tester.pumpAndSettle();
    expect(find.text('Pedidos en preparación'), findsOneWidget);

    await tester.tap(find.text('Administrador'));
    await tester.pumpAndSettle();
    expect(find.text('Panel de administración'), findsOneWidget);

    await tester.tap(find.text('ES / EN'));
    await tester.pumpAndSettle();
    expect(find.text('Administration dashboard'), findsOneWidget);

    await tester.tap(find.text('Waiter / Cash'));
    await tester.pumpAndSettle();
    expect(find.text('Today’s menu'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

double _costo(ControladorSilpancheria controlador, String idProducto) {
  final producto = _producto(controlador, idProducto);
  return controlador.calcularCostoPlato(producto);
}

double _margen(ControladorSilpancheria controlador, String idProducto) {
  final producto = _producto(controlador, idProducto);
  return controlador.calcularMargenPorcentaje(producto);
}

ProductoMenu _producto(ControladorSilpancheria controlador, String id) =>
    controlador.menu.firstWhere((producto) => producto.id == id);
