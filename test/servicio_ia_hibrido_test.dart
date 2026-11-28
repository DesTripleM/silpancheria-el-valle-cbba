import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:hackaton/datos/fuentes_datos/datos_semilla_silpancheria.dart';
import 'package:hackaton/datos/repositorios/servicio_ia_hibrido.dart';
import 'package:hackaton/nucleo/constantes/constantes_api.dart';

void main() {
  test(
    'la solicitud usa Interactions y el formato JSON estructurado',
    () async {
      final cliente = MockClient((solicitud) async {
        expect(solicitud.url.toString(), ConstantesApi.urlInteraccionesGemini);
        expect(solicitud.headers['x-goog-api-key'], 'clave-de-prueba');
        expect(solicitud.headers['api-revision'], '2026-05-20');
        final cuerpo = jsonDecode(solicitud.body) as Map<String, dynamic>;
        expect(cuerpo['model'], ConstantesApi.modeloGemini);
        expect(
          (cuerpo['response_format'] as Map<String, dynamic>)['mime_type'],
          'application/json',
        );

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
      final servicio = ServicioIaHibrido(
        cliente: cliente,
        claveApiGemini: 'clave-de-prueba',
      );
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
    },
  );

  test('el analisis local incluye compras y efecto de mermas', () async {
    final servicio = ServicioIaHibrido(
      claveApiGemini: ConstantesApi.claveApiGemini,
    );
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
    expect(recomendacion.planComprasSugerido, contains('190 g'));
    expect(
      recomendacion.analisisImpacto,
      contains('Naranja: consumo de 1000 g y merma historica de 400 g'),
    );
    expect(recomendacion.analisisImpacto, contains('Bs 2.95'));
    expect(
      recomendacion.comparacionReglaTradicional,
      contains(
        'Regla Tradicional (reorden fijo sin analisis de margen ni '
        'mermas)',
      ),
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
    expect(DatosSemillaSilpancheria.obtenerPedidosPrevios(), hasLength(3));
    expect(
      DatosSemillaSilpancheria.obtenerHistorialPreciosInicial().any(
        (precio) => precio.id == 'PH-04',
      ),
      isFalse,
    );
  });
}
