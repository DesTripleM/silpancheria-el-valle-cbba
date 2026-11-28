import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:hackaton/datos/fuentes_datos/datos_semilla_silpancheria.dart';
import 'package:hackaton/datos/repositorios/servicio_ia_hibrido.dart';
import 'package:hackaton/dominio/entidades/ingrediente_receta.dart';
import 'package:hackaton/dominio/entidades/insumo.dart';
import 'package:hackaton/dominio/entidades/mensaje_chat_ia.dart';
import 'package:hackaton/dominio/entidades/merma.dart';
import 'package:hackaton/dominio/entidades/pedido.dart';
import 'package:hackaton/dominio/entidades/producto_menu.dart';
import 'package:hackaton/dominio/entidades/tipo_consulta_offline_ia.dart';
import 'package:hackaton/nucleo/constantes/constantes_api.dart';

void main() {
  test(
    'la solicitud usa Interactions y el formato JSON estructurado',
    () async {
      final cliente = MockClient((solicitud) async {
        expect(solicitud.url.toString(), ConstantesApi.urlInteraccionesGemini);
        expect(solicitud.headers.containsKey('x-goog-api-key'), isFalse);
        final cuerpo = jsonDecode(solicitud.body) as Map<String, dynamic>;
        expect(cuerpo['model'], ConstantesApi.modeloGemini);
        expect(
          (cuerpo['response_format'] as Map<String, dynamic>)['mime_type'],
          'application/json',
        );
        final entrada = jsonDecode(cuerpo['input'] as String) as Map;
        final contexto = entrada['contexto'] as Map;
        final mermasDetalladas = contexto['mermasDetalladas'] as List;
        expect(entrada['instrucciones'], contains('desperdicio'));
        expect(mermasDetalladas, hasLength(6));
        expect(
          (mermasDetalladas.first as Map).containsKey('valorPerdidoBs'),
          isTrue,
        );
        expect(contexto['perdidasTotalesMermasBs'], greaterThan(0));

        return http.Response(
          jsonEncode({
            'steps': [
              {
                'type': 'model_output',
                'content': [
                  {
                    'type': 'text',
                    'text': jsonEncode({
                      'titulo': 'Recomendacion de prueba',
                      'analisisImpacto': 'Impacto de prueba',
                      'planComprasSugerido': 'Plan de prueba',
                      'ajustePreciosSugerido': 'Ajuste de prueba',
                      'comparacionReglaTradicional': 'Comparacion de prueba',
                    }),
                  },
                ],
              },
            ],
          }),
          200,
        );
      });
      final servicio = ServicioIaHibrido(cliente: cliente);
      addTearDown(servicio.cerrar);

      final recomendacion = await servicio.generarRecomendacionOperativa(
        insumos: DatosSemillaSilpancheria.obtenerInsumosIniciales(),
        menu: DatosSemillaSilpancheria.obtenerMenuOficial(),
        pedidos: DatosSemillaSilpancheria.obtenerPedidosPrevios(),
        mermas: DatosSemillaSilpancheria.obtenerMermasIniciales(),
        historialPrecios:
            DatosSemillaSilpancheria.obtenerHistorialPreciosInicial(),
      );

      expect(recomendacion.titulo, 'Recomendacion de prueba');
      expect(recomendacion.origen, 'Gemini IA');
      expect(recomendacion.aprobadaPorAdmin, isFalse);
      expect(recomendacion.rankingProductos, hasLength(5));
      expect(recomendacion.ventasTotalesBs, 0);
      expect(recomendacion.diaTope, 'Sin ventas registradas');
    },
  );

  test('el analisis local incluye compras y efecto de mermas', () async {
    final cliente = MockClient(
      (_) async => throw http.ClientException('proxy no disponible'),
    );
    final servicio = ServicioIaHibrido(cliente: cliente);
    addTearDown(servicio.cerrar);

    final recomendacion = await servicio.generarRecomendacionOperativa(
      insumos: DatosSemillaSilpancheria.obtenerInsumosIniciales(),
      menu: DatosSemillaSilpancheria.obtenerMenuOficial(),
      pedidos: DatosSemillaSilpancheria.obtenerPedidosPrevios(),
      mermas: DatosSemillaSilpancheria.obtenerMermasIniciales(),
      historialPrecios:
          DatosSemillaSilpancheria.obtenerHistorialPreciosInicial(),
    );

    expect(recomendacion.origen, 'Motor Local Offline');
    expect(recomendacion.aprobadaPorAdmin, isFalse);
    expect(
      recomendacion.planComprasSugerido,
      contains('No se requieren compras'),
    );
    expect(
      recomendacion.analisisImpacto,
      contains('Naranja: consumo de 0 g y merma historica de 400 g'),
    );
    expect(
      recomendacion.comparacionReglaTradicional,
      contains(
        'Regla Tradicional (reorden fijo sin analisis de margen ni '
        'mermas)',
      ),
    );
  });

  test('el chat envia contexto y acepta texto libre de Gemini', () async {
    final cliente = MockClient((solicitud) async {
      final cuerpo = jsonDecode(solicitud.body) as Map<String, dynamic>;
      expect(cuerpo['modo'], 'chat');
      final entrada = jsonDecode(cuerpo['input'] as String) as Map;
      expect(entrada['preguntaActual'], '¿Qué proveedor debo revisar?');
      expect((entrada['historial'] as List).single['rol'], 'asistente');
      expect(
        (entrada['contextoActual'] as Map).containsKey('inventarioActual'),
        isTrue,
      );
      final contexto = entrada['contextoActual'] as Map;
      expect(contexto['mermasDetalladas'], hasLength(6));
      expect(contexto['perdidasTotalesMermasBs'], greaterThan(0));
      return http.Response(
        jsonEncode({'output_text': 'Revisa primero el historial de precios.'}),
        200,
      );
    });
    final servicio = ServicioIaHibrido(cliente: cliente);
    addTearDown(servicio.cerrar);

    final respuesta = await servicio.responderEnChat(
      pregunta: '¿Qué proveedor debo revisar?',
      historial: const [
        MensajeChatIa(
          remitente: RemitenteMensajeIa.asistente,
          contenido: 'Diagnóstico inicial.',
        ),
      ],
      insumos: DatosSemillaSilpancheria.obtenerInsumosIniciales(),
      menu: DatosSemillaSilpancheria.obtenerMenuOficial(),
      pedidos: const [],
      mermas: DatosSemillaSilpancheria.obtenerMermasIniciales(),
      historialPrecios:
          DatosSemillaSilpancheria.obtenerHistorialPreciosInicial(),
    );

    expect(respuesta, 'Revisa primero el historial de precios.');
  });

  test('el servicio genera las tres consultas offline sin API', () {
    final servicio = ServicioIaHibrido(
      cliente: MockClient((_) async => throw StateError('No debe conectarse')),
    );
    addTearDown(servicio.cerrar);
    final insumos = DatosSemillaSilpancheria.obtenerInsumosIniciales();
    final menu = DatosSemillaSilpancheria.obtenerMenuOficial();
    final pedidos = DatosSemillaSilpancheria.obtenerPedidosPrevios();
    final mermas = DatosSemillaSilpancheria.obtenerMermasIniciales();
    final historialPrecios =
        DatosSemillaSilpancheria.obtenerHistorialPreciosInicial();

    for (final consulta in TipoConsultaOfflineIa.values) {
      final respuesta = servicio.generarConsultaOffline(
        consulta: consulta,
        insumos: insumos,
        menu: menu,
        pedidos: pedidos,
        mermas: mermas,
        historialPrecios: historialPrecios,
      );
      final titulo = switch (consulta) {
        TipoConsultaOfflineIa.visionFutura => 'VISIÓN FUTURA',
        TipoConsultaOfflineIa.estadoActual => 'ESTADO ACTUAL',
        TipoConsultaOfflineIa.historia => 'Veredicto ejecutivo',
      };
      expect(respuesta, isNotEmpty);
      expect(respuesta, contains(titulo));
    }
  });

  test('el estado actual felicita y destaca productos de alto margen', () {
    final servicio = ServicioIaHibrido(
      cliente: MockClient((_) async => throw StateError('No debe conectarse')),
    );
    addTearDown(servicio.cerrar);
    final insumos = [
      const Insumo(
        id: 'INS-01',
        nombre: 'Harina',
        unidad: 'g',
        idProveedor: 'PROV-01',
        nombreProveedor: 'Proveedor A',
        costoUnitario: 0.1,
        stockActual: 100,
        stockMinimo: 10,
      ),
    ];
    final menu = [
      const ProductoMenu(
        id: 'PROD-01',
        nombre: 'Menú estrella',
        nombreIngles: 'Star menu',
        categoria: 'Platos',
        areaDestino: 'Cocina',
        precioVenta: 10,
        receta: [IngredienteReceta(idInsumo: 'INS-01', cantidad: 1)],
      ),
    ];

    final respuesta = servicio.generarConsultaOffline(
      consulta: TipoConsultaOfflineIa.estadoActual,
      insumos: insumos,
      menu: menu,
      pedidos: [
        Pedido(
          id: 'PED-01',
          fechaHora: DateTime(2026, 11, 28),
          modalidad: 'Mesa 1',
          items: const [
            ItemPedido(idProducto: 'PROD-01', cantidad: 1, precioUnitario: 10),
          ],
          estadoCocina: 'Listo',
          estadoBarra: 'Listo',
        ),
      ],
      mermas: const [],
      historialPrecios: const [],
    );

    expect(respuesta, contains('¡Felicitaciones'));
    expect(respuesta, contains('Menú estrella (99.0% margen)'));
  });

  test('el motor local calcula indicadores financieros y ranking', () async {
    final cliente = MockClient(
      (_) async => throw http.ClientException('proxy no disponible'),
    );
    final servicio = ServicioIaHibrido(cliente: cliente);
    addTearDown(servicio.cerrar);
    final insumos = [
      const Insumo(
        id: 'INS-01',
        nombre: 'Harina',
        unidad: 'g',
        idProveedor: 'PROV-01',
        nombreProveedor: 'Proveedor A',
        costoUnitario: 0.5,
        stockActual: 10,
        stockMinimo: 2,
      ),
      const Insumo(
        id: 'INS-02',
        nombre: 'Aceite',
        unidad: 'ml',
        idProveedor: 'PROV-02',
        nombreProveedor: 'Proveedor B',
        costoUnitario: 1,
        stockActual: 20,
        stockMinimo: 2,
      ),
    ];
    final menu = [
      const ProductoMenu(
        id: 'PROD-01',
        nombre: 'Producto A',
        nombreIngles: 'Product A',
        categoria: 'Platos',
        areaDestino: 'Cocina',
        precioVenta: 10,
        receta: [IngredienteReceta(idInsumo: 'INS-01', cantidad: 2)],
      ),
      const ProductoMenu(
        id: 'PROD-02',
        nombre: 'Producto B',
        nombreIngles: 'Product B',
        categoria: 'Bebidas',
        areaDestino: 'Barra',
        precioVenta: 5,
        receta: [IngredienteReceta(idInsumo: 'INS-02', cantidad: 1)],
      ),
    ];

    final recomendacion = await servicio.generarRecomendacionOperativa(
      insumos: insumos,
      menu: menu,
      pedidos: [
        Pedido(
          id: 'PED-01',
          fechaHora: DateTime(2025, 1, 3),
          modalidad: 'Mesa 1',
          items: const [
            ItemPedido(idProducto: 'PROD-01', cantidad: 2, precioUnitario: 10),
            ItemPedido(idProducto: 'PROD-02', cantidad: 1, precioUnitario: 5),
          ],
          estadoCocina: 'Listo',
          estadoBarra: 'Listo',
        ),
      ],
      mermas: [
        RegistroMerma(
          id: 'MER-01',
          fecha: DateTime(2025, 1, 3),
          idInsumo: 'INS-02',
          nombreInsumo: 'Aceite',
          cantidadPerdida: 2,
          unidad: 'ml',
          motivo: 'Derrame',
        ),
      ],
      historialPrecios: const [],
    );

    expect(recomendacion.ventasTotalesBs, 25);
    expect(recomendacion.perdidasMermasBs, 2);
    expect(recomendacion.gananciasNetasBs, 20);
    expect(recomendacion.diaTope, 'Viernes (25.00 Bs)');
    expect(
      recomendacion.productoMejorVendido,
      'Producto A (2 unid · 20.00 Bs)',
    );
    expect(recomendacion.productoMenosVendido, 'Producto B (1 unid · 5.00 Bs)');
    expect(recomendacion.productoMayorMargen, 'Producto A — 90.0%');
    expect(recomendacion.ingredienteMasCaro, contains('Aceite — 1000.00 Bs/L'));
    expect(recomendacion.rankingProductos, hasLength(2));
    expect(
      recomendacion.rankingProductos.first['nombreProducto'],
      'Producto A',
    );
    expect(
      (recomendacion.rankingProductos.first['ventasBs'] as num).toDouble(),
      20,
    );
  });

  test('los datos semilla contienen el catalogo y los registros oficiales', () {
    expect(DatosSemillaSilpancheria.obtenerInsumosIniciales(), hasLength(13));
    expect(DatosSemillaSilpancheria.obtenerMenuOficial(), hasLength(5));
    expect(
      DatosSemillaSilpancheria.obtenerHistorialPreciosInicial(),
      hasLength(9),
    );
    expect(DatosSemillaSilpancheria.obtenerMermasIniciales(), hasLength(6));
    expect(DatosSemillaSilpancheria.obtenerPedidosPrevios(), isEmpty);
    expect(
      DatosSemillaSilpancheria.obtenerHistorialPreciosInicial().any(
        (precio) => precio.id == 'PH-04',
      ),
      isFalse,
    );
  });
}
