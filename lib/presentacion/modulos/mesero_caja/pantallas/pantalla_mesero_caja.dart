import 'package:flutter/material.dart';

import 'package:hackaton/nucleo/tema/apple_icons.dart';

import '../../../../dominio/entidades/pedido.dart';
import '../../../../dominio/entidades/producto_menu.dart';
import '../../../componentes_globales/texto_bilingue.dart';
import '../controladores/controlador_silpancheria.dart';

class PantallaMeseroCaja extends StatefulWidget {
  const PantallaMeseroCaja({required this.controlador, super.key});

  final ControladorSilpancheria controlador;

  @override
  State<PantallaMeseroCaja> createState() => _EstadoPantallaMeseroCaja();
}

class _EstadoPantallaMeseroCaja extends State<PantallaMeseroCaja> {
  static const List<String> _modalidades = [
    'Mesa 1',
    'Mesa 2',
    'Mesa 3',
    'Mesa 4',
    'Para llevar',
  ];

  final Map<String, int> _cantidades = {};
  String _modalidad = 'Mesa 1';

  int get _cantidadPlatos => _cantidades.entries.fold(0, (total, entrada) {
    final producto = widget.controlador.menu.firstWhere(
      (producto) => producto.id == entrada.key,
    );
    return total + (producto.categoria == 'Platos' ? entrada.value : 0);
  });

  double get _totalBs => _cantidades.entries.fold(0, (total, entrada) {
    final producto = widget.controlador.menu.firstWhere(
      (producto) => producto.id == entrada.key,
    );
    return total + producto.precioVenta * entrada.value;
  });

  @override
  Widget build(BuildContext context) {
    final controlador = widget.controlador;
    final esIngles = controlador.esIngles;

    return LayoutBuilder(
      builder: (context, restricciones) {
        final anchoEscritorio = restricciones.maxWidth >= 900;
        final catalogo = _crearCatalogo(esIngles);
        final carrito = _crearCarrito(esIngles);

        return SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1400),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _encabezado(esIngles),
                  const SizedBox(height: 18),
                  if (anchoEscritorio)
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(flex: 7, child: catalogo),
                        const SizedBox(width: 18),
                        SizedBox(width: 350, child: carrito),
                      ],
                    )
                  else ...[
                    catalogo,
                    const SizedBox(height: 18),
                    carrito,
                  ],
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _encabezado(bool esIngles) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          TextoBilingue.mostrar(esIngles, 'Menú del día', 'Today’s menu'),
          style: Theme.of(context).textTheme.headlineMedium,
        ),
        const SizedBox(height: 4),
        Text(
          TextoBilingue.mostrar(
            esIngles,
            'Selecciona los platos y bebidas para crear un pedido.',
            'Choose food and drinks to create an order.',
          ),
          style: Theme.of(context).textTheme.bodyMedium,
        ),
      ],
    );
  }

  Widget _crearCatalogo(bool esIngles) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(AppleIcons.restaurant_menu_rounded),
                const SizedBox(width: 9),
                Text(
                  TextoBilingue.mostrar(esIngles, 'Catálogo', 'Menu'),
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ],
            ),
            const SizedBox(height: 16),
            LayoutBuilder(
              builder: (context, restricciones) {
                final columnas = restricciones.maxWidth < 520 ? 1 : 2;
                return GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: widget.controlador.menu.length,
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: columnas,
                    mainAxisSpacing: 12,
                    crossAxisSpacing: 12,
                    mainAxisExtent: 158,
                  ),
                  itemBuilder: (context, indice) {
                    final producto = widget.controlador.menu[indice];
                    return _TarjetaProducto(
                      producto: producto,
                      esIngles: esIngles,
                      cantidad: _cantidades[producto.id] ?? 0,
                      alAgregar: () => _cambiarCantidad(producto, 1),
                      alQuitar: () => _cambiarCantidad(producto, -1),
                    );
                  },
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _crearCarrito(bool esIngles) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(AppleIcons.shopping_bag_outlined),
                const SizedBox(width: 9),
                Text(
                  TextoBilingue.mostrar(esIngles, 'Nuevo pedido', 'New order'),
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ],
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<String>(
              initialValue: _modalidad,
              decoration: InputDecoration(
                labelText: TextoBilingue.mostrar(
                  esIngles,
                  'Modalidad',
                  'Order type',
                ),
              ),
              items: _modalidades
                  .map(
                    (modalidad) => DropdownMenuItem(
                      value: modalidad,
                      child: Text(
                        modalidad == 'Para llevar'
                            ? TextoBilingue.mostrar(
                                esIngles,
                                modalidad,
                                'Takeaway',
                              )
                            : modalidad,
                      ),
                    ),
                  )
                  .toList(),
              onChanged: (modalidad) {
                if (modalidad != null) {
                  setState(() => _modalidad = modalidad);
                }
              },
            ),
            if (_modalidad == 'Para llevar') ...[
              const SizedBox(height: 12),
              _AvisoEnvases(esIngles: esIngles, cantidad: _cantidadPlatos),
            ],
            const SizedBox(height: 14),
            if (_cantidades.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 22),
                child: Center(
                  child: Text(
                    TextoBilingue.mostrar(
                      esIngles,
                      'Agrega productos del catálogo.',
                      'Add products from the menu.',
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
              )
            else
              ..._cantidades.entries.map((entrada) {
                final producto = widget.controlador.menu.firstWhere(
                  (producto) => producto.id == entrada.key,
                );
                return _LineaCarrito(
                  producto: producto,
                  cantidad: entrada.value,
                  esIngles: esIngles,
                  alAgregar: () => _cambiarCantidad(producto, 1),
                  alQuitar: () => _cambiarCantidad(producto, -1),
                );
              }),
            const Divider(height: 26),
            Row(
              children: [
                Expanded(
                  child: Text(
                    TextoBilingue.mostrar(esIngles, 'Total', 'Total'),
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                Text(
                  'Bs ${_totalBs.toStringAsFixed(2)}',
                  style: Theme.of(context).textTheme.titleLarge
                      ?.copyWith(color: Theme.of(context).colorScheme.primary),
                ),
              ],
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: _cantidades.isEmpty ? null : _enviarPedido,
                icon: const Icon(AppleIcons.send_rounded),
                label: Text(
                  TextoBilingue.mostrar(
                    esIngles,
                    'Enviar pedido a Cocina y Barra',
                    'Send order to Kitchen and Bar',
                  ),
                  textAlign: TextAlign.center,
                ),
                style: FilledButton.styleFrom(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 15,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _cambiarCantidad(ProductoMenu producto, int cambio) {
    final cantidadActual = _cantidades[producto.id] ?? 0;
    final nuevaCantidad = cantidadActual + cambio;
    if (cambio > 0) {
      final cantidadesPropuestas = Map<String, int>.of(_cantidades);
      cantidadesPropuestas[producto.id] = nuevaCantidad;
      final mensaje = widget.controlador.validarDisponibilidadPedido(
        modalidad: _modalidad,
        items: _crearItemsPedido(cantidadesPropuestas),
      );
      if (mensaje != null) {
        _mostrarErrorStock(mensaje);
        return;
      }
    }
    setState(() {
      if (nuevaCantidad <= 0) {
        _cantidades.remove(producto.id);
      } else {
        _cantidades[producto.id] = nuevaCantidad;
      }
    });
  }

  void _enviarPedido() {
    final items = _crearItemsPedido(_cantidades);
    try {
      widget.controlador.registrarPedido(modalidad: _modalidad, items: items);
    } on StateError catch (error) {
      _mostrarErrorStock(error.message.toString());
      return;
    }
    setState(_cantidades.clear);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          TextoBilingue.mostrar(
            widget.controlador.esIngles,
            'Pedido enviado correctamente.',
            'Order sent successfully.',
          ),
        ),
      ),
    );
  }

  List<ItemPedido> _crearItemsPedido(Map<String, int> cantidades) {
    return cantidades.entries.map((entrada) {
      final producto = widget.controlador.menu.firstWhere(
        (producto) => producto.id == entrada.key,
      );
      return ItemPedido(
        idProducto: producto.id,
        cantidad: entrada.value.toDouble(),
        precioUnitario: producto.precioVenta,
      );
    }).toList();
  }

  void _mostrarErrorStock(String mensaje) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          backgroundColor: Theme.of(context).colorScheme.error,
          content: Text(mensaje),
        ),
      );
  }
}

/// Foto (asset) del producto para usar como icono. `null` si no hay imagen.
String? _assetProducto(ProductoMenu producto) {
  switch (producto.id) {
    case 'PROD-01':
      return 'assets/images/silpancho_clasico_cochabambino.png';
    case 'PROD-02':
      return 'assets/images/silpancho_especial.png';
    case 'PROD-03':
      return 'assets/images/trancapecho.png';
    case 'PROD-04':
      return 'assets/images/jugo_de_naranja.png';
    case 'PROD-05':
      return 'assets/images/soda_gaseosa.png';
    default:
      return null;
  }
}

/// Convierte una foto en un icono de botón Apple-style; `fallback` si no hay.
Widget _iconoImagen(String? asset, Widget fallback) {
  if (asset == null) return fallback;
  return SizedBox(
    width: 24,
    height: 24,
    child: ClipRRect(
      borderRadius: BorderRadius.circular(6),
      child: Image.asset(
        asset,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => fallback,
      ),
    ),
  );
}

class _TarjetaProducto extends StatelessWidget {
  const _TarjetaProducto({
    required this.producto,
    required this.esIngles,
    required this.cantidad,
    required this.alAgregar,
    required this.alQuitar,
  });

  final ProductoMenu producto;
  final bool esIngles;
  final int cantidad;
  final VoidCallback alAgregar;
  final VoidCallback alQuitar;

  @override
  Widget build(BuildContext context) {
    final color = producto.categoria == 'Platos'
        ? Theme.of(context).colorScheme.primaryContainer
        : Theme.of(context).colorScheme.secondaryContainer;
    final imagen = _assetProducto(producto);
    return Container(
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.35),
        borderRadius: BorderRadius.circular(15),
      ),
      child: Row(
        children: [
          // Foto/icono del producto (Apple-style).
          CircleAvatar(
            backgroundColor: color,
            backgroundImage: imagen != null ? AssetImage(imagen) : null,
            child: imagen != null
                ? null
                : Icon(
                    producto.categoria == 'Platos'
                        ? AppleIcons.dinner_dining_rounded
                        : AppleIcons.local_cafe_rounded,
                  ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  esIngles ? producto.nombreIngles : producto.nombre,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.titleSmall
                      ?.copyWith(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 5),
                Text(
                  producto.categoria == 'Platos'
                      ? TextoBilingue.mostrar(esIngles, 'Platos', 'Food')
                      : TextoBilingue.mostrar(esIngles, 'Bebidas', 'Drinks'),
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const SizedBox(height: 5),
                Text(
                  'Bs ${producto.precioVenta.toStringAsFixed(2)}',
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    color: Theme.of(context).colorScheme.primary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 4),
          Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              IconButton.filledTonal(
                tooltip: TextoBilingue.mostrar(esIngles, 'Agregar', 'Add'),
                onPressed: alAgregar,
                // Imagen del producto como icono de botón; `+` si no hay foto.
                icon: _iconoImagen(
                  imagen,
                  const Icon(AppleIcons.add_rounded),
                ),
                visualDensity: VisualDensity.compact,
              ),
              if (cantidad > 0)
                Text(
                  '$cantidad',
                  style: Theme.of(context).textTheme.labelLarge,
                ),
              if (cantidad > 0)
                IconButton(
                  tooltip: TextoBilingue.mostrar(esIngles, 'Quitar', 'Remove'),
                  onPressed: alQuitar,
                  icon: const Icon(AppleIcons.remove_rounded),
                  visualDensity: VisualDensity.compact,
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _LineaCarrito extends StatelessWidget {
  const _LineaCarrito({
    required this.producto,
    required this.cantidad,
    required this.esIngles,
    required this.alAgregar,
    required this.alQuitar,
  });

  final ProductoMenu producto;
  final int cantidad;
  final bool esIngles;
  final VoidCallback alAgregar;
  final VoidCallback alQuitar;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          Expanded(
            child: Text(
              esIngles ? producto.nombreIngles : producto.nombre,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          IconButton(
            onPressed: alQuitar,
            icon: const Icon(AppleIcons.remove_circle_outline_rounded),
            visualDensity: VisualDensity.compact,
          ),
          Text('$cantidad'),
          IconButton(
            onPressed: alAgregar,
            icon: const Icon(AppleIcons.add_circle_outline_rounded),
            visualDensity: VisualDensity.compact,
          ),
          SizedBox(
            width: 76,
            child: Text(
              'Bs ${(producto.precioVenta * cantidad).toStringAsFixed(2)}',
              textAlign: TextAlign.end,
              style: Theme.of(context).textTheme.labelLarge,
            ),
          ),
        ],
      ),
    );
  }
}

class _AvisoEnvases extends StatelessWidget {
  const _AvisoEnvases({required this.esIngles, required this.cantidad});

  final bool esIngles;
  final int cantidad;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.tertiaryContainer,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(AppleIcons.inventory_2_outlined, size: 20),
          const SizedBox(width: 9),
          Expanded(
            child: Text(
              TextoBilingue.mostrar(
                esIngles,
                'Para llevar: se descontarán $cantidad envases por los platos.',
                'Takeaway: $cantidad containers will be deducted for food items.',
              ),
            ),
          ),
        ],
      ),
    );
  }
}
