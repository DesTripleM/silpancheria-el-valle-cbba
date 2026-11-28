class Insumo {
  const Insumo({
    required this.id,
    required this.nombre,
    required this.unidad,
    required this.idProveedor,
    required this.nombreProveedor,
    required this.costoUnitario,
    required this.stockActual,
    required this.stockMinimo,
    double? stockInicial,
  }) : stockInicial = stockInicial ?? stockActual;

  final String id;
  final String nombre;
  final String unidad;
  final String idProveedor;
  final String nombreProveedor;
  final double costoUnitario;
  final double stockActual;
  final double stockMinimo;
  final double stockInicial;

  bool get estaEnAlerta => stockActual <= stockMinimo;
}
