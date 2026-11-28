import 'package:flutter/foundation.dart';

import '../../../../datos/fuentes_datos/datos_semilla_silpancheria.dart';
import '../../../../datos/repositorios/servicio_ia_hibrido.dart';
import '../../../../dominio/contratos/contrato_ia.dart';
import '../../../../dominio/entidades/insumo.dart';
import '../../../../dominio/entidades/merma.dart';
import '../../../../dominio/entidades/pedido.dart';
import '../../../../dominio/entidades/precio_historico.dart';
import '../../../../dominio/entidades/producto_menu.dart';
import '../../../../dominio/entidades/recomendacion_ia.dart';

class ControladorSilpancheria extends ChangeNotifier {
  ControladorSilpancheria({ServicioInteligenciaArtificial? servicioIa})
    : _servicioIa = servicioIa ?? ServicioIaHibrido(),
      _servicioIaPropio = servicioIa == null {
    _cargarDatosIniciales();
  }

  final ServicioInteligenciaArtificial _servicioIa;
  final bool _servicioIaPropio;

  List<Insumo> _insumos = [];
  List<ProductoMenu> _menu = [];
  List<Pedido> _pedidos = [];
  List<RegistroMerma> _mermas = [];
  List<PrecioHistorico> _historialPrecios = [];
  RecomendacionIa? _recomendacionActual;
  bool _cargandoIa = false;
  bool _esIngles = false;

  List<Insumo> get insumos => List.unmodifiable(_insumos);
  List<ProductoMenu> get menu => List.unmodifiable(_menu);
  List<Pedido> get pedidos => List.unmodifiable(_pedidos);
  List<RegistroMerma> get mermas => List.unmodifiable(_mermas);
  List<PrecioHistorico> get historialPrecios =>
      List.unmodifiable(_historialPrecios);
  RecomendacionIa? get recomendacionActual => _recomendacionActual;
  bool get cargandoIa => _cargandoIa;
  bool get esIngles => _esIngles;

  @override
  void dispose() {
    if (_servicioIaPropio && _servicioIa is ServicioIaHibrido) {
      _servicioIa.cerrar();
    }
    super.dispose();
  }

  void alternarIdioma() {
    _esIngles = !_esIngles;
    notifyListeners();
  }

  double calcularCostoPlato(ProductoMenu producto) {
    return producto.receta.fold<double>(0, (total, ingrediente) {
      final insumo = _buscarInsumo(ingrediente.idInsumo);
      return total + ingrediente.cantidad * insumo.costoUnitario;
    });
  }

  double calcularMargenPorcentaje(ProductoMenu producto) {
    if (producto.precioVenta <= 0) {
      throw ArgumentError.value(
        producto.precioVenta,
        'precioVenta',
        'El precio de venta debe ser mayor que cero.',
      );
    }
    final costo = calcularCostoPlato(producto);
    return ((producto.precioVenta - costo) / producto.precioVenta) * 100;
  }

  String? validarDisponibilidadPedido({
    required String modalidad,
    required List<ItemPedido> items,
  }) {
    final consumoPorInsumo = _calcularConsumoPedido(modalidad, items);
    return _mensajeStockInsuficiente(consumoPorInsumo);
  }

  void actualizarPrecioInsumo(
    String idInsumo,
    double nuevoCostoUnitario,
    String observacion,
  ) {
    if (!nuevoCostoUnitario.isFinite || nuevoCostoUnitario < 0) {
      throw ArgumentError.value(
        nuevoCostoUnitario,
        'nuevoCostoUnitario',
        'El costo debe ser un numero finito no negativo.',
      );
    }
    final insumo = _buscarInsumo(idInsumo);
    _insumos = _insumos
        .map(
          (actual) => actual.id == idInsumo
              ? _copiarInsumo(actual, costoUnitario: nuevoCostoUnitario)
              : actual,
        )
        .toList();
    _historialPrecios = [
      PrecioHistorico(
        id: 'PH-${DateTime.now().microsecondsSinceEpoch}',
        idInsumo: idInsumo,
        idProveedor: insumo.idProveedor,
        fecha: DateTime.now(),
        precioUnitario: nuevoCostoUnitario,
        unidad: insumo.unidad,
        observacion: observacion,
      ),
      ..._historialPrecios,
    ];
    _recomendacionActual = null;
    notifyListeners();
  }

  Pedido registrarPedido({
    required String modalidad,
    required List<ItemPedido> items,
    String? idPersonalizado,
    String estadoInicial = 'Pendiente',
  }) {
    const modalidadesValidas = {
      'Mesa 1',
      'Mesa 2',
      'Mesa 3',
      'Mesa 4',
      'Para llevar',
    };
    if (!modalidadesValidas.contains(modalidad)) {
      throw ArgumentError.value(modalidad, 'modalidad');
    }
    if (items.isEmpty) {
      throw ArgumentError.value(items, 'items', 'El pedido debe tener items.');
    }
    for (final item in items) {
      if (!item.cantidad.isFinite || item.cantidad <= 0) {
        throw ArgumentError.value(item.cantidad, 'cantidad');
      }
      if (!item.precioUnitario.isFinite || item.precioUnitario < 0) {
        throw ArgumentError.value(item.precioUnitario, 'precioUnitario');
      }
    }

    final consumoPorInsumo = _calcularConsumoPedido(modalidad, items);
    final errorStock = _mensajeStockInsuficiente(consumoPorInsumo);
    if (errorStock != null) {
      throw StateError(errorStock);
    }

    final fechaHora = DateTime.now();
    final pedido = Pedido(
      id: idPersonalizado ?? 'PED-${_siguienteNumeroPedido()}',
      fechaHora: fechaHora,
      modalidad: modalidad,
      items: List.unmodifiable(items),
      estadoCocina: estadoInicial,
      estadoBarra: estadoInicial,
    );
    _insumos = _insumos
        .map(
          (insumo) => _copiarInsumo(
            insumo,
            stockActual:
                insumo.stockActual - (consumoPorInsumo[insumo.id] ?? 0),
          ),
        )
        .toList();
    _pedidos = [pedido, ..._pedidos];
    _recomendacionActual = null;
    notifyListeners();
    return pedido;
  }

  int _siguienteNumeroPedido() {
    var mayorNumero = 0;
    final patronIdPedido = RegExp(r'^PED-(\d+)$');
    for (final pedido in _pedidos) {
      final coincidencia = patronIdPedido.firstMatch(pedido.id);
      final numero = int.tryParse(coincidencia?.group(1) ?? '');
      if (numero != null && numero > mayorNumero) {
        mayorNumero = numero;
      }
    }
    return mayorNumero + 1;
  }

  Map<String, double> _calcularConsumoPedido(
    String modalidad,
    List<ItemPedido> items,
  ) {
    final consumoPorInsumo = <String, double>{};
    var cantidadEnvases = 0.0;
    for (final item in items) {
      final producto = _buscarProducto(item.idProducto);
      for (final ingrediente in producto.receta) {
        consumoPorInsumo.update(
          ingrediente.idInsumo,
          (cantidad) => cantidad + ingrediente.cantidad * item.cantidad,
          ifAbsent: () => ingrediente.cantidad * item.cantidad,
        );
      }
      if (modalidad == 'Para llevar' && producto.categoria == 'Platos') {
        cantidadEnvases += item.cantidad;
      }
    }
    if (cantidadEnvases > 0) {
      if (!_insumos.any((insumo) => insumo.id == 'INS-13')) {
        throw StateError('No se encontro el insumo de envases INS-13.');
      }
      consumoPorInsumo.update(
        'INS-13',
        (cantidad) => cantidad + cantidadEnvases,
        ifAbsent: () => cantidadEnvases,
      );
    }
    return consumoPorInsumo;
  }

  String? _mensajeStockInsuficiente(Map<String, double> consumoPorInsumo) {
    final insuficientes = _insumos.where((insumo) {
      return (consumoPorInsumo[insumo.id] ?? 0) > insumo.stockActual;
    }).map((insumo) {
      final requerido = consumoPorInsumo[insumo.id]!;
      return 'Stock insuficiente de ${insumo.nombre}: '
          'disponible ${_formatearCantidad(insumo.stockActual)} '
          '${insumo.unidad}, requerido ${_formatearCantidad(requerido)} '
          '${insumo.unidad}';
    }).toList();
    return insuficientes.isEmpty ? null : insuficientes.join('\n');
  }

  String _formatearCantidad(double cantidad) {
    if (cantidad == cantidad.roundToDouble()) {
      return cantidad.toStringAsFixed(0);
    }
    return cantidad.toStringAsFixed(2).replaceFirst(RegExp(r'0+$'), '')
        .replaceFirst(RegExp(r'\.$'), '');
  }

  void cambiarEstadoArea(String idPedido, String area, String nuevoEstado) {
    if (area != 'Cocina' && area != 'Barra') {
      throw ArgumentError.value(area, 'area');
    }
    var encontrado = false;
    _pedidos = _pedidos.map((pedido) {
      if (pedido.id != idPedido) {
        return pedido;
      }
      encontrado = true;
      return Pedido(
        id: pedido.id,
        fechaHora: pedido.fechaHora,
        modalidad: pedido.modalidad,
        items: pedido.items,
        estadoCocina: area == 'Cocina' ? nuevoEstado : pedido.estadoCocina,
        estadoBarra: area == 'Barra' ? nuevoEstado : pedido.estadoBarra,
      );
    }).toList();
    if (!encontrado) {
      throw StateError('No se encontro el pedido $idPedido.');
    }
    notifyListeners();
  }

  Future<void> consultarInteligenciaArtificial() async {
    if (_cargandoIa) {
      return;
    }
    _cargandoIa = true;
    notifyListeners();
    try {
      _recomendacionActual = await _servicioIa.generarRecomendacionOperativa(
        insumos: insumos,
        menu: menu,
        pedidos: pedidos,
        mermas: mermas,
        historialPrecios: historialPrecios,
      );
      notifyListeners();
    } finally {
      _cargandoIa = false;
      notifyListeners();
    }
  }

  void aprobarRecomendacionIa() {
    final actual = _recomendacionActual;
    if (actual == null) {
      throw StateError('No hay una recomendacion de IA para aprobar.');
    }
    if (actual.aprobadaPorAdmin) {
      return;
    }
    _recomendacionActual = RecomendacionIa(
      titulo: actual.titulo,
      analisisImpacto: actual.analisisImpacto,
      planComprasSugerido: actual.planComprasSugerido,
      ajustePreciosSugerido: actual.ajustePreciosSugerido,
      comparacionReglaTradicional: actual.comparacionReglaTradicional,
      origen: actual.origen,
      aprobadaPorAdmin: true,
    );
    notifyListeners();
  }

  void ejecutarEscenarioDemoOficial() {
    reiniciarDatosIniciales();
    actualizarPrecioInsumo(
      'INS-01',
      0.0560,
      '56.00 Bs/kg — Alza +16.67% Caso Práctico',
    );
    registrarPedido(
      modalidad: 'Mesa 3',
      idPersonalizado: 'PED-101',
      items: const [
        ItemPedido(idProducto: 'PROD-01', cantidad: 6, precioUnitario: 28.00),
        ItemPedido(idProducto: 'PROD-04', cantidad: 4, precioUnitario: 10.00),
      ],
      estadoInicial: 'Pendiente',
    );
    registrarPedido(
      modalidad: 'Para llevar',
      idPersonalizado: 'PED-102',
      items: const [
        ItemPedido(idProducto: 'PROD-01', cantidad: 4, precioUnitario: 28.00),
        ItemPedido(idProducto: 'PROD-03', cantidad: 4, precioUnitario: 22.00),
        ItemPedido(idProducto: 'PROD-05', cantidad: 2, precioUnitario: 8.00),
      ],
      estadoInicial: 'En preparación',
    );
    registrarPedido(
      modalidad: 'Mesa 1',
      idPersonalizado: 'PED-103',
      items: const [
        ItemPedido(idProducto: 'PROD-03', cantidad: 2, precioUnitario: 22.00),
        ItemPedido(idProducto: 'PROD-04', cantidad: 2, precioUnitario: 10.00),
        ItemPedido(idProducto: 'PROD-05', cantidad: 2, precioUnitario: 8.00),
      ],
      estadoInicial: 'Listo',
    );
  }

  void reiniciarDatosIniciales() {
    _cargarDatosIniciales();
    notifyListeners();
  }

  Insumo _buscarInsumo(String id) {
    for (final insumo in _insumos) {
      if (insumo.id == id) {
        return insumo;
      }
    }
    throw StateError('No se encontro el insumo $id.');
  }

  ProductoMenu _buscarProducto(String id) {
    for (final producto in _menu) {
      if (producto.id == id) {
        return producto;
      }
    }
    throw StateError('No se encontro el producto $id en el menu.');
  }

  Insumo _copiarInsumo(
    Insumo insumo, {
    double? costoUnitario,
    double? stockActual,
  }) {
    return Insumo(
      id: insumo.id,
      nombre: insumo.nombre,
      unidad: insumo.unidad,
      idProveedor: insumo.idProveedor,
      nombreProveedor: insumo.nombreProveedor,
      costoUnitario: costoUnitario ?? insumo.costoUnitario,
      stockActual: stockActual ?? insumo.stockActual,
      stockMinimo: insumo.stockMinimo,
      stockInicial: insumo.stockInicial,
    );
  }

  void _cargarDatosIniciales() {
    _insumos = DatosSemillaSilpancheria.obtenerInsumosIniciales();
    _menu = DatosSemillaSilpancheria.obtenerMenuOficial();
    _pedidos = DatosSemillaSilpancheria.obtenerPedidosPrevios();
    _mermas = DatosSemillaSilpancheria.obtenerMermasIniciales();
    _historialPrecios =
        DatosSemillaSilpancheria.obtenerHistorialPreciosInicial();
    _recomendacionActual = null;
    _cargandoIa = false;
  }
}
