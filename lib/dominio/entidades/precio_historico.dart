class PrecioHistorico {
  const PrecioHistorico({
    required this.id,
    required this.idInsumo,
    required this.idProveedor,
    required this.fecha,
    required this.precioUnitario,
    required this.unidad,
    required this.observacion,
  });

  final String id;
  final String idInsumo;
  final String idProveedor;
  final DateTime fecha;
  final double precioUnitario;
  final String unidad;
  final String observacion;
}
