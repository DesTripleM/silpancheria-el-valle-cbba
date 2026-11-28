class RecomendacionIa {
  const RecomendacionIa({
    required this.titulo,
    required this.analisisImpacto,
    required this.planComprasSugerido,
    required this.ajustePreciosSugerido,
    required this.comparacionReglaTradicional,
    required this.origen,
    required this.aprobadaPorAdmin,
    required this.ventasTotalesBs,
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

  final String titulo;
  final String analisisImpacto;
  final String planComprasSugerido;
  final String ajustePreciosSugerido;
  final String comparacionReglaTradicional;
  final String origen;
  final bool aprobadaPorAdmin;
  final double ventasTotalesBs;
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
