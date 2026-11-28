class RegistroMerma {
  const RegistroMerma({
    required this.id,
    required this.fecha,
    required this.idInsumo,
    required this.nombreInsumo,
    required this.cantidadPerdida,
    required this.unidad,
    required this.motivo,
  });

  final String id;
  final DateTime fecha;
  final String idInsumo;
  final String nombreInsumo;
  final double cantidadPerdida;
  final String unidad;
  final String motivo;
}
