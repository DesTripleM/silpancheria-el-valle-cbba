import 'package:flutter/material.dart';

import '../../../../dominio/entidades/insumo.dart';
import '../../../../dominio/entidades/producto_menu.dart';
import '../../../../dominio/entidades/recomendacion_ia.dart';
import '../../../../nucleo/tema/tema_aplicacion.dart';
import '../../../componentes_globales/tarjeta_seccion.dart';
import '../../../componentes_globales/texto_bilingue.dart';
import '../../mesero_caja/controladores/controlador_silpancheria.dart';

class PantallaAdministrador extends StatelessWidget {
  const PantallaAdministrador({required this.controlador, super.key});

  final ControladorSilpancheria controlador;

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
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  _crearSeccionInsumos(context, esIngles),
                  const SizedBox(height: 18),
                  _crearSeccionMargenes(esIngles, ancho),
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

  Widget _crearSeccionInsumos(BuildContext context, bool esIngles) {
    return TarjetaSeccion(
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

  Widget _crearSeccionMargenes(bool esIngles, double ancho) {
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
      child: ancho < 760
          ? Column(
              children: filas
                  .map(
                    (fila) => Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: fila,
                    ),
                  )
                  .toList(),
            )
          : SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: DataTable(
                columns: [
                  DataColumn(
                    label: Text(
                      TextoBilingue.mostrar(esIngles, 'Producto', 'Product'),
                    ),
                  ),
                  DataColumn(
                    label: Text(
                      TextoBilingue.mostrar(
                        esIngles,
                        'Precio venta',
                        'Sale price',
                      ),
                    ),
                    numeric: true,
                  ),
                  DataColumn(
                    label: Text(
                      TextoBilingue.mostrar(
                        esIngles,
                        'Costo base anterior',
                        'Previous base cost',
                      ),
                    ),
                    numeric: true,
                  ),
                  DataColumn(
                    label: Text(
                      TextoBilingue.mostrar(
                        esIngles,
                        'Costo actual',
                        'Current cost',
                      ),
                    ),
                    numeric: true,
                  ),
                  DataColumn(
                    label: Text(
                      TextoBilingue.mostrar(esIngles, 'Margen bruto', 'Margin'),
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
            if (ancho >= 760)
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
  });

  final String titulo;
  final String valor;
  final String detalle;
  final IconData icono;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Card(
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
    final color = alerta
        ? PaletaSilpancheria.rojoAlerta
        : PaletaSilpancheria.verdeEsmeralda;
    final factorProgreso = insumo.stockMinimo <= 0
        ? 1.0
        : (insumo.stockActual / insumo.stockMinimo).clamp(0.0, 1.0).toDouble();
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        color: alerta
            ? PaletaSilpancheria.rojoAlerta.withValues(alpha: 0.06)
            : Theme.of(context).colorScheme.surfaceContainerLow,
        border: Border.all(
          color: alerta
              ? PaletaSilpancheria.rojoAlerta.withValues(alpha: 0.35)
              : Theme.of(context).colorScheme.outlineVariant,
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
                  if (alerta)
                    Chip(
                      avatar: const Icon(Icons.warning_rounded, size: 17),
                      label: Text(
                        TextoBilingue.mostrar(esIngles, 'Alerta', 'Alert'),
                      ),
                      visualDensity: VisualDensity.compact,
                      backgroundColor: PaletaSilpancheria.rojoAlerta.withValues(
                        alpha: 0.12,
                      ),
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
                '${TextoBilingue.mostrar(esIngles, 'Stock', 'Stock')}: '
                '${insumo.stockActual.toStringAsFixed(0)} ${insumo.unidad} / '
                '${TextoBilingue.mostrar(esIngles, 'mínimo', 'minimum')} '
                '${insumo.stockMinimo.toStringAsFixed(0)} ${insumo.unidad}',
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
