import '../entidades/insumo.dart';
import '../entidades/merma.dart';
import '../entidades/pedido.dart';
import '../entidades/precio_historico.dart';
import '../entidades/producto_menu.dart';
import '../entidades/recomendacion_ia.dart';

abstract class ServicioInteligenciaArtificial {
  Future<RecomendacionIa> generarRecomendacionOperativa({
    required List<Insumo> insumos,
    required List<ProductoMenu> menu,
    required List<Pedido> pedidos,
    required List<RegistroMerma> mermas,
    required List<PrecioHistorico> historialPrecios,
  });
}
