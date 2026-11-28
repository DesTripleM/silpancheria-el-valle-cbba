import '../entidades/insumo.dart';
import '../entidades/mensaje_chat_ia.dart';
import '../entidades/merma.dart';
import '../entidades/pedido.dart';
import '../entidades/precio_historico.dart';
import '../entidades/producto_menu.dart';
import '../entidades/recomendacion_ia.dart';
import '../entidades/tipo_consulta_offline_ia.dart';

abstract class ServicioInteligenciaArtificial {
  Future<RecomendacionIa> generarRecomendacionOperativa({
    required List<Insumo> insumos,
    required List<ProductoMenu> menu,
    required List<Pedido> pedidos,
    required List<RegistroMerma> mermas,
    required List<PrecioHistorico> historialPrecios,
  });

  Future<String> responderEnChat({
    required String pregunta,
    required List<MensajeChatIa> historial,
    required List<Insumo> insumos,
    required List<ProductoMenu> menu,
    required List<Pedido> pedidos,
    required List<RegistroMerma> mermas,
    required List<PrecioHistorico> historialPrecios,
  });

  String generarConsultaOffline({
    required TipoConsultaOfflineIa consulta,
    required List<Insumo> insumos,
    required List<ProductoMenu> menu,
    required List<Pedido> pedidos,
    required List<RegistroMerma> mermas,
    required List<PrecioHistorico> historialPrecios,
  });

  RecomendacionIa generarRecomendacionOffline({
    required List<Insumo> insumos,
    required List<ProductoMenu> menu,
    required List<Pedido> pedidos,
    required List<RegistroMerma> mermas,
    required List<PrecioHistorico> historialPrecios,
  });
}

class FalloServicioIa implements Exception {
  const FalloServicioIa(this.mensaje);

  final String mensaje;

  @override
  String toString() => mensaje;
}
