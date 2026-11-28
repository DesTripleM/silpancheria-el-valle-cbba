import 'package:flutter/material.dart';

import '../../../../dominio/entidades/insumo.dart';
import '../../../../dominio/entidades/pedido.dart';
import '../../../../dominio/entidades/producto_menu.dart';
import '../../../../dominio/entidades/recomendacion_ia.dart';
import '../../../../nucleo/tema/tema_aplicacion.dart';
import '../../../componentes_globales/tarjeta_seccion.dart';
import '../../../componentes_globales/texto_bilingue.dart';
import '../../mesero_caja/controladores/controlador_silpancheria.dart';

class PantallaAdministrador extends StatefulWidget {
  const PantallaAdministrador({required this.controlador, super.key});

  final ControladorSilpancheria controlador;

  @override
  State<PantallaAdministrador> createState() => _EstadoPantallaAdministrador();
}

class _EstadoPantallaAdministrador extends State<PantallaAdministrador> {
  final ScrollController _controlDesplazamiento = ScrollController();
  final GlobalKey _llaveInsumos = GlobalKey();
  final GlobalKey _llaveMargenes = GlobalKey();

  ControladorSilpancheria get controlador => widget.controlador;

  @override
  void dispose() {
    _controlDesplazamiento.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final esIngles = controlador.esIngles;
    return LayoutBuilder(
      builder: (context, restricciones) {
        final ancho = restricciones.maxWidth;
        final anchoTarjetaKpi = ancho >= 900
            ? (ancho - 32) / 3
            : ancho >= 600
            ? (ancho - 16) / 2
            : ancho;

        return SingleChildScrollView(
          controller: _controlDesplazamiento,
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
                      'Panel de administración',
                      'Administration dashboard',
                    ),
                    style: Theme.of(context).textTheme.headlineMedium,
                  ),
                  const SizedBox(height: 5),
                  Text(
                    TextoBilingue.mostrar(
                      esIngles,
                      'Indicadores operativos y decisiones con supervisión humana.',
                      'Operating metrics and human-supervised decisions.',
                    ),
                  ),
                  const SizedBox(height: 18),
                  Wrap(
                    spacing: 16,
                    runSpacing: 16,
                    children: [
                      SizedBox(
                        width: anchoTarjetaKpi,
                        child: _TarjetaKpi(
                          titulo: TextoBilingue.mostrar(
                            esIngles,
                            'Ventas totales',
                            'Total sales',
                          ),
                          valor:
                              'Bs ${controlador.pedidos.fold<double>(0, (total, pedido) => total + pedido.totalBs).toStringAsFixed(2)}',
                          detalle: TextoBilingue.mostrar(
                            esIngles,
                            '${controlador.pedidos.length} pedidos registrados',
                            '${controlador.pedidos.length} orders recorded',
                          ),
                          icono: Icons.payments_outlined,
                          color: Theme.of(context).colorScheme.primary,
                          alPresionar: () => _mostrarHistorialVentas(
                            context,
                            esIngles,
                          ),
                          indicarAccion: true,
                        ),
                      ),
                      SizedBox(
                        width: anchoTarjetaKpi,
                        child: _TarjetaKpi(
                          titulo: TextoBilingue.mostrar(
                            esIngles,
                            'Insumos en alerta roja',
                            'Critical stock alerts',
                          ),
                          valor: '${_insumosEnAlerta.length}',
                          detalle: TextoBilingue.mostrar(
                            esIngles,
                            'En o por debajo del mínimo',
                            'At or below minimum stock',
                          ),
                          icono: Icons.warning_amber_rounded,
                          color: _insumosEnAlerta.isEmpty
                              ? PaletaSilpancheria.verdeEsmeralda
                              : PaletaSilpancheria.rojoAlerta,
                          alPresionar: () => _desplazarA(_llaveInsumos),
                          indicarAccion: true,
                        ),
                      ),
                      SizedBox(
                        width: anchoTarjetaKpi,
                        child: _TarjetaKpi(
                          titulo: TextoBilingue.mostrar(
                            esIngles,
                            'Margen promedio del menú',
                            'Average menu margin',
                          ),
                          valor: '${_margenPromedio.toStringAsFixed(1)}%',
                          detalle: TextoBilingue.mostrar(
                            esIngles,
                            'Calculado con costos actuales',
                            'Based on current costs',
                          ),
                          icono: Icons.trending_up_rounded,
                          color: PaletaSilpancheria.verdeEsmeralda,
                          alPresionar: () => _desplazarA(_llaveMargenes),
                          indicarAccion: true,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  _crearSeccionInsumos(
                    context,
                    esIngles,
                    key: _llaveInsumos,
                  ),
                  const SizedBox(height: 18),
                  _crearSeccionMargenes(
                    esIngles,
                    ancho,
                    key: _llaveMargenes,
                  ),
                  const SizedBox(height: 18),
                  _crearSeccionIa(context, esIngles, ancho),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  List<Insumo> get _insumosEnAlerta =>
      controlador.insumos.where((insumo) => insumo.estaEnAlerta).toList();

  double get _margenPromedio {
    if (controlador.menu.isEmpty) {
      return 0;
    }
    return controlador.menu
            .map(controlador.calcularMargenPorcentaje)
            .fold<double>(0, (total, margen) => total + margen) /
        controlador.menu.length;
  }

  void _desplazarA(GlobalKey llave) {
    final contexto = llave.currentContext;
    if (contexto == null) {
      return;
    }
    Scrollable.ensureVisible(
      contexto,
      duration: const Duration(milliseconds: 550),
      curve: Curves.easeInOutCubic,
      alignment: 0.06,
    );
  }

  Widget _crearSeccionInsumos(
    BuildContext context,
    bool esIngles, {
    required Key key,
  }) {
    return TarjetaSeccion(
      key: key,
      titulo: TextoBilingue.mostrar(
        esIngles,
        'Control de proveedores e insumos',
        'Supplier and inventory control',
      ),
      subtitulo: TextoBilingue.mostrar(
        esIngles,
        'Stock actual comparado con el nivel mínimo de reposición.',
        'Current stock compared with the minimum reorder level.',
      ),
      icono: Icons.inventory_2_outlined,
      child: Column(
        children: controlador.insumos
            .map(
              (insumo) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _FilaInsumo(
                  insumo: insumo,
                  esIngles: esIngles,
                  costoAnterior: _costoBaseAnterior(insumo),
                  alEditar: () => _editarPrecio(context, insumo),
                  alAplicarAlza: insumo.id == 'INS-01'
                      ? () => controlador.actualizarPrecioInsumo(
                          insumo.id,
                          0.0560,
                          '56.00 Bs/kg — Alza +16.67% Caso Práctico',
                        )
                      : null,
                ),
              ),
            )
            .toList(),
      ),
    );
  }

  Widget _crearSeccionMargenes(
    bool esIngles,
    double ancho, {
    required Key key,
  }) {
    final filas = controlador.menu.map((producto) {
      return _FilaMargen(
        producto: producto,
        costoBaseAnterior: _calcularCostoBaseAnteriorProducto(producto),
        costoActual: controlador.calcularCostoPlato(producto),
        margen: controlador.calcularMargenPorcentaje(producto),
        esIngles: esIngles,
      );
    }).toList();

    return TarjetaSeccion(
      key: key,
      titulo: TextoBilingue.mostrar(
        esIngles,
        'Costos y márgenes en tiempo real',
        'Live costs and margins',
      ),
      subtitulo: TextoBilingue.mostrar(
        esIngles,
        'Costo directo por receta y margen bruto de cada producto.',
        'Direct recipe cost and gross margin for each menu item.',
      ),
      icono: Icons.query_stats_rounded,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (ancho < 1100)
            ...filas.map(
              (fila) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: fila,
              ),
            )
          else
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: DataTable(
                columns: [
                  DataColumn(
                    label: SizedBox(
                      width: 240,
                      child: Text(
                        TextoBilingue.mostrar(esIngles, 'Producto', 'Product'),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ),
                  DataColumn(
                    label: SizedBox(
                      width: 120,
                      child: Text(
                        TextoBilingue.mostrar(
                          esIngles,
                          'Precio venta',
                          'Sale price',
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    numeric: true,
                  ),
                  DataColumn(
                    label: SizedBox(
                      width: 180,
                      child: Text(
                        TextoBilingue.mostrar(
                          esIngles,
                          'Costo base anterior',
                          'Previous base cost',
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    numeric: true,
                  ),
                  DataColumn(
                    label: SizedBox(
                      width: 125,
                      child: Text(
                        TextoBilingue.mostrar(
                          esIngles,
                          'Costo actual',
                          'Current cost',
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    numeric: true,
                  ),
                  DataColumn(
                    label: SizedBox(
                      width: 120,
                      child: Text(
                        TextoBilingue.mostrar(
                          esIngles,
                          'Margen bruto',
                          'Margin',
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    numeric: true,
                  ),
                ],
                rows: filas
                    .map(
                      (fila) => DataRow(
                        cells: [
                          DataCell(fila.productoNombre),
                          DataCell(fila.precioVenta),
                          DataCell(fila.costoBase),
                          DataCell(fila.costoActualWidget),
                          DataCell(fila.margenBruto),
                        ],
                      ),
                    )
                    .toList(),
              ),
            ),
          const SizedBox(height: 8),
          ...controlador.menu.map(
            (producto) => Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: _DesgloseReceta(
                producto: producto,
                insumos: controlador.insumos,
                esIngles: esIngles,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _crearSeccionIa(BuildContext context, bool esIngles, double ancho) {
    final recomendacion = controlador.recomendacionActual;
    return TarjetaSeccion(
      titulo: TextoBilingue.mostrar(
        esIngles,
        'Asistente IA de decisiones · 25 pts',
        'AI decision assistant · 25 pts',
      ),
      subtitulo: TextoBilingue.mostrar(
        esIngles,
        'La recomendación requiere aprobación del administrador.',
        'Recommendations require administrator approval.',
      ),
      icono: Icons.auto_awesome_rounded,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          FilledButton.icon(
            onPressed: controlador.cargandoIa
                ? null
                : controlador.consultarInteligenciaArtificial,
            icon: controlador.cargandoIa
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.psychology_alt_rounded),
            label: Text(
              TextoBilingue.mostrar(
                esIngles,
                'Analizar operación con IA',
                'Analyze operation with AI',
              ),
            ),
          ),
          if (recomendacion != null) ...[
            const SizedBox(height: 16),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Chip(
                  avatar: const Icon(Icons.auto_awesome, size: 18),
                  label: Text(recomendacion.origen),
                ),
                if (recomendacion.aprobadaPorAdmin)
                  Chip(
                    avatar: const Icon(Icons.verified_outlined, size: 18),
                    label: Text(
                      TextoBilingue.mostrar(
                        esIngles,
                        'Aprobada por administración',
                        'Approved by administrator',
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              recomendacion.titulo,
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 12),
            if (ancho >= 1100)
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: _tarjetaTradicional(context, esIngles)),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _tarjetaRecomendacion(context, recomendacion),
                  ),
                ],
              )
            else ...[
              _tarjetaTradicional(context, esIngles),
              const SizedBox(height: 12),
              _tarjetaRecomendacion(context, recomendacion),
            ],
            const SizedBox(height: 12),
            Text(
              TextoBilingue.mostrar(
                esIngles,
                'Análisis de impacto',
                'Impact analysis',
              ),
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 5),
            Text(recomendacion.analisisImpacto),
            const SizedBox(height: 10),
            Text(
              TextoBilingue.mostrar(
                esIngles,
                'Ajuste de precios sugerido',
                'Suggested price adjustment',
              ),
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 5),
            Text(recomendacion.ajustePreciosSugerido),
            const SizedBox(height: 12),
            FilledButton.icon(
              onPressed: recomendacion.aprobadaPorAdmin
                  ? null
                  : controlador.aprobarRecomendacionIa,
              icon: const Icon(Icons.fact_check_outlined),
              label: Text(
                TextoBilingue.mostrar(
                  esIngles,
                  'Aprobar y ejecutar plan de compra (Supervisión Humana)',
                  'Approve and execute purchase plan (Human oversight)',
                ),
                textAlign: TextAlign.center,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _tarjetaTradicional(BuildContext context, bool esIngles) {
    return _TarjetaComparativa(
      titulo: TextoBilingue.mostrar(
        esIngles,
        'Método tradicional',
        'Traditional method',
      ),
      icono: Icons.rule_rounded,
      color: Theme.of(context).colorScheme.outline,
      texto: TextoBilingue.mostrar(
        esIngles,
        'Reorden fijo al llegar al mínimo. No anticipa el consumo de pedidos ni integra mermas y variaciones de costo al analizar el margen.',
        'Fixed reorder at minimum stock. It does not forecast order demand or include waste and cost changes in margin analysis.',
      ),
    );
  }

  Widget _tarjetaRecomendacion(
    BuildContext context,
    RecomendacionIa recomendacion,
  ) {
    return _TarjetaComparativa(
      titulo: TextoBilingue.mostrar(
        controlador.esIngles,
        'Recomendación IA',
        'AI recommendation',
      ),
      icono: Icons.auto_awesome_rounded,
      color: Theme.of(context).colorScheme.primary,
      texto:
          '${TextoBilingue.mostrar(controlador.esIngles, 'Compras', 'Purchases')}: '
          '${recomendacion.planComprasSugerido}\n\n'
          '${TextoBilingue.mostrar(controlador.esIngles, 'Comparación', 'Comparison')}: '
          '${recomendacion.comparacionReglaTradicional}',
    );
  }

  double _costoBaseAnterior(Insumo insumo) {
    final historial =
        controlador.historialPrecios
            .where((precio) => precio.idInsumo == insumo.id)
            .toList()
          ..sort((a, b) => b.fecha.compareTo(a.fecha));
    if (historial.isEmpty) {
      return insumo.costoUnitario;
    }
    if ((historial.first.precioUnitario - insumo.costoUnitario).abs() <
            0.0000001 &&
        historial.length > 1) {
      return historial[1].precioUnitario;
    }
    return historial.first.precioUnitario;
  }

  double _calcularCostoBaseAnteriorProducto(ProductoMenu producto) {
    return producto.receta.fold<double>(0, (total, ingrediente) {
      final insumo = controlador.insumos.firstWhere(
        (insumo) => insumo.id == ingrediente.idInsumo,
      );
      return total + ingrediente.cantidad * _costoBaseAnterior(insumo);
    });
  }

  Future<void> _mostrarHistorialVentas(
    BuildContext context,
    bool esIngles,
  ) async {
    final pedidos = controlador.pedidos;
    final totalVentas = pedidos.fold<double>(
      0,
      (total, pedido) => total + pedido.totalBs,
    );
    final totalProduccion = pedidos.fold<double>(
      0,
      (total, pedido) => total + _calcularCostoPedido(pedido),
    );
    final gananciaTotal = totalVentas - totalProduccion;
    final dimensiones = MediaQuery.sizeOf(context);

    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(
          TextoBilingue.mostrar(
            esIngles,
            'Historial completo de ventas',
            'Complete sales history',
          ),
        ),
        content: SizedBox(
          width: dimensiones.width < 720 ? dimensiones.width * 0.78 : 620,
          height: dimensiones.height < 720
              ? dimensiones.height * 0.52
              : 430,
          child: Column(
            children: [
              Expanded(
                child: pedidos.isEmpty
                    ? Center(
                        child: Text(
                          TextoBilingue.mostrar(
                            esIngles,
                            'Aún no hay pedidos registrados.',
                            'No orders have been recorded yet.',
                          ),
                        ),
                      )
                    : ListView.separated(
                        itemCount: pedidos.length,
                        separatorBuilder: (_, _) => const Divider(height: 1),
                        itemBuilder: (context, indice) {
                          final pedido = pedidos[indice];
                          final costo = _calcularCostoPedido(pedido);
                          final ganancia = pedido.totalBs - costo;
                          return ExpansionTile(
                            tilePadding: EdgeInsets.zero,
                            title: Text(
                              '${pedido.id} · ${_formatearFecha(pedido.fechaHora)}',
                              style: Theme.of(context).textTheme.titleSmall,
                            ),
                            subtitle: Text(
                              '${pedido.modalidad} · '
                              '${TextoBilingue.mostrar(esIngles, 'Venta', 'Sale')} '
                              'Bs ${pedido.totalBs.toStringAsFixed(2)}',
                            ),
                            children: [
                              ...pedido.items.map((item) {
                                final producto = controlador.menu.firstWhere(
                                  (producto) =>
                                      producto.id == item.idProducto,
                                );
                                final costoLinea =
                                    controlador.calcularCostoPlato(producto) *
                                    item.cantidad;
                                return Padding(
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 4,
                                  ),
                                  child: Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Expanded(
                                        child: Text(
                                          '${item.cantidad.toStringAsFixed(0)}x '
                                          '${esIngles ? producto.nombreIngles : producto.nombre}',
                                        ),
                                      ),
                                      Text(
                                        'Bs ${costoLinea.toStringAsFixed(2)} / '
                                        'Bs ${(item.cantidad * item.precioUnitario).toStringAsFixed(2)}',
                                      ),
                                    ],
                                  ),
                                );
                              }),
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 8,
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    Text(
                                      '${TextoBilingue.mostrar(esIngles, 'Costo de producción', 'Production cost')}: '
                                      'Bs ${costo.toStringAsFixed(2)}',
                                    ),
                                    Text(
                                      '${TextoBilingue.mostrar(esIngles, 'Precio de venta', 'Sale price')}: '
                                      'Bs ${pedido.totalBs.toStringAsFixed(2)}',
                                    ),
                                    Text(
                                      '${TextoBilingue.mostrar(esIngles, 'Ganancia neta', 'Net profit')}: '
                                      'Bs ${ganancia.toStringAsFixed(2)}',
                                      style: TextStyle(
                                        color: ganancia < 0
                                            ? Theme.of(
                                                context,
                                              ).colorScheme.error
                                            : PaletaSilpancheria
                                                  .verdeEsmeralda,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          );
                        },
                      ),
              ),
              const Divider(height: 18),
              _ResumenFinanciero(
                esIngles: esIngles,
                totalProduccion: totalProduccion,
                totalVentas: totalVentas,
                ganancia: gananciaTotal,
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(TextoBilingue.mostrar(esIngles, 'Cerrar', 'Close')),
          ),
        ],
      ),
    );
  }

  double _calcularCostoPedido(Pedido pedido) {
    var costo = 0.0;
    var cantidadPlatos = 0.0;
    for (final item in pedido.items) {
      final producto = controlador.menu.firstWhere(
        (producto) => producto.id == item.idProducto,
      );
      costo += controlador.calcularCostoPlato(producto) * item.cantidad;
      if (pedido.esParaLlevar && producto.categoria == 'Platos') {
        cantidadPlatos += item.cantidad;
      }
    }
    if (cantidadPlatos > 0) {
      final envase = controlador.insumos.firstWhere(
        (insumo) => insumo.id == 'INS-13',
      );
      costo += cantidadPlatos * envase.costoUnitario;
    }
    return costo;
  }

  String _formatearFecha(DateTime fecha) {
    return '${fecha.day.toString().padLeft(2, '0')}/'
        '${fecha.month.toString().padLeft(2, '0')}/'
        '${fecha.year} ${fecha.hour.toString().padLeft(2, '0')}:'
        '${fecha.minute.toString().padLeft(2, '0')}';
  }

  Future<void> _editarPrecio(BuildContext context, Insumo insumo) async {
    final controladorPrecio = TextEditingController(
      text: insumo.costoUnitario.toStringAsFixed(4),
    );
    final controladorObservacion = TextEditingController();
    final formulario = GlobalKey<FormState>();
    final esIngles = controlador.esIngles;
    try {
      final datos = await showDialog<_DatosPrecio>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(
            TextoBilingue.mostrar(
              esIngles,
              'Actualizar costo · ${insumo.nombre}',
              'Update cost · ${insumo.nombre}',
            ),
          ),
          content: Form(
            key: formulario,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: controladorPrecio,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: InputDecoration(
                    labelText: TextoBilingue.mostrar(
                      esIngles,
                      'Nuevo costo por ${insumo.unidad}',
                      'New cost per ${insumo.unidad}',
                    ),
                    prefixText: 'Bs ',
                  ),
                  validator: (valor) {
                    final precio = double.tryParse(
                      (valor ?? '').replaceAll(',', '.'),
                    );
                    if (precio == null || !precio.isFinite || precio < 0) {
                      return TextoBilingue.mostrar(
                        esIngles,
                        'Ingresa un costo válido.',
                        'Enter a valid cost.',
                      );
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: controladorObservacion,
                  decoration: InputDecoration(
                    labelText: TextoBilingue.mostrar(
                      esIngles,
                      'Observación',
                      'Note',
                    ),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(
                TextoBilingue.mostrar(esIngles, 'Cancelar', 'Cancel'),
              ),
            ),
            FilledButton(
              onPressed: () {
                if (formulario.currentState!.validate()) {
                  Navigator.pop(
                    context,
                    _DatosPrecio(
                      costo: double.parse(
                        controladorPrecio.text.replaceAll(',', '.'),
                      ),
                      observacion: controladorObservacion.text.trim().isEmpty
                          ? TextoBilingue.mostrar(
                              esIngles,
                              'Actualización manual de costo',
                              'Manual cost update',
                            )
                          : controladorObservacion.text.trim(),
                    ),
                  );
                }
              },
              child: Text(TextoBilingue.mostrar(esIngles, 'Guardar', 'Save')),
            ),
          ],
        ),
      );
      if (datos != null) {
        controlador.actualizarPrecioInsumo(
          insumo.id,
          datos.costo,
          datos.observacion,
        );
      }
    } finally {
      controladorPrecio.dispose();
      controladorObservacion.dispose();
    }
  }
}

class _TarjetaKpi extends StatelessWidget {
  const _TarjetaKpi({
    required this.titulo,
    required this.valor,
    required this.detalle,
    required this.icono,
    required this.color,
    this.alPresionar,
    this.indicarAccion = false,
  });

  final String titulo;
  final String valor;
  final String detalle;
  final IconData icono;
  final Color color;
  final VoidCallback? alPresionar;
  final bool indicarAccion;

  @override
  Widget build(BuildContext context) {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: alPresionar,
        child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icono, color: color),
                const SizedBox(width: 8),
                Expanded(child: Text(titulo)),
                if (indicarAccion)
                  Icon(
                    Icons.arrow_forward_rounded,
                    size: 18,
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              valor,
              style: Theme.of(context).textTheme.headlineMedium
                  ?.copyWith(color: color),
            ),
            Text(detalle, style: Theme.of(context).textTheme.bodySmall),
          ],
        ),
      ),
      ),
    );
  }
}

class _ResumenFinanciero extends StatelessWidget {
  const _ResumenFinanciero({
    required this.esIngles,
    required this.totalProduccion,
    required this.totalVentas,
    required this.ganancia,
  });

  final bool esIngles;
  final double totalProduccion;
  final double totalVentas;
  final double ganancia;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _fila(
          context,
          TextoBilingue.mostrar(
            esIngles,
            'Costo total de producción',
            'Total production cost',
          ),
          totalProduccion,
        ),
        _fila(
          context,
          TextoBilingue.mostrar(
            esIngles,
            'Precio de venta total',
            'Total sale price',
          ),
          totalVentas,
        ),
        _fila(
          context,
          TextoBilingue.mostrar(esIngles, 'Ganancia neta', 'Net profit'),
          ganancia,
          resaltar: true,
        ),
      ],
    );
  }

  Widget _fila(
    BuildContext context,
    String etiqueta,
    double monto, {
    bool resaltar = false,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        children: [
          Expanded(
            child: Text(
              etiqueta,
              style: resaltar
                  ? Theme.of(context).textTheme.titleSmall
                  : Theme.of(context).textTheme.bodySmall,
            ),
          ),
          Text(
            'Bs ${monto.toStringAsFixed(2)}',
            style: resaltar
                ? Theme.of(context).textTheme.titleSmall?.copyWith(
                    color: monto < 0
                        ? Theme.of(context).colorScheme.error
                        : PaletaSilpancheria.verdeEsmeralda,
                    fontWeight: FontWeight.w700,
                  )
                : Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ),
    );
  }
}

class _FilaInsumo extends StatelessWidget {
  const _FilaInsumo({
    required this.insumo,
    required this.esIngles,
    required this.costoAnterior,
    required this.alEditar,
    this.alAplicarAlza,
  });

  final Insumo insumo;
  final bool esIngles;
  final double costoAnterior;
  final VoidCallback alEditar;
  final VoidCallback? alAplicarAlza;

  @override
  Widget build(BuildContext context) {
    final alerta = insumo.estaEnAlerta;
    final alertaPreventiva =
        !alerta && insumo.stockActual <= insumo.stockMinimo * 1.4;
    final color = alerta
        ? Colors.red.shade700
        : alertaPreventiva
        ? Colors.orange.shade700
        : Colors.green.shade700;
    final factorProgreso = insumo.stockInicial <= 0
        ? 0.0
        : (insumo.stockActual / insumo.stockInicial)
              .clamp(0.0, 1.0)
              .toDouble();
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        color: color.withValues(alpha: alerta ? 0.06 : 0.035),
        border: Border.all(
          color: color.withValues(alpha: alertaPreventiva || alerta ? 0.35 : 0.2),
        ),
      ),
      child: LayoutBuilder(
        builder: (context, restricciones) {
          final compacto = restricciones.maxWidth < 620;
          final informacion = Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      '${insumo.id} · ${insumo.nombre}',
                      style: Theme.of(context).textTheme.titleSmall
                          ?.copyWith(fontWeight: FontWeight.w700),
                    ),
                  ),
                  Chip(
                      avatar: Icon(
                        alerta
                            ? Icons.warning_rounded
                            : alertaPreventiva
                            ? Icons.trending_down_rounded
                            : Icons.check_circle_outline_rounded,
                        size: 17,
                        color: color,
                      ),
                      label: Text(
                        TextoBilingue.mostrar(
                          esIngles,
                          alerta
                              ? 'Alerta crítica'
                              : alertaPreventiva
                              ? 'Alerta preventiva'
                              : 'Saludable',
                          alerta
                              ? 'Critical alert'
                              : alertaPreventiva
                              ? 'Preventive alert'
                              : 'Healthy',
                        ),
                      ),
                      visualDensity: VisualDensity.compact,
                      backgroundColor: color.withValues(alpha: 0.12),
                      side: BorderSide.none,
                    ),
                ],
              ),
              Text(
                '${insumo.nombreProveedor} · ${TextoBilingue.mostrar(esIngles, 'Anterior', 'Previous')} '
                'Bs ${costoAnterior.toStringAsFixed(4)} · '
                '${TextoBilingue.mostrar(esIngles, 'Actual', 'Current')} '
                'Bs ${insumo.costoUnitario.toStringAsFixed(4)}/${insumo.unidad}',
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: 8),
              ClipRRect(
                borderRadius: BorderRadius.circular(20),
                child: LinearProgressIndicator(
                  value: factorProgreso,
                  minHeight: 8,
                  color: color,
                  backgroundColor: color.withValues(alpha: 0.12),
                ),
              ),
              const SizedBox(height: 5),
              Text(
                TextoBilingue.mostrar(
                  esIngles,
                  'Stock actual: ${insumo.stockActual.toStringAsFixed(0)} '
                      '${insumo.unidad} de '
                      '${insumo.stockInicial.toStringAsFixed(0)} '
                      '${insumo.unidad} (Mínimo: '
                      '${insumo.stockMinimo.toStringAsFixed(0)} '
                      '${insumo.unidad})',
                  'Current stock: ${insumo.stockActual.toStringAsFixed(0)} '
                      '${insumo.unidad} of '
                      '${insumo.stockInicial.toStringAsFixed(0)} '
                      '${insumo.unidad} (Minimum: '
                      '${insumo.stockMinimo.toStringAsFixed(0)} '
                      '${insumo.unidad})',
                ),
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: alerta ? color : null,
                  fontWeight: alerta ? FontWeight.w700 : null,
                ),
              ),
            ],
          );
          final acciones = Wrap(
            spacing: 4,
            children: [
              if (alAplicarAlza != null)
                OutlinedButton(
                  onPressed: (insumo.costoUnitario - 0.0560).abs() < 0.0000001
                      ? null
                      : alAplicarAlza,
                  child: Text(
                    TextoBilingue.mostrar(
                      esIngles,
                      'Alza a 56/kg',
                      'Raise to 56/kg',
                    ),
                  ),
                ),
              IconButton(
                tooltip: TextoBilingue.mostrar(
                  esIngles,
                  'Editar costo',
                  'Edit cost',
                ),
                onPressed: alEditar,
                icon: const Icon(Icons.edit_outlined),
              ),
            ],
          );

          if (compacto) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                informacion,
                const SizedBox(height: 8),
                Align(alignment: Alignment.centerRight, child: acciones),
              ],
            );
          }
          return Row(
            children: [
              Expanded(child: informacion),
              const SizedBox(width: 12),
              acciones,
            ],
          );
        },
      ),
    );
  }
}

class _FilaMargen extends StatelessWidget {
  const _FilaMargen({
    required this.producto,
    required this.costoBaseAnterior,
    required this.costoActual,
    required this.margen,
    required this.esIngles,
  });

  final ProductoMenu producto;
  final double costoBaseAnterior;
  final double costoActual;
  final double margen;
  final bool esIngles;

  Widget get productoNombre => Text(
    esIngles ? producto.nombreIngles : producto.nombre,
    maxLines: 2,
    overflow: TextOverflow.ellipsis,
  );
  Widget get precioVenta =>
      Text('Bs ${producto.precioVenta.toStringAsFixed(2)}');
  Widget get costoBase => Text('Bs ${costoBaseAnterior.toStringAsFixed(2)}');
  Widget get costoActualWidget => Text('Bs ${costoActual.toStringAsFixed(2)}');
  Widget get margenBruto => Text('${margen.toStringAsFixed(1)}%');

  @override
  Widget build(BuildContext context) {
    return Card(
      color: Theme.of(context).colorScheme.surfaceContainerLow,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            productoNombre,
            const SizedBox(height: 8),
            Wrap(
              spacing: 14,
              runSpacing: 8,
              children: [
                _dato(
                  context,
                  TextoBilingue.mostrar(esIngles, 'Venta', 'Sale'),
                  precioVenta,
                ),
                _dato(
                  context,
                  TextoBilingue.mostrar(esIngles, 'Base', 'Base'),
                  costoBase,
                ),
                _dato(
                  context,
                  TextoBilingue.mostrar(esIngles, 'Actual', 'Current'),
                  costoActualWidget,
                ),
                _dato(
                  context,
                  TextoBilingue.mostrar(esIngles, 'Margen', 'Margin'),
                  margenBruto,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _dato(BuildContext context, String nombre, Widget valor) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(nombre, style: Theme.of(context).textTheme.labelSmall),
      valor,
    ],
  );
}

class _DesgloseReceta extends StatelessWidget {
  const _DesgloseReceta({
    required this.producto,
    required this.insumos,
    required this.esIngles,
  });

  final ProductoMenu producto;
  final List<Insumo> insumos;
  final bool esIngles;

  @override
  Widget build(BuildContext context) {
    final ingredientes = producto.receta.map((ingrediente) {
      final insumo = insumos.firstWhere(
        (insumo) => insumo.id == ingrediente.idInsumo,
      );
      return (
        insumo: insumo,
        cantidad: ingrediente.cantidad,
        subtotal: ingrediente.cantidad * insumo.costoUnitario,
      );
    }).toList();
    var indiceMasCostoso = 0;
    for (var indice = 1; indice < ingredientes.length; indice++) {
      if (ingredientes[indice].subtotal >
          ingredientes[indiceMasCostoso].subtotal) {
        indiceMasCostoso = indice;
      }
    }
    final costoTotal = ingredientes.fold<double>(
      0,
      (total, ingrediente) => total + ingrediente.subtotal,
    );

    return Card(
      clipBehavior: Clip.antiAlias,
      child: ExpansionTile(
        leading: const Icon(Icons.receipt_long_outlined),
        title: Text(
          esIngles ? producto.nombreIngles : producto.nombre,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
        subtitle: Text(
          '${TextoBilingue.mostrar(esIngles, 'Receta por porción', 'Recipe per serving')} · '
          'Bs ${costoTotal.toStringAsFixed(2)}',
        ),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
            child: Column(
              children: [
                for (var indice = 0;
                    indice < ingredientes.length;
                    indice++)
                  _FilaIngredienteReceta(
                    insumo: ingredientes[indice].insumo,
                    cantidad: ingredientes[indice].cantidad,
                    subtotal: ingredientes[indice].subtotal,
                    esMasCostoso: indice == indiceMasCostoso,
                    esIngles: esIngles,
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _FilaIngredienteReceta extends StatelessWidget {
  const _FilaIngredienteReceta({
    required this.insumo,
    required this.cantidad,
    required this.subtotal,
    required this.esMasCostoso,
    required this.esIngles,
  });

  final Insumo insumo;
  final double cantidad;
  final double subtotal;
  final bool esMasCostoso;
  final bool esIngles;

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme;
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(top: 5),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: esMasCostoso
            ? color.tertiaryContainer.withValues(alpha: 0.65)
            : color.surfaceContainerLow,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        children: [
          if (esMasCostoso) ...[
            Icon(Icons.star_rounded, size: 18, color: color.tertiary),
            const SizedBox(width: 5),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  insumo.nombre,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    fontWeight: esMasCostoso ? FontWeight.w700 : null,
                  ),
                ),
                Text(
                  '${TextoBilingue.mostrar(esIngles, 'Porción', 'Serving')}: '
                  '${_formatearCantidadReceta(cantidad)} ${insumo.unidad} · '
                  'Bs ${insumo.costoUnitario.toStringAsFixed(4)}/${insumo.unidad}',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Text(
            'Bs ${subtotal.toStringAsFixed(2)}',
            style: Theme.of(context).textTheme.labelLarge?.copyWith(
              fontWeight: esMasCostoso ? FontWeight.w800 : null,
            ),
          ),
        ],
      ),
    );
  }
}

String _formatearCantidadReceta(double cantidad) {
  if (cantidad == cantidad.roundToDouble()) {
    return cantidad.toStringAsFixed(0);
  }
  return cantidad.toString();
}

class _TarjetaComparativa extends StatelessWidget {
  const _TarjetaComparativa({
    required this.titulo,
    required this.icono,
    required this.color,
    required this.texto,
  });

  final String titulo;
  final IconData icono;
  final Color color;
  final String texto;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: color.withValues(alpha: 0.28)),
        color: color.withValues(alpha: 0.055),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icono, color: color),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  titulo,
                  style: Theme.of(context).textTheme.titleMedium
                      ?.copyWith(color: color, fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(texto),
        ],
      ),
    );
  }
}

class _DatosPrecio {
  const _DatosPrecio({required this.costo, required this.observacion});

  final double costo;
  final String observacion;
}
