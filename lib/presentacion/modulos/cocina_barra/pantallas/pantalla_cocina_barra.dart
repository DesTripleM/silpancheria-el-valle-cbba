import 'package:flutter/material.dart';

import 'package:hackaton/nucleo/tema/apple_icons.dart';

import '../../../../dominio/entidades/pedido.dart';
import '../../../../dominio/entidades/producto_menu.dart';
import '../../../componentes_globales/texto_bilingue.dart';
import '../../mesero_caja/controladores/controlador_silpancheria.dart';

class PantallaCocinaBarra extends StatelessWidget {
  const PantallaCocinaBarra({required this.controlador, super.key});

  final ControladorSilpancheria controlador;

  @override
  Widget build(BuildContext context) {
    final esIngles = controlador.esIngles;
    return LayoutBuilder(
      builder: (context, restricciones) {
        final anchoEscritorio = restricciones.maxWidth >= 900;
        final cocina = _PanelArea(
          controlador: controlador,
          esIngles: esIngles,
          area: 'Cocina',
        );
        final barra = _PanelArea(
          controlador: controlador,
          esIngles: esIngles,
          area: 'Barra',
        );

        return SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1400),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    TextoBilingue.mostrar(
                      esIngles,
                      'Pedidos en preparación',
                      'Active orders',
                    ),
                    style: Theme.of(context).textTheme.headlineMedium,
                  ),
                  const SizedBox(height: 5),
                  Text(
                    TextoBilingue.mostrar(
                      esIngles,
                      'Cada área recibe únicamente los productos que le corresponden.',
                      'Each station only receives its assigned items.',
                    ),
                  ),
                  const SizedBox(height: 18),
                  if (anchoEscritorio)
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(child: cocina),
                        const SizedBox(width: 18),
                        Expanded(child: barra),
                      ],
                    )
                  else ...[
                    cocina,
                    const SizedBox(height: 18),
                    barra,
                  ],
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _PanelArea extends StatelessWidget {
  const _PanelArea({
    required this.controlador,
    required this.esIngles,
    required this.area,
  });

  final ControladorSilpancheria controlador;
  final bool esIngles;
  final String area;

  bool _productoPertenece(ProductoMenu producto) => area == 'Cocina'
      ? producto.categoria == 'Platos'
      : producto.categoria == 'Bebidas';

  @override
  Widget build(BuildContext context) {
    final esCocina = area == 'Cocina';
    final color = esCocina
        ? Theme.of(context).colorScheme.primary
        : Theme.of(context).colorScheme.secondary;
    final pedidosArea = controlador.pedidos
        .map((pedido) => _crearPedidoArea(pedido))
        .whereType<_PedidoArea>()
        .toList();

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  backgroundColor: color.withValues(alpha: 0.12),
                  foregroundColor: color,
                  child: Icon(
                    esCocina
                        ? AppleIcons.soup_kitchen_rounded
                        : AppleIcons.local_bar_rounded,
                  ),
                ),
                const SizedBox(width: 11),
                Expanded(
                  child: Text(
                    TextoBilingue.mostrar(
                      esIngles,
                      esCocina ? 'COCINA · PLATOS' : 'BARRA · BEBIDAS',
                      esCocina ? 'KITCHEN · FOOD' : 'BAR · DRINKS',
                    ),
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ),
                Chip(label: Text('${pedidosArea.length}')),
              ],
            ),
            const SizedBox(height: 14),
            if (pedidosArea.isEmpty)
              _EstadoVacio(esIngles: esIngles)
            else
              ...pedidosArea.map(
                (pedidoArea) => Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: _TarjetaPedidoArea(
                    controlador: controlador,
                    pedidoArea: pedidoArea,
                    area: area,
                    esIngles: esIngles,
                    color: color,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  _PedidoArea? _crearPedidoArea(Pedido pedido) {
    final estado = area == 'Cocina' ? pedido.estadoCocina : pedido.estadoBarra;
    if (estado == 'Entregado') {
      return null;
    }

    final itemsArea = pedido.items.where((item) {
      final producto = controlador.menu
          .where((producto) => producto.id == item.idProducto)
          .firstOrNull;
      return producto != null && _productoPertenece(producto);
    }).toList();
    if (itemsArea.isEmpty) {
      return null;
    }
    return _PedidoArea(pedido: pedido, items: itemsArea, estado: estado);
  }
}

class _TarjetaPedidoArea extends StatelessWidget {
  const _TarjetaPedidoArea({
    required this.controlador,
    required this.pedidoArea,
    required this.area,
    required this.esIngles,
    required this.color,
  });

  final ControladorSilpancheria controlador;
  final _PedidoArea pedidoArea;
  final String area;
  final bool esIngles;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final siguienteEstado = _siguienteEstado(pedidoArea.estado);
    final estaListo = pedidoArea.estado == 'Listo';
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(15),
        color: Theme.of(context).colorScheme.surfaceContainerLow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  pedidoArea.pedido.id,
                  style: Theme.of(context).textTheme.titleMedium
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
              ),
              Chip(
                label: Text(_traducirEstado(pedidoArea.estado)),
                backgroundColor: estaListo
                    ? Theme.of(context).colorScheme.tertiaryContainer
                    : color.withValues(alpha: 0.12),
                side: BorderSide.none,
              ),
            ],
          ),
          Text(
            '${pedidoArea.pedido.modalidad} · '
            '${_hora(pedidoArea.pedido.fechaHora)}',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const Divider(height: 22),
          ...pedidoArea.items.map((item) {
            final producto = controlador.menu.firstWhere(
              (producto) => producto.id == item.idProducto,
            );
            final unidadProducto = area == 'Cocina'
                ? (item.cantidad == 1
                      ? TextoBilingue.mostrar(esIngles, 'PLATO', 'DISH')
                      : TextoBilingue.mostrar(esIngles, 'PLATOS', 'DISHES'))
                : (item.cantidad == 1
                      ? TextoBilingue.mostrar(esIngles, 'BEBIDA', 'DRINK')
                      : TextoBilingue.mostrar(esIngles, 'BEBIDAS', 'DRINKS'));
            return Padding(
              padding: const EdgeInsets.symmetric(vertical: 7),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Wrap(
                          spacing: 8,
                          runSpacing: 4,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Text(
                              esIngles
                                  ? producto.nombreIngles
                                  : producto.nombre,
                              style: Theme.of(context).textTheme.bodyMedium
                                  ?.copyWith(fontWeight: FontWeight.w700),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color: color.withValues(alpha: 0.14),
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(
                                  color: color.withValues(alpha: 0.32),
                                ),
                              ),
                              child: Text(
                                '${_formatearCantidad(item.cantidad)} '
                                '$unidadProducto',
                                style: TextStyle(
                                  color: color,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 0.4,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 3),
                        ...producto.receta.map((ingrediente) {
                          final insumo = controlador.insumos.firstWhere(
                            (insumo) => insumo.id == ingrediente.idInsumo,
                          );
                          final cantidadTotal =
                              ingrediente.cantidad * item.cantidad;
                          return Padding(
                            padding: const EdgeInsets.only(top: 3),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Padding(
                                  padding: const EdgeInsets.only(
                                    top: 5,
                                    right: 7,
                                  ),
                                  child: Icon(
                                    AppleIcons.circle,
                                    size: 6,
                                    color: color.withValues(alpha: 0.8),
                                  ),
                                ),
                                Expanded(
                                  child: Text(
                                    '${insumo.nombre}: '
                                    '${_formatearCantidad(ingrediente.cantidad)} '
                                    '${insumo.unidad} × '
                                    '${_formatearCantidad(item.cantidad)} = '
                                    '${_formatearCantidad(cantidadTotal)} '
                                    '${insumo.unidad}',
                                    style: Theme.of(context)
                                        .textTheme
                                        .bodySmall
                                        ?.copyWith(
                                          color: Theme.of(
                                            context,
                                          ).colorScheme.onSurfaceVariant,
                                        ),
                                  ),
                                ),
                              ],
                            ),
                          );
                        }),
                      ],
                    ),
                  ),
                ],
              ),
            );
          }),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: FilledButton.tonalIcon(
              onPressed: siguienteEstado == null
                  ? null
                  : () => controlador.cambiarEstadoArea(
                      pedidoArea.pedido.id,
                      area,
                      siguienteEstado,
                    ),
              icon: Icon(
                estaListo ? AppleIcons.check_circle_outline : AppleIcons.arrow_forward,
              ),
              label: Text(
                siguienteEstado == null
                    ? TextoBilingue.mostrar(esIngles, 'Listo', 'Ready')
                    : TextoBilingue.mostrar(
                        esIngles,
                        'Avanzar a ${_traducirEstado(siguienteEstado)}',
                        'Move to ${_traducirEstado(siguienteEstado)}',
                      ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  String? _siguienteEstado(String estado) {
    switch (estado) {
      case 'Pendiente':
        return 'En preparación';
      case 'En preparación':
        return 'Listo';
      default:
        return null;
    }
  }

  String _traducirEstado(String estado) {
    if (!esIngles) {
      return estado;
    }
    switch (estado) {
      case 'Pendiente':
        return 'Pending';
      case 'En preparación':
        return 'In progress';
      case 'Listo':
        return 'Ready';
      case 'Entregado':
        return 'Delivered';
      default:
        return estado;
    }
  }

  String _hora(DateTime fecha) =>
      '${fecha.hour.toString().padLeft(2, '0')}:'
      '${fecha.minute.toString().padLeft(2, '0')}';

  String _formatearCantidad(double cantidad) {
    if (cantidad == cantidad.roundToDouble()) {
      return cantidad.toStringAsFixed(0);
    }
    return cantidad.toStringAsFixed(2).replaceFirst(RegExp(r'0+$'), '')
        .replaceFirst(RegExp(r'\.$'), '');
  }
}

class _PedidoArea {
  const _PedidoArea({
    required this.pedido,
    required this.items,
    required this.estado,
  });

  final Pedido pedido;
  final List<ItemPedido> items;
  final String estado;
}

class _EstadoVacio extends StatelessWidget {
  const _EstadoVacio({required this.esIngles});

  final bool esIngles;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 28),
      child: Center(
        child: Column(
          children: [
            Icon(
              AppleIcons.task_alt_rounded,
              size: 38,
              color: Theme.of(context).colorScheme.secondary,
            ),
            const SizedBox(height: 8),
            Text(
              TextoBilingue.mostrar(
                esIngles,
                'No hay pedidos activos en esta área.',
                'No active orders for this station.',
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}
