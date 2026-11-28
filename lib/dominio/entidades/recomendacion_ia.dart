class RecomendacionIa {
  const RecomendacionIa({
    required this.titulo,
    required this.analisisImpacto,
    required this.planComprasSugerido,
    required this.ajustePreciosSugerido,
    required this.comparacionReglaTradicional,
    required this.origen,
    required this.aprobadaPorAdmin,
  });

  final String titulo;
  final String analisisImpacto;
  final String planComprasSugerido;
  final String ajustePreciosSugerido;
  final String comparacionReglaTradicional;
  final String origen;
  final bool aprobadaPorAdmin;
}
