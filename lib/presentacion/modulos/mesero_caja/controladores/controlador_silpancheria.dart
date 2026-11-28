import 'package:flutter/foundation.dart';

import '../../../../datos/fuentes_datos/datos_semilla_silpancheria.dart';
import '../../../../datos/repositorios/servicio_ia_hibrido.dart';
import '../../../../dominio/contratos/contrato_ia.dart';
import '../../../../dominio/entidades/ingrediente_receta.dart';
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

  Insumo agregarInsumo({
    required String nombre,
    required String unidad,
    required String nombreProveedor,
    required double costoUnitario,
    required double stockInicial,
    required double stockMinimo,
  }) {
    _validarDatosInsumo(
      nombre: nombre,
      unidad: unidad,
      nombreProveedor: nombreProveedor,
      costoUnitario: costoUnitario,
      stockActual: stockInicial,
      stockMinimo: stockMinimo,
    );
    final ahora = DateTime.now();
    final insumo = Insumo(
      id: _siguienteIdInsumo(),
      nombre: nombre.trim(),
      unidad: unidad,
      idProveedor: _idProveedorParaNombre(nombreProveedor.trim()),
      nombreProveedor: nombreProveedor.trim(),
      costoUnitario: costoUnitario,
      stockActual: stockInicial,
      stockMinimo: stockMinimo,
      stockInicial: stockInicial,
    );
    _insumos = [..._insumos, insumo];
    _historialPrecios = [
      PrecioHistorico(
        id: 'PH-${ahora.microsecondsSinceEpoch}',
        idInsumo: insumo.id,
        idProveedor: insumo.idProveedor,
        fecha: ahora,
        precioUnitario: costoUnitario,
        unidad: unidad,
        observacion: 'Precio inicial del insumo',
      ),
      ..._historialPrecios,
    ];
    _recomendacionActual = null;
    notifyListeners();
    return insumo;
  }

  void editarInsumo({
    required String idInsumo,
    required String nombre,
    required String unidad,
    required String nombreProveedor,
    required double costoUnitario,
    required double stockActual,
    required double stockMinimo,
  }) {
    final actual = _buscarInsumo(idInsumo);
    _validarDatosInsumo(
      nombre: nombre,
      unidad: unidad,
      nombreProveedor: nombreProveedor,
      costoUnitario: costoUnitario,
      stockActual: stockActual,
      stockMinimo: stockMinimo,
    );
    final unidadEnUso = unidad != actual.unidad &&
        _menu.any(
          (producto) => producto.receta.any(
            (ingrediente) => ingrediente.idInsumo == idInsumo,
          ),
        );
    if (unidadEnUso) {
      throw StateError(
        'No se puede cambiar la unidad base porque el insumo se usa en recetas.',
      );
    }

    final costoCambio = costoUnitario != actual.costoUnitario;
    final idProveedor = nombreProveedor.trim().toLowerCase() ==
            actual.nombreProveedor.trim().toLowerCase()
        ? actual.idProveedor
        : _idProveedorParaNombre(
            nombreProveedor.trim(),
            ignorarIdInsumo: idInsumo,
          );
    final actualizado = Insumo(
      id: actual.id,
      nombre: nombre.trim(),
      unidad: unidad,
      idProveedor: idProveedor,
      nombreProveedor: nombreProveedor.trim(),
      costoUnitario: costoUnitario,
      stockActual: stockActual,
      stockMinimo: stockMinimo,
      stockInicial: actual.stockInicial,
    );
    _insumos = _insumos
        .map((insumo) => insumo.id == idInsumo ? actualizado : insumo)
        .toList();
    if (costoCambio) {
      final ahora = DateTime.now();
      _historialPrecios = [
        PrecioHistorico(
          id: 'PH-${ahora.microsecondsSinceEpoch}',
          idInsumo: idInsumo,
          idProveedor: actualizado.idProveedor,
          fecha: ahora,
          precioUnitario: costoUnitario,
          unidad: unidad,
          observacion: 'Costo actualizado desde administración',
        ),
        ..._historialPrecios,
      ];
    }
    _recomendacionActual = null;
    notifyListeners();
  }

  String? eliminarInsumo(String idInsumo) {
    final insumo = _buscarInsumo(idInsumo);
    final productosEnUso = _menu
        .where(
          (producto) => producto.receta.any(
            (ingrediente) => ingrediente.idInsumo == idInsumo,
          ),
        )
        .map((producto) => producto.nombre)
        .toList();
    if (productosEnUso.isNotEmpty) {
      return 'No se puede eliminar ${insumo.nombre} porque se usa en: '
          '${productosEnUso.join(', ')}.';
    }
    _insumos = _insumos.where((actual) => actual.id != idInsumo).toList();
    _recomendacionActual = null;
    notifyListeners();
    return null;
  }

  void actualizarRecetaPlato(
    String idProducto,
    List<IngredienteReceta> nuevaReceta,
  ) {
    final producto = _buscarProducto(idProducto);
    if (nuevaReceta.isEmpty) {
      throw ArgumentError.value(
        nuevaReceta,
        'nuevaReceta',
        'La receta debe incluir al menos un ingrediente.',
      );
    }
    final idsUsados = <String>{};
    for (final ingrediente in nuevaReceta) {
      _buscarInsumo(ingrediente.idInsumo);
      if (!ingrediente.cantidad.isFinite || ingrediente.cantidad <= 0) {
        throw ArgumentError.value(
          ingrediente.cantidad,
          'cantidad',
          'La cantidad de cada ingrediente debe ser positiva y finita.',
        );
      }
      if (!idsUsados.add(ingrediente.idInsumo)) {
        throw ArgumentError.value(
          ingrediente.idInsumo,
          'idInsumo',
          'La receta no puede repetir un ingrediente.',
        );
      }
    }
    _menu = _menu
        .map(
          (actual) => actual.id == idProducto
              ? ProductoMenu(
                  id: producto.id,
                  nombre: producto.nombre,
                  nombreIngles: producto.nombreIngles,
                  categoria: producto.categoria,
                  areaDestino: producto.areaDestino,
                  precioVenta: producto.precioVenta,
                  receta: List.unmodifiable(nuevaReceta),
                )
              : actual,
        )
        .toList();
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
      ventasTotalesBs: actual.ventasTotalesBs,
      gananciasNetasBs: actual.gananciasNetasBs,
      perdidasMermasBs: actual.perdidasMermasBs,
      diaTope: actual.diaTope,
      productoMejorVendido: actual.productoMejorVendido,
      productoMenosVendido: actual.productoMenosVendido,
      productoMayorMargen: actual.productoMayorMargen,
      ingredienteMasCaro: actual.ingredienteMasCaro,
      rankingProductos: actual.rankingProductos,
    );
    notifyListeners();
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

  void _validarDatosInsumo({
    required String nombre,
    required String unidad,
    required String nombreProveedor,
    required double costoUnitario,
    required double stockActual,
    required double stockMinimo,
  }) {
    if (nombre.trim().isEmpty || nombreProveedor.trim().isEmpty) {
      throw ArgumentError('El nombre del insumo y su proveedor son obligatorios.');
    }
    if (!{'g', 'ml', 'unid'}.contains(unidad)) {
      throw ArgumentError.value(unidad, 'unidad');
    }
    for (final dato in [costoUnitario, stockActual, stockMinimo]) {
      if (!dato.isFinite || dato < 0) {
        throw ArgumentError.value(
          dato,
          'datoInsumo',
          'Los costos y existencias deben ser finitos y no negativos.',
        );
      }
    }
  }

  String _siguienteIdInsumo() {
    var mayorNumero = 0;
    final idsUsados = [
      ..._insumos.map((insumo) => insumo.id),
      ..._historialPrecios.map((precio) => precio.idInsumo),
    ];
    for (final id in idsUsados) {
      final numero = int.tryParse(
        RegExp(r'^INS-(\d+)$').firstMatch(id)?.group(1) ?? '',
      );
      if (numero != null && numero > mayorNumero) {
        mayorNumero = numero;
      }
    }
    return 'INS-${(mayorNumero + 1).toString().padLeft(2, '0')}';
  }

  String _idProveedorParaNombre(
    String nombreProveedor, {
    String? ignorarIdInsumo,
  }) {
    final nombreNormalizado = nombreProveedor.trim().toLowerCase();
    for (final insumo in _insumos) {
      if (insumo.id != ignorarIdInsumo &&
          insumo.nombreProveedor.trim().toLowerCase() == nombreNormalizado) {
        return insumo.idProveedor;
      }
    }
    var mayorNumero = 0;
    final idsProveedor = [
      ..._insumos.map((insumo) => insumo.idProveedor),
      ..._historialPrecios.map((precio) => precio.idProveedor),
    ];
    for (final idProveedor in idsProveedor) {
      final numero = int.tryParse(
        RegExp(r'^PROV-(\d+)$').firstMatch(idProveedor)?.group(1) ?? '',
      );
      if (numero != null && numero > mayorNumero) {
        mayorNumero = numero;
      }
    }
    return 'PROV-${(mayorNumero + 1).toString().padLeft(2, '0')}';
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
