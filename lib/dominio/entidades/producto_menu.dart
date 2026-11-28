import 'ingrediente_receta.dart';

class ProductoMenu {
  const ProductoMenu({
    required this.id,
    required this.nombre,
    required this.nombreIngles,
    required this.categoria,
    required this.areaDestino,
    required this.precioVenta,
    required this.receta,
  });

  final String id;
  final String nombre;
  final String nombreIngles;
  final String categoria;
  final String areaDestino;
  final double precioVenta;
  final List<IngredienteReceta> receta;
}
