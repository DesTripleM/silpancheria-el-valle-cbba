import 'package:flutter_test/flutter_test.dart';
import 'package:hackaton/dominio/contratos/contrato_ia.dart';
import 'package:hackaton/dominio/entidades/ingrediente_receta.dart';
import 'package:hackaton/dominio/entidades/insumo.dart';
import 'package:hackaton/dominio/entidades/mensaje_chat_ia.dart';
import 'package:hackaton/dominio/entidades/merma.dart';
import 'package:hackaton/dominio/entidades/pedido.dart';
import 'package:hackaton/dominio/entidades/precio_historico.dart';
import 'package:hackaton/dominio/entidades/producto_menu.dart';
import 'package:hackaton/dominio/entidades/recomendacion_ia.dart';
import 'package:hackaton/dominio/entidades/tipo_consulta_offline_ia.dart';
import 'package:hackaton/presentacion/modulos/mesero_caja/controladores/controlador_silpancheria.dart';

void main() {
  test('el controlador registra pedidos con el costo vigente', () {
    final controlador = ControladorSilpancheria();
    addTearDown(controlador.dispose);

    controlador.actualizarPrecioInsumo(
      'INS-01',
      0.0560,
      'Actualización de proveedor',
    );
    final pedido = controlador.registrarPedido(
      modalidad: 'Mesa 3',
      idPersonalizado: 'PED-101',
      items: const [
        ItemPedido(idProducto: 'PROD-01', cantidad: 6, precioUnitario: 28),
        ItemPedido(idProducto: 'PROD-04', cantidad: 4, precioUnitario: 10),
      ],
      estadoInicial: 'Pendiente',
    );

    expect(_stock(controlador, 'INS-01'), 1660);
    expect(_stock(controlador, 'INS-11'), 1500);
    expect(_stock(controlador, 'INS-13'), 100);
    expect(
      controlador.insumos
          .firstWhere((insumo) => insumo.id == 'INS-01')
          .costoUnitario,
      0.0560,
    );
    expect(pedido.id, 'PED-101');
    expect(controlador.pedidos.first.estadoCocina, 'Pendiente');
    expect(controlador.pedidos.first.estadoBarra, 'Pendiente');
  });

  test('un pedido para llevar descuenta envases solo por platos', () {
    final controlador = ControladorSilpancheria();
    addTearDown(controlador.dispose);

    controlador.registrarPedido(
      modalidad: 'Para llevar',
      items: const [
        ItemPedido(idProducto: 'PROD-01', cantidad: 2, precioUnitario: 28),
        ItemPedido(idProducto: 'PROD-04', cantidad: 3, precioUnitario: 10),
      ],
      idPersonalizado: 'PED-TEST',
    );

    expect(_stock(controlador, 'INS-13'), 98);
    expect(_stock(controlador, 'INS-01'), 2220);
    expect(_stock(controlador, 'INS-11'), 2000);
  });

  test('actualizar precio registra historial y cambia el costo de receta', () {
    final controlador = ControladorSilpancheria();
    addTearDown(controlador.dispose);
    final producto = controlador.menu.firstWhere(
      (producto) => producto.id == 'PROD-01',
    );
    final costoInicial = controlador.calcularCostoPlato(producto);
    final historialInicial = controlador.historialPrecios.length;

    controlador.actualizarPrecioInsumo('INS-01', 0.0560, 'Ajuste de prueba');

    expect(
      controlador.calcularCostoPlato(producto),
      closeTo(costoInicial + 140 * 0.008, 0.000001),
    );
    expect(controlador.historialPrecios, hasLength(historialInicial + 1));
    expect(controlador.historialPrecios.first.observacion, 'Ajuste de prueba');
  });

  test(
    'el CRUD de insumos conserva historial y bloquea borrar recetas usadas',
    () {
      final controlador = ControladorSilpancheria();
      addTearDown(controlador.dispose);

      final historialInicial = controlador.historialPrecios.length;
      final insumo = controlador.agregarInsumo(
        nombre: 'Queso fresco',
        unidad: 'g',
        nombreProveedor: 'Lácteos del Valle',
        costoUnitario: 0.025,
        stockInicial: 1200,
        stockMinimo: 300,
      );

      expect(insumo.id, 'INS-14');
      expect(insumo.stockInicial, 1200);
      expect(controlador.historialPrecios, hasLength(historialInicial + 1));
      expect(controlador.historialPrecios.first.idInsumo, 'INS-14');
      expect(
        controlador.eliminarInsumo('INS-01'),
        contains('Silpancho Clásico Cochabambino'),
      );

      controlador.editarInsumo(
        idInsumo: 'INS-14',
        nombre: 'Quesillo fresco',
        unidad: 'g',
        nombreProveedor: 'Lácteos del Valle',
        costoUnitario: 0.03,
        stockActual: 900,
        stockMinimo: 250,
      );
      expect(controlador.insumos.last.nombre, 'Quesillo fresco');
      expect(controlador.insumos.last.stockInicial, 1200);
      expect(controlador.historialPrecios, hasLength(historialInicial + 2));
      expect(controlador.eliminarInsumo('INS-14'), isNull);
      expect(
        controlador.insumos.any((actual) => actual.id == 'INS-14'),
        isFalse,
      );
      expect(
        controlador
            .agregarInsumo(
              nombre: 'Mantequilla',
              unidad: 'g',
              nombreProveedor: 'Lácteos del Valle',
              costoUnitario: 0.04,
              stockInicial: 500,
              stockMinimo: 100,
            )
            .id,
        'INS-15',
      );
    },
  );

  test('actualizar receta recalcula el costo y el margen del producto', () {
    final controlador = ControladorSilpancheria();
    addTearDown(controlador.dispose);

    controlador.actualizarRecetaPlato('PROD-04', const [
      IngredienteReceta(idInsumo: 'INS-01', cantidad: 100),
    ]);
    final producto = controlador.menu.firstWhere(
      (producto) => producto.id == 'PROD-04',
    );

    expect(controlador.calcularCostoPlato(producto), closeTo(4.8, 0.000001));
    expect(
      controlador.calcularMargenPorcentaje(producto),
      closeTo(52, 0.000001),
    );
  });

  test('los estados por área se actualizan de forma independiente', () {
    final controlador = ControladorSilpancheria();
    addTearDown(controlador.dispose);
    controlador.registrarPedido(
      modalidad: 'Mesa 1',
      items: const [
        ItemPedido(idProducto: 'PROD-01', cantidad: 1, precioUnitario: 28),
        ItemPedido(idProducto: 'PROD-04', cantidad: 1, precioUnitario: 10),
      ],
      idPersonalizado: 'PED-ESTADO',
    );

    controlador.cambiarEstadoArea('PED-ESTADO', 'Cocina', 'En preparación');

    expect(controlador.pedidos.first.estadoCocina, 'En preparación');
    expect(controlador.pedidos.first.estadoBarra, 'Pendiente');
  });

  test(
    'el controlador inicia chat Gemini y cambia a consultas offline si falla',
    () async {
      final servicio = _ServicioIaPrueba();
      final controlador = ControladorSilpancheria(servicioIa: servicio);
      addTearDown(controlador.dispose);

      await controlador.consultarInteligenciaArtificial();
      expect(controlador.modoIaEnLinea, isTrue);
      expect(
        controlador.mensajesChatIa.single.contenido,
        contains('Diagnóstico inicial'),
      );

      await controlador.enviarPreguntaChatIa('¿Qué proveedor debo revisar?');
      expect(controlador.mensajesChatIa, hasLength(3));
      expect(
        controlador.mensajesChatIa[1].remitente,
        RemitenteMensajeIa.administrador,
      );
      expect(controlador.mensajesChatIa.last.contenido, 'Respuesta de Gemini');

      servicio.fallarChat = true;
      await controlador.enviarPreguntaChatIa('¿Y si cambia el precio?');
      expect(controlador.modoIaEnLinea, isFalse);
      expect(controlador.mensajeEstadoIa, contains('conexión de prueba'));

      controlador.consultarAnalisisOffline(TipoConsultaOfflineIa.historia);
      expect(controlador.respuestaOffline, contains('respuesta offline'));
    },
  );
}

double _stock(ControladorSilpancheria controlador, String id) =>
    controlador.insumos.firstWhere((insumo) => insumo.id == id).stockActual;

class _ServicioIaPrueba implements ServicioInteligenciaArtificial {
  bool fallarChat = false;

  RecomendacionIa _crearRecomendacion(String origen) => RecomendacionIa(
    titulo: 'Diagnóstico inicial',
    analisisImpacto: 'Diagnóstico inicial contextualizado.',
    planComprasSugerido: 'Revisar el inventario.',
    ajustePreciosSugerido: 'Sin cambios.',
    comparacionReglaTradicional: '',
    origen: origen,
    aprobadaPorAdmin: false,
    ventasTotalesBs: 0,
    gananciasNetasBs: 0,
    perdidasMermasBs: 0,
    diaTope: 'Sin ventas',
    productoMejorVendido: 'Sin ventas',
    productoMenosVendido: 'Sin ventas',
    productoMayorMargen: 'Menú',
    ingredienteMasCaro: 'Sin insumos',
    insumoMayorMerma: 'Sin mermas',
    rankingProductos: const [],
  );

  @override
  Future<RecomendacionIa> generarRecomendacionOperativa({
    required List<Insumo> insumos,
    required List<ProductoMenu> menu,
    required List<Pedido> pedidos,
    required List<RegistroMerma> mermas,
    required List<PrecioHistorico> historialPrecios,
  }) async => _crearRecomendacion('Gemini IA');

  @override
  Future<String> responderEnChat({
    required String pregunta,
    required List<MensajeChatIa> historial,
    required List<Insumo> insumos,
    required List<ProductoMenu> menu,
    required List<Pedido> pedidos,
    required List<RegistroMerma> mermas,
    required List<PrecioHistorico> historialPrecios,
  }) async {
    if (fallarChat) {
      throw const FalloServicioIa('Se perdió la conexión de prueba.');
    }
    return 'Respuesta de Gemini';
  }

  @override
  String generarConsultaOffline({
    required TipoConsultaOfflineIa consulta,
    required List<Insumo> insumos,
    required List<ProductoMenu> menu,
    required List<Pedido> pedidos,
    required List<RegistroMerma> mermas,
    required List<PrecioHistorico> historialPrecios,
  }) => 'respuesta offline: ${consulta.name}';

  @override
  RecomendacionIa generarRecomendacionOffline({
    required List<Insumo> insumos,
    required List<ProductoMenu> menu,
    required List<Pedido> pedidos,
    required List<RegistroMerma> mermas,
    required List<PrecioHistorico> historialPrecios,
  }) => _crearRecomendacion('Motor Local Offline');
}
