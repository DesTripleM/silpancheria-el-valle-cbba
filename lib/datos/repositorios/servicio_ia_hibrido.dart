import 'dart:async';
import 'dart:convert';
import 'dart:developer' as developer;

import 'package:http/http.dart' as http;

import '../../dominio/contratos/contrato_ia.dart';
import '../../dominio/entidades/insumo.dart';
import '../../dominio/entidades/mensaje_chat_ia.dart';
import '../../dominio/entidades/merma.dart';
import '../../dominio/entidades/pedido.dart';
import '../../dominio/entidades/precio_historico.dart';
import '../../dominio/entidades/producto_menu.dart';
import '../../dominio/entidades/recomendacion_ia.dart';
import '../../dominio/entidades/tipo_consulta_offline_ia.dart';
import '../../nucleo/constantes/constantes_api.dart';

class ServicioIaHibrido implements ServicioInteligenciaArtificial {
  ServicioIaHibrido({http.Client? cliente})
    : _clientePropio = cliente == null,
      _cliente = cliente ?? http.Client();

  static const Duration _tiempoEspera = Duration(seconds: 35);

  static const Map<String, Object> _esquemaRespuesta = {
    'type': 'object',
    'properties': {
      'titulo': {'type': 'string'},
      'analisisImpacto': {'type': 'string'},
      'planComprasSugerido': {'type': 'string'},
      'ajustePreciosSugerido': {'type': 'string'},
      'comparacionReglaTradicional': {'type': 'string'},
    },
    'required': [
      'titulo',
      'analisisImpacto',
      'planComprasSugerido',
      'ajustePreciosSugerido',
      'comparacionReglaTradicional',
    ],
  };

  final bool _clientePropio;
  final http.Client _cliente;

  void cerrar() {
    if (_clientePropio) {
      _cliente.close();
    }
  }

  @override
  Future<RecomendacionIa> generarRecomendacionOperativa({
    required List<Insumo> insumos,
    required List<ProductoMenu> menu,
    required List<Pedido> pedidos,
    required List<RegistroMerma> mermas,
    required List<PrecioHistorico> historialPrecios,
  }) async {
    try {
      final respuesta = await _cliente
          .post(
            Uri.parse(ConstantesApi.urlInteraccionesGemini),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode(
              _crearSolicitud(
                insumos: insumos,
                menu: menu,
                pedidos: pedidos,
                mermas: mermas,
                historialPrecios: historialPrecios,
              ),
            ),
          )
          .timeout(_tiempoEspera);

      if (respuesta.statusCode < 200 || respuesta.statusCode >= 300) {
        _registrarFallo(
          'El proxy de Gemini respondio HTTP ${respuesta.statusCode}; revisa '
          'su configuracion y los registros del servidor.',
        );
        return _generarRecomendacionLocal(
          insumos: insumos,
          menu: menu,
          pedidos: pedidos,
          mermas: mermas,
          historialPrecios: historialPrecios,
        );
      }

      final datosRespuesta = _decodificarObjeto(respuesta.body);
      if (datosRespuesta == null) {
        _registrarFallo(
          'Gemini respondio exitosamente, pero el cuerpo no era un objeto '
          'JSON.',
        );
        return _generarRecomendacionLocal(
          insumos: insumos,
          menu: menu,
          pedidos: pedidos,
          mermas: mermas,
          historialPrecios: historialPrecios,
        );
      }

      final textoRecomendacion = _extraerTexto(datosRespuesta);
      final datosRecomendacion = textoRecomendacion == null
          ? null
          : _decodificarObjeto(textoRecomendacion);
      final recomendacion = datosRecomendacion == null
          ? null
          : _crearRecomendacionGemini(
              datosRecomendacion,
              insumos: insumos,
              menu: menu,
              pedidos: pedidos,
              mermas: mermas,
              historialPrecios: historialPrecios,
            );

      if (recomendacion == null) {
        _registrarFallo(
          'Gemini respondio sin texto JSON utilizable o sin todos los campos '
          'requeridos.',
        );
        return _generarRecomendacionLocal(
          insumos: insumos,
          menu: menu,
          pedidos: pedidos,
          mermas: mermas,
          historialPrecios: historialPrecios,
        );
      }
      return recomendacion;
    } on http.ClientException catch (error) {
      _registrarFallo('Error de red al llamar a Gemini: ${error.message}');
      return _generarRecomendacionLocal(
        insumos: insumos,
        menu: menu,
        pedidos: pedidos,
        mermas: mermas,
        historialPrecios: historialPrecios,
      );
    } on TimeoutException {
      _registrarFallo(
        'La solicitud a Gemini supero el tiempo limite de '
        '${_tiempoEspera.inSeconds} segundos.',
      );
      return _generarRecomendacionLocal(
        insumos: insumos,
        menu: menu,
        pedidos: pedidos,
        mermas: mermas,
        historialPrecios: historialPrecios,
      );
    } on FormatException catch (error) {
      _registrarFallo(
        'Respuesta de Gemini con formato invalido: ${error.message}',
      );
      return _generarRecomendacionLocal(
        insumos: insumos,
        menu: menu,
        pedidos: pedidos,
        mermas: mermas,
        historialPrecios: historialPrecios,
      );
    }
  }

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
    final contexto = {
      'instrucciones':
          'Eres el asistente operativo de Silpanchería El Valle. Responde en '
          'español con recomendaciones concretas, breves y justificadas solo '
          'con el contexto actual. Analiza explícitamente el impacto de las '
          'mermas, menciona los insumos que generan más desperdicio, su valor '
          'acumulado y medidas para reducirlo. No inventes precios ni '
          'existencias. No ejecutes compras ni cambios; solicita aprobación '
          'humana.',
      'contextoActual': _crearContexto(
        insumos: insumos,
        menu: menu,
        pedidos: pedidos,
        mermas: mermas,
        historialPrecios: historialPrecios,
      ),
      'historial': historial
          .map(
            (mensaje) => {
              'rol': mensaje.remitente == RemitenteMensajeIa.administrador
                  ? 'administrador'
                  : 'asistente',
              'contenido': mensaje.contenido,
            },
          )
          .toList(),
      'preguntaActual': pregunta.trim(),
    };

    try {
      final respuesta = await _cliente
          .post(
            Uri.parse(ConstantesApi.urlInteraccionesGemini),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({'modo': 'chat', 'input': jsonEncode(contexto)}),
          )
          .timeout(_tiempoEspera);
      if (respuesta.statusCode < 200 || respuesta.statusCode >= 300) {
        throw FalloServicioIa(
          'Gemini no está disponible (HTTP ${respuesta.statusCode}).',
        );
      }
      final datosRespuesta = _decodificarObjeto(respuesta.body);
      final texto = datosRespuesta == null
          ? null
          : _extraerTexto(datosRespuesta)?.trim();
      if (texto == null || texto.isEmpty) {
        throw const FalloServicioIa(
          'Gemini devolvió una respuesta vacía o con formato no válido.',
        );
      }
      return texto;
    } on FalloServicioIa {
      rethrow;
    } on http.ClientException catch (error) {
      throw FalloServicioIa(
        'Se perdió la conexión con Gemini: ${error.message}',
      );
    } on TimeoutException {
      throw const FalloServicioIa(
        'Gemini excedió el tiempo de respuesta. Continúa con el modo offline.',
      );
    } on FormatException catch (error) {
      throw FalloServicioIa(
        'La respuesta de Gemini no se pudo interpretar: ${error.message}',
      );
    }
  }

  @override
  String generarConsultaOffline({
    required TipoConsultaOfflineIa consulta,
    required List<Insumo> insumos,
    required List<ProductoMenu> menu,
    required List<Pedido> pedidos,
    required List<RegistroMerma> mermas,
    required List<PrecioHistorico> historialPrecios,
  }) {
    final indicadores = _calcularIndicadores(
      insumos: insumos,
      menu: menu,
      pedidos: pedidos,
      mermas: mermas,
      historialPrecios: historialPrecios,
    );
    return switch (consulta) {
      TipoConsultaOfflineIa.visionFutura => _crearVisionFutura(
        insumos: insumos,
        menu: menu,
        pedidos: pedidos,
        mermas: mermas,
        historialPrecios: historialPrecios,
        indicadores: indicadores,
      ),
      TipoConsultaOfflineIa.estadoActual => _crearEstadoActual(
        insumos: insumos,
        menu: menu,
        pedidos: pedidos,
        historialPrecios: historialPrecios,
        indicadores: indicadores,
      ),
      TipoConsultaOfflineIa.historia => _crearHistoria(
        indicadores: indicadores,
        pedidos: pedidos,
      ),
    };
  }

  @override
  RecomendacionIa generarRecomendacionOffline({
    required List<Insumo> insumos,
    required List<ProductoMenu> menu,
    required List<Pedido> pedidos,
    required List<RegistroMerma> mermas,
    required List<PrecioHistorico> historialPrecios,
  }) => _generarRecomendacionLocal(
    insumos: insumos,
    menu: menu,
    pedidos: pedidos,
    mermas: mermas,
    historialPrecios: historialPrecios,
  );

  String _crearVisionFutura({
    required List<Insumo> insumos,
    required List<ProductoMenu> menu,
    required List<Pedido> pedidos,
    required List<RegistroMerma> mermas,
    required List<PrecioHistorico> historialPrecios,
    required _IndicadoresOperativos indicadores,
  }) {
    final alzas =
        <
          ({String nombre, String proveedor, double variacion, double actual})
        >[];
    for (final insumo in insumos) {
      final precios =
          historialPrecios
              .where((precio) => precio.idInsumo == insumo.id)
              .toList()
            ..sort((a, b) => a.fecha.compareTo(b.fecha));
      if (precios.isNotEmpty &&
          precios.first.precioUnitario > 0 &&
          insumo.costoUnitario > precios.first.precioUnitario) {
        final variacion =
            (insumo.costoUnitario - precios.first.precioUnitario) /
            precios.first.precioUnitario *
            100;
        alzas.add((
          nombre: insumo.nombre,
          proveedor: insumo.nombreProveedor,
          variacion: variacion,
          actual: insumo.costoUnitario,
        ));
      }
    }
    alzas.sort((a, b) => b.variacion.compareTo(a.variacion));

    final ingredientesCaros =
        <
          ({
            String producto,
            String insumo,
            double cantidad,
            String unidad,
            double subtotal,
            double margen,
          })
        >[];
    for (final producto in menu) {
      for (final ingrediente in producto.receta) {
        final insumo = _buscarInsumo(insumos, ingrediente.idInsumo);
        if (insumo == null) {
          continue;
        }
        ingredientesCaros.add((
          producto: producto.nombre,
          insumo: insumo.nombre,
          cantidad: ingrediente.cantidad,
          unidad: insumo.unidad,
          subtotal: ingrediente.cantidad * insumo.costoUnitario,
          margen: producto.precioVenta <= 0
              ? 0.0
              : (producto.precioVenta -
                        producto.receta.fold<double>(
                          0,
                          (total, otroIngrediente) =>
                              total +
                              otroIngrediente.cantidad *
                                  _costoUnitarioPorId(
                                    otroIngrediente.idInsumo,
                                    insumos,
                                    historialPrecios,
                                  ),
                        )) /
                    producto.precioVenta *
                    100,
        ));
      }
    }
    ingredientesCaros.sort((a, b) => b.subtotal.compareTo(a.subtotal));
    final fechasActividad = [
      ...pedidos.map((pedido) => pedido.fechaHora),
      ...mermas.map((merma) => merma.fecha),
    ]..sort();
    final finPeriodo = fechasActividad.isEmpty
        ? DateTime.now()
        : fechasActividad.last;
    final inicioPeriodo = finPeriodo.subtract(const Duration(days: 7));
    final consumoPedidos = <String, double>{};
    for (final pedido in pedidos.where(
      (pedido) =>
          !pedido.fechaHora.isBefore(inicioPeriodo) &&
          !pedido.fechaHora.isAfter(finPeriodo),
    )) {
      for (final item in pedido.items) {
        final producto = _buscarProducto(menu, item.idProducto);
        if (producto == null) {
          continue;
        }
        for (final ingrediente in producto.receta) {
          consumoPedidos.update(
            ingrediente.idInsumo,
            (total) => total + ingrediente.cantidad * item.cantidad,
            ifAbsent: () => ingrediente.cantidad * item.cantidad,
          );
        }
      }
    }
    final mermasPeriodo = <String, double>{};
    for (final merma in mermas.where(
      (merma) =>
          !merma.fecha.isBefore(inicioPeriodo) &&
          !merma.fecha.isAfter(finPeriodo),
    )) {
      mermasPeriodo.update(
        merma.idInsumo,
        (total) => total + merma.cantidadPerdida,
        ifAbsent: () => merma.cantidadPerdida,
      );
    }
    final proyeccionesStock =
        insumos
            .map(
              (insumo) => (
                insumo: insumo,
                proyectado:
                    insumo.stockActual -
                    (consumoPedidos[insumo.id] ?? 0) -
                    (mermasPeriodo[insumo.id] ?? 0),
              ),
            )
            .toList()
          ..sort((a, b) => a.proyectado.compareTo(b.proyectado));
    final alertasStock = proyeccionesStock
        .where(
          (proyeccion) =>
              proyeccion.proyectado <= proyeccion.insumo.stockMinimo * 1.4,
        )
        .toList();

    return [
      'VISIÓN FUTURA · Proyección de riesgos y margen',
      if (alzas.isEmpty)
        'No hay alzas históricas frente al precio actual en el historial disponible.'
      else
        'Alzas que requieren seguimiento: ${alzas.take(3).map((alza) => '${alza.nombre} · ${alza.proveedor} +${alza.variacion.toStringAsFixed(1)}% (Bs ${alza.actual.toStringAsFixed(4)}/unidad base)').join('; ')}.',
      'Mermas acumuladas · pérdidas: Bs '
          '${indicadores.perdidasMermasBs.toStringAsFixed(2)}.',
      if (indicadores.insumoMayorMerma != 'Sin mermas registradas')
        'Insumo con mayor pérdida acumulada: '
            '${indicadores.insumoMayorMerma}.',
      if (alertasStock.isEmpty)
        'La proyección de 7 días no detecta insumos en umbral preventivo.'
      else
        'Riesgo de reposición a 7 días: ${alertasStock.take(4).map((proyeccion) => '${proyeccion.insumo.nombre} (proyectado ${_formatearCantidad(proyeccion.proyectado)} ${proyeccion.insumo.unidad}; mínimo ${_formatearCantidad(proyeccion.insumo.stockMinimo)})').join('; ')}.',
      if (ingredientesCaros.isNotEmpty)
        'Mayor costo por porción: ${ingredientesCaros.first.insumo} en '
            '${ingredientesCaros.first.producto} (${_formatearCantidad(ingredientesCaros.first.cantidad)} '
            '${ingredientesCaros.first.unidad}, Bs ${ingredientesCaros.first.subtotal.toStringAsFixed(2)}; '
            'margen actual ${ingredientesCaros.first.margen.toStringAsFixed(1)}%).',
      if (alzas.isNotEmpty)
        'Acción sugerida: renegociar primero con los proveedores de los insumos '
            'con mayor alza; validar cualquier sustitución o reducción de gramaje '
            'con una prueba de receta y recalcular su margen antes de aplicarla.'
      else
        'Acción sugerida: monitorear semanalmente precios, mermas y stock; '
            'revisar gramajes de los ingredientes de mayor costo sin cambiar '
            'la receta hasta aprobar una prueba de calidad.',
      if (indicadores.insumoMayorMerma != 'Sin mermas registradas')
        'Prevención de desperdicio: para ${indicadores.insumoMayorMerma}, '
            'probar compras más frecuentes en lotes menores y reforzar el '
            'control de recepción, almacenamiento y rotación.',
    ].join('\n\n');
  }

  String _crearEstadoActual({
    required List<Insumo> insumos,
    required List<ProductoMenu> menu,
    required List<Pedido> pedidos,
    required List<PrecioHistorico> historialPrecios,
    required _IndicadoresOperativos indicadores,
  }) {
    final costosTotales =
        indicadores.costoTotalProduccionBs + indicadores.perdidasMermasBs;
    final porcentajeCostos = indicadores.ventasTotalesBs <= 0
        ? double.infinity
        : costosTotales / indicadores.ventasTotalesBs;
    final productosRentabilidad = menu.map((producto) {
      final costo = producto.receta.fold<double>(
        0,
        (total, ingrediente) =>
            total +
            ingrediente.cantidad *
                _costoUnitarioPorId(
                  ingrediente.idInsumo,
                  insumos,
                  historialPrecios,
                ),
      );
      final margen = producto.precioVenta <= 0
          ? 0.0
          : (producto.precioVenta - costo) / producto.precioVenta * 100;
      return (producto: producto, margen: margen);
    }).toList()..sort((a, b) => a.margen.compareTo(b.margen));
    final productosConMenorMargen = productosRentabilidad
        .take(3)
        .map(
          (dato) =>
              '${dato.producto.nombre} (${dato.margen.toStringAsFixed(1)}% margen)',
        )
        .join('; ');
    final productosConMayorMargen = [...productosRentabilidad]
      ..sort((a, b) => b.margen.compareTo(a.margen));
    final alertaFormal =
        (indicadores.ventasTotalesBs <= 0 && costosTotales > 0) ||
        porcentajeCostos >= 0.8;
    final felicitar =
        indicadores.ventasTotalesBs > 0 &&
        indicadores.gananciasNetasBs > costosTotales * 2;
    final productosDestacados =
        (felicitar ? productosConMayorMargen : productosRentabilidad)
            .take(3)
            .map(
              (dato) =>
                  '${dato.producto.nombre} (${dato.margen.toStringAsFixed(1)}% margen)',
            )
            .join('; ');
    return [
      'ESTADO ACTUAL · Corte de operación',
      'Ventas: Bs ${indicadores.ventasTotalesBs.toStringAsFixed(2)} · '
          'costo de producción: Bs '
          '${indicadores.costoTotalProduccionBs.toStringAsFixed(2)} · '
          'mermas: Bs ${indicadores.perdidasMermasBs.toStringAsFixed(2)} · '
          'resultado neto: Bs ${indicadores.gananciasNetasBs.toStringAsFixed(2)}.',
      'Pérdidas por merma: Bs '
          '${indicadores.perdidasMermasBs.toStringAsFixed(2)}.',
      if (pedidos.isEmpty && costosTotales > 0)
        'ALERTA FORMAL DE AUDITORÍA: todavía no hay ventas registradas y las '
            'mermas acumuladas ascienden a Bs '
            '${indicadores.perdidasMermasBs.toStringAsFixed(2)}. Auditar el '
            'desperdicio y registrar ventas antes de evaluar la rentabilidad.'
      else if (pedidos.isEmpty)
        'Aún no hay pedidos registrados; no existe una muestra de ventas para '
            'evaluar la rentabilidad observada.'
      else if (alertaFormal)
        'ALERTA FORMAL DE AUDITORÍA: los costos y las mermas absorben '
            '${(porcentajeCostos * 100).toStringAsFixed(1)}% de las ventas '
            '(${costosTotales.toStringAsFixed(2)} Bs). Revisar costos de receta, '
            'porciones y control de desperdicio antes de ampliar compras.'
      else if (felicitar)
        'Buen resultado: la ganancia neta supera el doble de los costos y '
            'pérdidas. ¡Felicitaciones al administrador por el control operativo!'
      else
        'Alerta preventiva: el margen disponible es estrecho; revisar precios '
            'y desperdicio antes de realizar ajustes de compra.',
      if (felicitar && productosDestacados.isNotEmpty)
        'Platos y bebidas con mejor margen: $productosDestacados.',
      if (!felicitar && productosConMenorMargen.isNotEmpty)
        'Productos que requieren revisión por margen actual: '
            '$productosConMenorMargen.',
      'Insumo con mayor costo acumulado por merma: '
          '${indicadores.insumoMayorMerma}.',
    ].join('\n\n');
  }

  String _crearHistoria({
    required _IndicadoresOperativos indicadores,
    required List<Pedido> pedidos,
  }) {
    final veredicto = pedidos.isEmpty
        ? 'Veredicto ejecutivo: aún no hay historia de pedidos. El panel '
              'registra ventas en cero; '
              'reduce las mermas y registra operaciones para construir una base '
              'histórica confiable.'
        : indicadores.gananciasNetasBs > indicadores.perdidasMermasBs
        ? 'Veredicto ejecutivo: las ganancias netas superan las pérdidas por '
              'merma. ¡Felicitaciones! Mantén el control de costos y prioriza '
              'los productos con mayor margen.'
        : 'Veredicto ejecutivo: las pérdidas por merma igualan o superan las '
              'ganancias netas. Prioriza auditoría de desperdicio, revisión de '
              'proveedores y ajuste de recetas/precios con aprobación humana.';
    return [
      'Pérdidas por merma: Bs '
          '${indicadores.perdidasMermasBs.toStringAsFixed(2)}.',
      'Insumo con mayor merma: ${indicadores.insumoMayorMerma}.',
      veredicto,
    ].join('\n\n');
  }

  void _registrarFallo(String mensaje) {
    developer.log(mensaje, name: 'ServicioIaHibrido');
  }

  Map<String, Object?> _crearSolicitud({
    required List<Insumo> insumos,
    required List<ProductoMenu> menu,
    required List<Pedido> pedidos,
    required List<RegistroMerma> mermas,
    required List<PrecioHistorico> historialPrecios,
  }) {
    return {
      'model': ConstantesApi.modeloGemini,
      'input': jsonEncode({
        'instrucciones':
            'Analiza la operación real de Silpanchería El Valle con inventario, '
            'precios, recetas, pedidos y mermas actuales. Expón explícitamente '
            'las pérdidas totales en Bs, los insumos con mayor desperdicio y '
            'acciones concretas para reducirlo. Prioriza riesgos de '
            'rentabilidad sin inventar datos. Responde únicamente con los '
            'campos del esquema JSON.',
        'contexto': _crearContexto(
          insumos: insumos,
          menu: menu,
          pedidos: pedidos,
          mermas: mermas,
          historialPrecios: historialPrecios,
        ),
      }),
      'response_format': {
        'type': 'text',
        'mime_type': 'application/json',
        'schema': _esquemaRespuesta,
      },
    };
  }

  Map<String, Object?> _insumoComoMapa(Insumo insumo) => {
    'id': insumo.id,
    'nombre': insumo.nombre,
    'unidad': insumo.unidad,
    'idProveedor': insumo.idProveedor,
    'nombreProveedor': insumo.nombreProveedor,
    'costoUnitario': insumo.costoUnitario,
    'stockActual': insumo.stockActual,
    'stockMinimo': insumo.stockMinimo,
    'estaEnAlerta': insumo.estaEnAlerta,
  };

  Map<String, Object?> _crearContexto({
    required List<Insumo> insumos,
    required List<ProductoMenu> menu,
    required List<Pedido> pedidos,
    required List<RegistroMerma> mermas,
    required List<PrecioHistorico> historialPrecios,
  }) {
    final mermasDetalladas = mermas.map((merma) {
      final costoUnitario = _costoUnitarioPorId(
        merma.idInsumo,
        insumos,
        historialPrecios,
      );
      return {
        ..._mermaComoMapa(merma),
        'costoUnitarioActualBs': costoUnitario,
        'valorPerdidoBs': merma.cantidadPerdida * costoUnitario,
      };
    }).toList();
    final perdidasMermasBs = mermas.fold<double>(
      0,
      (total, merma) =>
          total +
          merma.cantidadPerdida *
              _costoUnitarioPorId(merma.idInsumo, insumos, historialPrecios),
    );
    return {
      'inventarioActual': insumos.map(_insumoComoMapa).toList(),
      'alertasStockMinimo': insumos
          .where((insumo) => insumo.estaEnAlerta)
          .map(_insumoComoMapa)
          .toList(),
      'menuYRecetas': menu.map(_productoComoMapa).toList(),
      'pedidosRecientes': pedidos.map(_pedidoComoMapa).toList(),
      'mermasHistoricas': mermas.map(_mermaComoMapa).toList(),
      'mermasDetalladas': mermasDetalladas,
      'perdidasTotalesMermasBs': perdidasMermasBs,
      'variacionesDeCostos': historialPrecios
          .map(_precioHistoricoComoMapa)
          .toList(),
    };
  }

  Map<String, Object?> _productoComoMapa(ProductoMenu producto) => {
    'id': producto.id,
    'nombre': producto.nombre,
    'categoria': producto.categoria,
    'areaDestino': producto.areaDestino,
    'precioVenta': producto.precioVenta,
    'receta': producto.receta
        .map(
          (ingrediente) => {
            'idInsumo': ingrediente.idInsumo,
            'cantidad': ingrediente.cantidad,
          },
        )
        .toList(),
  };

  Map<String, Object?> _pedidoComoMapa(Pedido pedido) => {
    'id': pedido.id,
    'fechaHora': pedido.fechaHora.toIso8601String(),
    'modalidad': pedido.modalidad,
    'items': pedido.items
        .map(
          (item) => {
            'idProducto': item.idProducto,
            'cantidad': item.cantidad,
            'precioUnitario': item.precioUnitario,
          },
        )
        .toList(),
  };

  Map<String, Object?> _mermaComoMapa(RegistroMerma merma) => {
    'id': merma.id,
    'fecha': merma.fecha.toIso8601String(),
    'idInsumo': merma.idInsumo,
    'nombreInsumo': merma.nombreInsumo,
    'cantidadPerdida': merma.cantidadPerdida,
    'unidad': merma.unidad,
    'motivo': merma.motivo,
  };

  Map<String, Object?> _precioHistoricoComoMapa(PrecioHistorico precio) => {
    'id': precio.id,
    'idInsumo': precio.idInsumo,
    'idProveedor': precio.idProveedor,
    'fecha': precio.fecha.toIso8601String(),
    'precioUnitario': precio.precioUnitario,
    'unidad': precio.unidad,
    'observacion': precio.observacion,
  };

  Map<String, dynamic>? _decodificarObjeto(String texto) {
    final resultado = jsonDecode(texto);
    if (resultado is! Map) {
      return null;
    }
    return Map<String, dynamic>.from(resultado);
  }

  String? _extraerTexto(Map<String, dynamic> respuesta) {
    final textoDirecto = respuesta['output_text'];
    if (textoDirecto is String) {
      return textoDirecto;
    }

    final pasos = respuesta['steps'];
    if (pasos is List) {
      for (final paso in pasos) {
        if (paso is! Map) {
          continue;
        }
        final contenido = paso['content'];
        if (contenido is String) {
          return contenido;
        }
        if (contenido is List) {
          for (final bloque in contenido) {
            if (bloque is Map && bloque['text'] is String) {
              return bloque['text'] as String;
            }
          }
        }
      }
    }

    final salidas = respuesta['outputs'];
    if (salidas is List) {
      for (final salida in salidas) {
        if (salida is Map && salida['text'] is String) {
          return salida['text'] as String;
        }
      }
    }
    return null;
  }

  RecomendacionIa _crearRecomendacion({
    required String titulo,
    required String analisisImpacto,
    required String planComprasSugerido,
    required String ajustePreciosSugerido,
    required String comparacionReglaTradicional,
    required String origen,
    required List<Insumo> insumos,
    required List<ProductoMenu> menu,
    required List<Pedido> pedidos,
    required List<RegistroMerma> mermas,
    required List<PrecioHistorico> historialPrecios,
  }) {
    final indicadores = _calcularIndicadores(
      insumos: insumos,
      menu: menu,
      pedidos: pedidos,
      mermas: mermas,
      historialPrecios: historialPrecios,
    );
    return RecomendacionIa(
      titulo: titulo,
      analisisImpacto: analisisImpacto,
      planComprasSugerido: planComprasSugerido,
      ajustePreciosSugerido: ajustePreciosSugerido,
      comparacionReglaTradicional: comparacionReglaTradicional,
      origen: origen,
      aprobadaPorAdmin: false,
      ventasTotalesBs: indicadores.ventasTotalesBs,
      gananciasNetasBs: indicadores.gananciasNetasBs,
      perdidasMermasBs: indicadores.perdidasMermasBs,
      diaTope: indicadores.diaTope,
      productoMejorVendido: indicadores.productoMejorVendido,
      productoMenosVendido: indicadores.productoMenosVendido,
      productoMayorMargen: indicadores.productoMayorMargen,
      ingredienteMasCaro: indicadores.ingredienteMasCaro,
      insumoMayorMerma: indicadores.insumoMayorMerma,
      rankingProductos: indicadores.rankingProductos,
    );
  }

  RecomendacionIa? _crearRecomendacionGemini(
    Map<String, dynamic> datos, {
    required List<Insumo> insumos,
    required List<ProductoMenu> menu,
    required List<Pedido> pedidos,
    required List<RegistroMerma> mermas,
    required List<PrecioHistorico> historialPrecios,
  }) {
    final titulo = datos['titulo'];
    final analisisImpacto = datos['analisisImpacto'];
    final planComprasSugerido = datos['planComprasSugerido'];
    final ajustePreciosSugerido = datos['ajustePreciosSugerido'];
    final comparacionReglaTradicional = datos['comparacionReglaTradicional'];

    if (titulo is! String ||
        analisisImpacto is! String ||
        planComprasSugerido is! String ||
        ajustePreciosSugerido is! String ||
        comparacionReglaTradicional is! String) {
      return null;
    }

    return _crearRecomendacion(
      titulo: titulo,
      analisisImpacto: analisisImpacto,
      planComprasSugerido: planComprasSugerido,
      ajustePreciosSugerido: ajustePreciosSugerido,
      comparacionReglaTradicional: comparacionReglaTradicional,
      origen: 'Gemini IA',
      insumos: insumos,
      menu: menu,
      pedidos: pedidos,
      mermas: mermas,
      historialPrecios: historialPrecios,
    );
  }

  RecomendacionIa _generarRecomendacionLocal({
    required List<Insumo> insumos,
    required List<ProductoMenu> menu,
    required List<Pedido> pedidos,
    required List<RegistroMerma> mermas,
    required List<PrecioHistorico> historialPrecios,
  }) {
    final proyecciones = insumos
        .map(
          (insumo) => _crearProyeccion(
            insumo: insumo,
            menu: menu,
            pedidos: pedidos,
            mermas: mermas,
          ),
        )
        .toList();
    final faltantes = proyecciones
        .where((proyeccion) => proyeccion.cantidadAComprar > 0)
        .toList();
    final impactoMargen = _calcularImpactoMargen(
      insumos: insumos,
      menu: menu,
      pedidos: pedidos,
      historialPrecios: historialPrecios,
    );
    final resumenPrecios = _crearResumenPrecios(insumos, historialPrecios);
    final resumenCompras = faltantes.isEmpty
        ? 'No se requieren compras para cubrir los pedidos y mantener los '
              'stocks minimos.'
        : faltantes
              .map(
                (faltante) =>
                    '${faltante.insumo.nombre}: '
                    '${_formatearCantidad(faltante.cantidadAComprar)} '
                    '${faltante.insumo.unidad}.',
              )
              .join(' ');
    final detalleNaranja = proyecciones
        .where((proyeccion) => proyeccion.insumo.id == 'INS-11')
        .map((proyeccion) {
          final saldo =
              proyeccion.stockProyectado - proyeccion.insumo.stockMinimo;
          return 'Naranja: consumo de '
              '${_formatearCantidad(proyeccion.consumoPedidos)} g y merma '
              'historica de '
              '${_formatearCantidad(proyeccion.mermaHistorica)} g; stock '
              'proyectado ${_formatearCantidad(proyeccion.stockProyectado)} '
              'g, ${_formatearCantidad(saldo)} g sobre el minimo.';
        })
        .join();
    final resumenMargen = impactoMargen > 0
        ? 'Con los pedidos registrados, el alza de costos reduce el margen '
              'estimado en Bs ${impactoMargen.toStringAsFixed(2)} frente a '
              'los primeros precios historicos disponibles.'
        : impactoMargen < 0
        ? 'Con los pedidos registrados, la variacion de costos mejora el '
              'margen estimado en Bs '
              '${impactoMargen.abs().toStringAsFixed(2)} frente a los '
              'primeros precios historicos disponibles.'
        : 'No se detecta variacion del margen en los pedidos registrados '
              'frente a los primeros precios historicos disponibles.';
    final ajustes = _crearAjustesPrecios(
      insumos: insumos,
      menu: menu,
      pedidos: pedidos,
      historialPrecios: historialPrecios,
    );
    final detalleProyecciones = proyecciones
        .where(
          (proyeccion) =>
              proyeccion.consumoPedidos > 0 || proyeccion.mermaHistorica > 0,
        )
        .map(
          (proyeccion) =>
              '${proyeccion.insumo.nombre}: '
              '${_formatearCantidad(proyeccion.insumo.stockActual)} '
              '${proyeccion.insumo.unidad} disponibles - '
              '${_formatearCantidad(proyeccion.consumoPedidos)} por pedidos - '
              '${_formatearCantidad(proyeccion.mermaHistorica)} por mermas = '
              '${_formatearCantidad(proyeccion.stockProyectado)} '
              '${proyeccion.insumo.unidad} proyectados.',
        )
        .join('\n');

    return _crearRecomendacion(
      titulo: 'Reposicion preventiva y proteccion del margen',
      analisisImpacto: [
        resumenMargen,
        if (resumenPrecios.isNotEmpty) resumenPrecios,
        'Proyeccion de consumo y mermas:\n$detalleProyecciones',
        if (detalleNaranja.isNotEmpty) detalleNaranja,
      ].join('\n\n'),
      planComprasSugerido: resumenCompras,
      ajustePreciosSugerido: ajustes,
      comparacionReglaTradicional:
          'Regla Tradicional (reorden fijo sin analisis de margen ni mermas): '
          'repondria al alcanzar el stock minimo, sin anticipar el consumo '
          'de los pedidos ni descontar perdidas historicas. El analisis local '
          'proyecta ambas variables antes de reponer. '
          '$resumenCompras $resumenMargen',
      origen: 'Motor Local Offline',
      insumos: insumos,
      menu: menu,
      pedidos: pedidos,
      mermas: mermas,
      historialPrecios: historialPrecios,
    );
  }

  _IndicadoresOperativos _calcularIndicadores({
    required List<Insumo> insumos,
    required List<ProductoMenu> menu,
    required List<Pedido> pedidos,
    required List<RegistroMerma> mermas,
    required List<PrecioHistorico> historialPrecios,
  }) {
    final insumosPorId = {for (final insumo in insumos) insumo.id: insumo};
    final productosPorId = {for (final producto in menu) producto.id: producto};
    final unidadesPorProducto = {for (final producto in menu) producto.id: 0.0};
    final ventasPorProducto = {for (final producto in menu) producto.id: 0.0};
    final ventasPorDia = <int, double>{};
    final gastosPorInsumo = <String, double>{};

    for (final insumo in insumos) {
      gastosPorInsumo[insumo.id] = insumo.stockActual * insumo.costoUnitario;
    }

    var ventasTotalesBs = 0.0;
    var costoTotalProduccion = 0.0;
    for (final pedido in pedidos) {
      ventasTotalesBs += pedido.totalBs;
      ventasPorDia.update(
        pedido.fechaHora.weekday,
        (ventas) => ventas + pedido.totalBs,
        ifAbsent: () => pedido.totalBs,
      );
      var cantidadEnvases = 0.0;
      for (final item in pedido.items) {
        unidadesPorProducto.update(
          item.idProducto,
          (cantidad) => cantidad + item.cantidad,
          ifAbsent: () => 0,
        );
        ventasPorProducto.update(
          item.idProducto,
          (ventas) => ventas + item.cantidad * item.precioUnitario,
          ifAbsent: () => item.cantidad * item.precioUnitario,
        );
        final producto = productosPorId[item.idProducto];
        if (producto == null) {
          continue;
        }
        for (final ingrediente in producto.receta) {
          final costoUnitario = _costoUnitarioActual(
            ingrediente.idInsumo,
            insumosPorId,
            historialPrecios,
          );
          final cantidad = ingrediente.cantidad * item.cantidad;
          final costo = cantidad * costoUnitario;
          costoTotalProduccion += costo;
          gastosPorInsumo.update(
            ingrediente.idInsumo,
            (gasto) => gasto + costo,
            ifAbsent: () => costo,
          );
        }
        if (pedido.esParaLlevar && producto.categoria == 'Platos') {
          cantidadEnvases += item.cantidad;
        }
      }
      if (cantidadEnvases > 0) {
        final costoUnitarioEnvase = _costoUnitarioActual(
          'INS-13',
          insumosPorId,
          historialPrecios,
        );
        final costoEnvases = cantidadEnvases * costoUnitarioEnvase;
        costoTotalProduccion += costoEnvases;
        gastosPorInsumo.update(
          'INS-13',
          (gasto) => gasto + costoEnvases,
          ifAbsent: () => costoEnvases,
        );
      }
    }

    var perdidasMermasBs = 0.0;
    final cantidadMermaPorInsumo = <String, double>{};
    final perdidaMermaPorInsumo = <String, double>{};
    final unidadMermaPorInsumo = <String, String>{};
    final nombreMermaPorInsumo = <String, String>{};
    for (final merma in mermas) {
      final costoUnitario = _costoUnitarioActual(
        merma.idInsumo,
        insumosPorId,
        historialPrecios,
      );
      final perdida = merma.cantidadPerdida * costoUnitario;
      perdidasMermasBs += perdida;
      gastosPorInsumo.update(
        merma.idInsumo,
        (gasto) => gasto + perdida,
        ifAbsent: () => perdida,
      );
      cantidadMermaPorInsumo.update(
        merma.idInsumo,
        (cantidad) => cantidad + merma.cantidadPerdida,
        ifAbsent: () => merma.cantidadPerdida,
      );
      perdidaMermaPorInsumo.update(
        merma.idInsumo,
        (valor) => valor + perdida,
        ifAbsent: () => perdida,
      );
      unidadMermaPorInsumo[merma.idInsumo] = merma.unidad;
      nombreMermaPorInsumo[merma.idInsumo] = merma.nombreInsumo;
    }
    var insumoMayorMerma = 'Sin mermas registradas';
    var mayorPerdidaMerma = -1.0;
    for (final entrada in perdidaMermaPorInsumo.entries) {
      if (entrada.value <= mayorPerdidaMerma) {
        continue;
      }
      mayorPerdidaMerma = entrada.value;
      final insumo = insumosPorId[entrada.key];
      final nombre = insumo?.nombre ?? nombreMermaPorInsumo[entrada.key]!;
      final unidad = insumo?.unidad ?? unidadMermaPorInsumo[entrada.key]!;
      final cantidad = cantidadMermaPorInsumo[entrada.key]!;
      insumoMayorMerma =
          '$nombre — ${_formatearCantidad(cantidad)} $unidad · '
          'Bs ${entrada.value.toStringAsFixed(2)}';
    }

    final productos = menu
        .map(
          (producto) => (
            producto: producto,
            cantidad: unidadesPorProducto[producto.id] ?? 0,
            ventas: ventasPorProducto[producto.id] ?? 0,
          ),
        )
        .toList();
    final rankingProductos =
        productos
            .map(
              (dato) => <String, dynamic>{
                'idProducto': dato.producto.id,
                'nombreProducto': dato.producto.nombre,
                'cantidadVendida': dato.cantidad,
                'ventasBs': dato.ventas,
              },
            )
            .toList()
          ..sort((a, b) {
            final ventas = (b['ventasBs'] as double).compareTo(
              a['ventasBs'] as double,
            );
            if (ventas != 0) {
              return ventas;
            }
            return (b['cantidadVendida'] as double).compareTo(
              a['cantidadVendida'] as double,
            );
          });

    final productosPorCantidad = [...productos]
      ..sort((a, b) {
        final cantidad = b.cantidad.compareTo(a.cantidad);
        if (cantidad != 0) {
          return cantidad;
        }
        return b.ventas.compareTo(a.ventas);
      });
    final mejorVendido = productosPorCantidad.isEmpty
        ? 'Sin productos en menú'
        : productosPorCantidad.first.cantidad <= 0
        ? 'Sin ventas registradas'
        : _resumenProducto(productosPorCantidad.first);
    final productosMenosVendidos = [...productos]
      ..sort((a, b) => a.cantidad.compareTo(b.cantidad));
    final menosVendido = productosMenosVendidos.isEmpty
        ? 'Sin productos en menú'
        : _resumenProducto(productosMenosVendidos.first);

    final diasOrdenados = ventasPorDia.entries.toList()
      ..sort((a, b) {
        final ventas = b.value.compareTo(a.value);
        return ventas != 0 ? ventas : a.key.compareTo(b.key);
      });
    final diaTope = diasOrdenados.isEmpty
        ? 'Sin ventas registradas'
        : '${_nombreDia(diasOrdenados.first.key)} '
              '(${diasOrdenados.first.value.toStringAsFixed(2)} Bs)';

    var productoMayorMargen = 'Sin productos en menú';
    var margenMayor = double.negativeInfinity;
    for (final producto in menu) {
      final costo = producto.receta.fold<double>(
        0,
        (total, ingrediente) =>
            total +
            ingrediente.cantidad *
                _costoUnitarioActual(
                  ingrediente.idInsumo,
                  insumosPorId,
                  historialPrecios,
                ),
      );
      final margen = producto.precioVenta <= 0
          ? 0.0
          : (producto.precioVenta - costo) / producto.precioVenta * 100;
      if (margen > margenMayor) {
        margenMayor = margen;
        productoMayorMargen =
            '${producto.nombre} — ${margen.toStringAsFixed(1)}%';
      }
    }

    var ingredienteMasCaro = 'Sin insumos disponibles';
    var impactoMayor = double.negativeInfinity;
    var precioComercialMayor = double.negativeInfinity;
    for (final insumo in insumos) {
      final (precioComercial, unidadComercial) = switch (insumo.unidad) {
        'g' => (insumo.costoUnitario * 1000, 'kg'),
        'ml' => (insumo.costoUnitario * 1000, 'L'),
        _ => (insumo.costoUnitario, 'unid'),
      };
      final gasto = gastosPorInsumo[insumo.id] ?? 0;
      final impacto = precioComercial * gasto;
      if (impacto > impactoMayor ||
          (impacto == impactoMayor && precioComercial > precioComercialMayor)) {
        impactoMayor = impacto;
        precioComercialMayor = precioComercial;
        ingredienteMasCaro =
            '${insumo.nombre} — ${precioComercial.toStringAsFixed(2)} '
            'Bs/$unidadComercial · gasto acumulado '
            '${gasto.toStringAsFixed(2)} Bs';
      }
    }

    return _IndicadoresOperativos(
      ventasTotalesBs: ventasTotalesBs,
      costoTotalProduccionBs: costoTotalProduccion,
      gananciasNetasBs:
          ventasTotalesBs - costoTotalProduccion - perdidasMermasBs,
      perdidasMermasBs: perdidasMermasBs,
      diaTope: diaTope,
      productoMejorVendido: mejorVendido,
      productoMenosVendido: menosVendido,
      productoMayorMargen: productoMayorMargen,
      ingredienteMasCaro: ingredienteMasCaro,
      insumoMayorMerma: insumoMayorMerma,
      rankingProductos: List.unmodifiable(rankingProductos),
    );
  }

  double _costoUnitarioActual(
    String idInsumo,
    Map<String, Insumo> insumosPorId,
    List<PrecioHistorico> historialPrecios,
  ) {
    final insumo = insumosPorId[idInsumo];
    if (insumo != null) {
      return insumo.costoUnitario;
    }
    final precios =
        historialPrecios.where((precio) => precio.idInsumo == idInsumo).toList()
          ..sort((a, b) => b.fecha.compareTo(a.fecha));
    if (precios.isEmpty) {
      throw StateError('No hay costo registrado para el insumo $idInsumo.');
    }
    return precios.first.precioUnitario;
  }

  double _costoUnitarioPorId(
    String idInsumo,
    List<Insumo> insumos,
    List<PrecioHistorico> historialPrecios,
  ) {
    final insumo = _buscarInsumo(insumos, idInsumo);
    if (insumo != null) {
      return insumo.costoUnitario;
    }
    return _costoUnitarioActual(
      idInsumo,
      const <String, Insumo>{},
      historialPrecios,
    );
  }

  String _resumenProducto(
    ({ProductoMenu producto, double cantidad, double ventas}) dato,
  ) {
    return '${dato.producto.nombre} '
        '(${_formatearCantidad(dato.cantidad)} unid · '
        '${dato.ventas.toStringAsFixed(2)} Bs)';
  }

  String _nombreDia(int dia) {
    const nombres = [
      'Lunes',
      'Martes',
      'Miércoles',
      'Jueves',
      'Viernes',
      'Sábado',
      'Domingo',
    ];
    return nombres[dia - 1];
  }

  _ProyeccionInsumo _crearProyeccion({
    required Insumo insumo,
    required List<ProductoMenu> menu,
    required List<Pedido> pedidos,
    required List<RegistroMerma> mermas,
  }) {
    var consumoPedidos = 0.0;
    for (final pedido in pedidos) {
      for (final item in pedido.items) {
        final producto = _buscarProducto(menu, item.idProducto);
        if (producto == null) {
          continue;
        }
        for (final ingrediente in producto.receta) {
          if (ingrediente.idInsumo == insumo.id) {
            consumoPedidos += ingrediente.cantidad * item.cantidad;
          }
        }
      }
    }

    final mermaHistorica = mermas
        .where((merma) => merma.idInsumo == insumo.id)
        .fold<double>(0, (total, merma) => total + merma.cantidadPerdida);
    final stockProyectado =
        insumo.stockActual - consumoPedidos - mermaHistorica;
    final cantidadAComprar = (insumo.stockMinimo - stockProyectado)
        .clamp(0, double.infinity)
        .toDouble();

    return _ProyeccionInsumo(
      insumo: insumo,
      consumoPedidos: consumoPedidos,
      mermaHistorica: mermaHistorica,
      stockProyectado: stockProyectado,
      cantidadAComprar: cantidadAComprar,
    );
  }

  double _calcularImpactoMargen({
    required List<Insumo> insumos,
    required List<ProductoMenu> menu,
    required List<Pedido> pedidos,
    required List<PrecioHistorico> historialPrecios,
  }) {
    var impacto = 0.0;
    for (final pedido in pedidos) {
      for (final item in pedido.items) {
        final producto = _buscarProducto(menu, item.idProducto);
        if (producto == null) {
          continue;
        }
        var incrementoCostoProducto = 0.0;
        for (final ingrediente in producto.receta) {
          final insumo = _buscarInsumo(insumos, ingrediente.idInsumo);
          if (insumo == null) {
            continue;
          }
          final precioAnterior = _buscarPrecioInicial(
            historialPrecios,
            ingrediente.idInsumo,
          );
          if (precioAnterior != null) {
            incrementoCostoProducto +=
                ingrediente.cantidad *
                (insumo.costoUnitario - precioAnterior.precioUnitario);
          }
        }
        impacto += incrementoCostoProducto * item.cantidad;
      }
    }
    return impacto;
  }

  String _crearResumenPrecios(
    List<Insumo> insumos,
    List<PrecioHistorico> historialPrecios,
  ) {
    final variaciones = <String>[];
    for (final insumo in insumos) {
      final precioInicial = _buscarPrecioInicial(historialPrecios, insumo.id);
      if (precioInicial == null) {
        continue;
      }
      final diferencia = insumo.costoUnitario - precioInicial.precioUnitario;
      if (diferencia > 0) {
        variaciones.add(
          '${insumo.nombre}: '
          '${precioInicial.precioUnitario.toStringAsFixed(4)} a '
          '${insumo.costoUnitario.toStringAsFixed(4)} Bs/${insumo.unidad}.',
        );
      }
    }
    if (variaciones.isEmpty) {
      return '';
    }
    return 'Alzas detectadas: ${variaciones.join(' ')}';
  }

  String _crearAjustesPrecios({
    required List<Insumo> insumos,
    required List<ProductoMenu> menu,
    required List<Pedido> pedidos,
    required List<PrecioHistorico> historialPrecios,
  }) {
    final cantidadesVendidas = <String, double>{};
    for (final pedido in pedidos) {
      for (final item in pedido.items) {
        cantidadesVendidas.update(
          item.idProducto,
          (cantidad) => cantidad + item.cantidad,
          ifAbsent: () => item.cantidad,
        );
      }
    }

    final sugerencias = <String>[];
    for (final producto in menu) {
      if (!cantidadesVendidas.containsKey(producto.id)) {
        continue;
      }
      var incrementoCosto = 0.0;
      for (final ingrediente in producto.receta) {
        final insumo = _buscarInsumo(insumos, ingrediente.idInsumo);
        final precioInicial = _buscarPrecioInicial(
          historialPrecios,
          ingrediente.idInsumo,
        );
        if (insumo == null || precioInicial == null) {
          continue;
        }
        incrementoCosto +=
            ingrediente.cantidad *
            (insumo.costoUnitario - precioInicial.precioUnitario);
      }
      if (incrementoCosto > 0) {
        sugerencias.add(
          '${producto.nombre}: revisar Bs '
          '${producto.precioVenta.toStringAsFixed(2)} a Bs '
          '${(producto.precioVenta + incrementoCosto).toStringAsFixed(2)} '
          'para compensar Bs ${incrementoCosto.toStringAsFixed(2)} de costo '
          'adicional por unidad.',
        );
      }
    }
    return sugerencias.isEmpty
        ? 'No se sugiere un ajuste inmediato: no hay alzas historicas '
              'aplicables a los productos vendidos.'
        : 'Para preservar el margen unitario frente al precio historico: '
              '${sugerencias.join(' ')}';
  }

  PrecioHistorico? _buscarPrecioInicial(
    List<PrecioHistorico> historialPrecios,
    String idInsumo,
  ) {
    PrecioHistorico? inicial;
    for (final precio in historialPrecios) {
      if (precio.idInsumo != idInsumo) {
        continue;
      }
      if (inicial == null || precio.fecha.isBefore(inicial.fecha)) {
        inicial = precio;
      }
    }
    return inicial;
  }

  Insumo? _buscarInsumo(List<Insumo> insumos, String id) {
    for (final insumo in insumos) {
      if (insumo.id == id) {
        return insumo;
      }
    }
    return null;
  }

  ProductoMenu? _buscarProducto(List<ProductoMenu> menu, String id) {
    for (final producto in menu) {
      if (producto.id == id) {
        return producto;
      }
    }
    return null;
  }

  String _formatearCantidad(double cantidad) =>
      cantidad == cantidad.roundToDouble()
      ? cantidad.toStringAsFixed(0)
      : cantidad.toStringAsFixed(2);
}

class _ProyeccionInsumo {
  const _ProyeccionInsumo({
    required this.insumo,
    required this.consumoPedidos,
    required this.mermaHistorica,
    required this.stockProyectado,
    required this.cantidadAComprar,
  });

  final Insumo insumo;
  final double consumoPedidos;
  final double mermaHistorica;
  final double stockProyectado;
  final double cantidadAComprar;
}

class _IndicadoresOperativos {
  const _IndicadoresOperativos({
    required this.ventasTotalesBs,
    required this.costoTotalProduccionBs,
    required this.gananciasNetasBs,
    required this.perdidasMermasBs,
    required this.diaTope,
    required this.productoMejorVendido,
    required this.productoMenosVendido,
    required this.productoMayorMargen,
    required this.ingredienteMasCaro,
    required this.insumoMayorMerma,
    required this.rankingProductos,
  });

  final double ventasTotalesBs;
  final double costoTotalProduccionBs;
  final double gananciasNetasBs;
  final double perdidasMermasBs;
  final String diaTope;
  final String productoMejorVendido;
  final String productoMenosVendido;
  final String productoMayorMargen;
  final String ingredienteMasCaro;
  final String insumoMayorMerma;
  final List<Map<String, dynamic>> rankingProductos;
}
