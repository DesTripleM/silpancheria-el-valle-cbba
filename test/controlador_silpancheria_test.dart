import 'package:flutter_test/flutter_test.dart';
import 'package:hackaton/dominio/entidades/pedido.dart';
import 'package:hackaton/presentacion/modulos/mesero_caja/controladores/controlador_silpancheria.dart';

void main() {
  test('el escenario demo aplica precio, pedidos y consumos exactos', () {
    final controlador = ControladorSilpancheria();
    addTearDown(controlador.dispose);

    controlador.ejecutarEscenarioDemoOficial();

    expect(_stock(controlador, 'INS-01'), 440);
    expect(_stock(controlador, 'INS-11'), 500);
    expect(_stock(controlador, 'INS-13'), 92);
    expect(
      controlador.insumos
          .firstWhere((insumo) => insumo.id == 'INS-01')
          .costoUnitario,
      0.0560,
    );
    expect(controlador.pedidos.take(3).map((pedido) => pedido.id), [
      'PED-103',
      'PED-102',
      'PED-101',
    ]);
    expect(controlador.pedidos[1].estadoCocina, 'En preparación');
    expect(controlador.pedidos[2].estadoBarra, 'Pendiente');
  });

  test('un pedido para llevar descuenta envases solo por platos', () {
    final controlador = ControladorSilpancheria();
    addTearDown(controlador.dispose);

    controlador.registrarPedido(
      modalidad: 'Para llevar',
      items: const [
        ItemPedido(idProducto: 'PROD-01', cantidad: 2, precioUnitario: 28),
        ItemPedido(idProducto: 'PROD-04', cantidad: 3, precioUnitario: 10),
      ],
      idPersonalizado: 'PED-TEST',
    );

    expect(_stock(controlador, 'INS-13'), 98);
    expect(_stock(controlador, 'INS-01'), 2220);
    expect(_stock(controlador, 'INS-11'), 2000);
  });

  test('actualizar precio registra historial y cambia el costo de receta', () {
    final controlador = ControladorSilpancheria();
    addTearDown(controlador.dispose);
    final producto = controlador.menu.firstWhere(
      (producto) => producto.id == 'PROD-01',
    );
    final costoInicial = controlador.calcularCostoPlato(producto);
    final historialInicial = controlador.historialPrecios.length;

    controlador.actualizarPrecioInsumo('INS-01', 0.0560, 'Ajuste de prueba');

    expect(
      controlador.calcularCostoPlato(producto),
      closeTo(costoInicial + 140 * 0.008, 0.000001),
    );
    expect(controlador.historialPrecios, hasLength(historialInicial + 1));
    expect(controlador.historialPrecios.first.observacion, 'Ajuste de prueba');
  });

  test('los estados por área se actualizan de forma independiente', () {
    final controlador = ControladorSilpancheria();
    addTearDown(controlador.dispose);
    controlador.registrarPedido(
      modalidad: 'Mesa 1',
      items: const [
        ItemPedido(idProducto: 'PROD-01', cantidad: 1, precioUnitario: 28),
        ItemPedido(idProducto: 'PROD-04', cantidad: 1, precioUnitario: 10),
      ],
      idPersonalizado: 'PED-ESTADO',
    );

    controlador.cambiarEstadoArea('PED-ESTADO', 'Cocina', 'En preparación');

    expect(controlador.pedidos.first.estadoCocina, 'En preparación');
    expect(controlador.pedidos.first.estadoBarra, 'Pendiente');
  });
}

double _stock(ControladorSilpancheria controlador, String id) =>
    controlador.insumos.firstWhere((insumo) => insumo.id == id).stockActual;
