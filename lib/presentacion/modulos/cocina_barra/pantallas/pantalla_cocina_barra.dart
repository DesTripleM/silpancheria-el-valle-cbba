import 'package:flutter/material.dart';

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
                        ? Icons.soup_kitchen_rounded
                        : Icons.local_bar_rounded,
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
            return Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(
                children: [
                  Container(
                    width: 30,
                    height: 30,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: color.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(9),
                    ),
                    child: Text(
                      item.cantidad.toStringAsFixed(0),
                      style: TextStyle(
                        color: color,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      esIngles ? producto.nombreIngles : producto.nombre,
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
                estaListo ? Icons.check_circle_outline : Icons.arrow_forward,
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
              Icons.task_alt_rounded,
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
