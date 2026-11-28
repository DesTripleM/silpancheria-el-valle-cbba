import 'dart:async';
import 'dart:convert';
import 'dart:developer' as developer;

import 'package:http/http.dart' as http;

import '../../dominio/contratos/contrato_ia.dart';
import '../../dominio/entidades/insumo.dart';
import '../../dominio/entidades/merma.dart';
import '../../dominio/entidades/pedido.dart';
import '../../dominio/entidades/precio_historico.dart';
import '../../dominio/entidades/producto_menu.dart';
import '../../dominio/entidades/recomendacion_ia.dart';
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
    final contexto = {
      'inventarioActual': insumos.map(_insumoComoMapa).toList(),
      'alertasStockMinimo': insumos
          .where((insumo) => insumo.estaEnAlerta)
          .map(_insumoComoMapa)
          .toList(),
      'menuYRecetas': menu.map(_productoComoMapa).toList(),
      'pedidosRecientes': pedidos.map(_pedidoComoMapa).toList(),
      'mermasHistoricas': mermas.map(_mermaComoMapa).toList(),
      'variacionesDeCostos': historialPrecios
          .map(_precioHistoricoComoMapa)
          .toList(),
    };

    return {
      'model': ConstantesApi.modeloGemini,
      'input': jsonEncode({
        'instrucciones':
            'Analiza el inventario, las alertas de stock minimo, el consumo '
            'derivado de pedidos, las variaciones de costos y las mermas. '
            'Calcula necesidades de compra considerando demanda y perdidas, '
            'evalua el impacto de costos en el margen y compara explicitamente '
            'con la Regla Tradicional (reorden fijo sin analisis de margen ni '
            'mermas). Responde unicamente con los campos del esquema JSON.',
        'contexto': contexto,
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
    final unidadesPorProducto = {
      for (final producto in menu) producto.id: 0.0,
    };
    final ventasPorProducto = {
      for (final producto in menu) producto.id: 0.0,
    };
    final ventasPorDia = <int, double>{};
    final gastosPorInsumo = <String, double>{};

    for (final insumo in insumos) {
      gastosPorInsumo[insumo.id] =
          insumo.stockActual * insumo.costoUnitario;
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
    final rankingProductos = productos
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
          (impacto == impactoMayor &&
              precioComercial > precioComercialMayor)) {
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
      gananciasNetasBs:
          ventasTotalesBs - costoTotalProduccion - perdidasMermasBs,
      perdidasMermasBs: perdidasMermasBs,
      diaTope: diaTope,
      productoMejorVendido: mejorVendido,
      productoMenosVendido: menosVendido,
      productoMayorMargen: productoMayorMargen,
      ingredienteMasCaro: ingredienteMasCaro,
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
    final precios = historialPrecios
        .where((precio) => precio.idInsumo == idInsumo)
        .toList()
      ..sort((a, b) => b.fecha.compareTo(a.fecha));
    if (precios.isEmpty) {
      throw StateError('No hay costo registrado para el insumo $idInsumo.');
    }
    return precios.first.precioUnitario;
  }

  String _resumenProducto(
    ({
      ProductoMenu producto,
      double cantidad,
      double ventas,
    })
    dato,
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
    required this.gananciasNetasBs,
    required this.perdidasMermasBs,
    required this.diaTope,
    required this.productoMejorVendido,
    required this.productoMenosVendido,
    required this.productoMayorMargen,
    required this.ingredienteMasCaro,
    required this.rankingProductos,
  });

  final double ventasTotalesBs;
  final double gananciasNetasBs;
  final double perdidasMermasBs;
  final String diaTope;
  final String productoMejorVendido;
  final String productoMenosVendido;
  final String productoMayorMargen;
  final String ingredienteMasCaro;
  final List<Map<String, dynamic>> rankingProductos;
}
