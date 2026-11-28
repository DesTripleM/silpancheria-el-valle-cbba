class ItemPedido {
  const ItemPedido({
    required this.idProducto,
    required this.cantidad,
    required this.precioUnitario,
  });

  final String idProducto;
  final double cantidad;
  final double precioUnitario;
}

class Pedido {
  const Pedido({
    required this.id,
    required this.fechaHora,
    required this.modalidad,
    required this.items,
    required this.estadoCocina,
    required this.estadoBarra,
  });

  final String id;
  final DateTime fechaHora;
  final String modalidad;
  final List<ItemPedido> items;
  final String estadoCocina;
  final String estadoBarra;

  double get totalBs => items.fold(
    0,
    (total, item) => total + item.cantidad * item.precioUnitario,
  );

  bool get esParaLlevar => modalidad == 'Para llevar';
}
