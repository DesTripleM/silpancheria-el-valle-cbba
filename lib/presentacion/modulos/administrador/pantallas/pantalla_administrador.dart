import 'package:flutter/material.dart';

import '../../../../dominio/entidades/ingrediente_receta.dart';
import '../../../../dominio/entidades/insumo.dart';
import '../../../../dominio/entidades/mensaje_chat_ia.dart';
import '../../../../dominio/entidades/merma.dart';
import '../../../../dominio/entidades/pedido.dart';
import '../../../../dominio/entidades/producto_menu.dart';
import '../../../../dominio/entidades/recomendacion_ia.dart';
<<<<<<< HEAD
import '../../../../dominio/entidades/tipo_consulta_offline_ia.dart';
=======
import '../../../../nucleo/tema/apple_icons.dart';
>>>>>>> a171b2a (modo oscuro)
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
  final TextEditingController _entradaChatIa = TextEditingController();
  final GlobalKey _llaveInsumos = GlobalKey();
  final GlobalKey _llaveMargenes = GlobalKey();

  ControladorSilpancheria get controlador => widget.controlador;

  @override
  void dispose() {
    _controlDesplazamiento.dispose();
    _entradaChatIa.dispose();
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
                          icono: AppleIcons.payments_outlined,
                          color: Theme.of(context).colorScheme.primary,
                          alPresionar: () =>
                              _mostrarHistorialVentas(context, esIngles),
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
                          icono: AppleIcons.warning_amber_rounded,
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
                          icono: AppleIcons.trending_up_rounded,
                          color: PaletaSilpancheria.verdeEsmeralda,
                          alPresionar: () => _desplazarA(_llaveMargenes),
                          indicarAccion: true,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  _crearSeccionInsumos(context, esIngles, key: _llaveInsumos),
                  const SizedBox(height: 18),
                  _crearSeccionMargenes(
                    context,
                    esIngles,
                    ancho,
                    key: _llaveMargenes,
                  ),
                  const SizedBox(height: 18),
                  _crearSeccionMermas(context, esIngles),
                  const SizedBox(height: 18),
                  _crearSeccionIa(context, esIngles),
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
      icono: AppleIcons.inventory_2_outlined,
      child: Column(
        children: [
          Align(
            alignment: Alignment.centerRight,
            child: FilledButton.icon(
              onPressed: () => _abrirDialogoInsumo(context),
              icon: const Icon(Icons.add_rounded),
              label: Text(
                TextoBilingue.mostrar(
                  esIngles,
                  '+ Nuevo Ingrediente',
                  '+ New Ingredient',
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          ...controlador.insumos.map(
            (insumo) => Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: _FilaInsumo(
                insumo: insumo,
                esIngles: esIngles,
                costoAnterior: _costoBaseAnterior(insumo),
                alEditar: () => _abrirDialogoInsumo(context, insumo: insumo),
                alEliminar: () => _confirmarEliminarInsumo(context, insumo),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _crearSeccionMargenes(
    BuildContext context,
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
      icono: AppleIcons.query_stats_rounded,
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
                alEditar: () => _editarReceta(context, producto),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _crearSeccionMermas(BuildContext context, bool esIngles) {
    final mermas = controlador.mermas;
    final totalConocido = mermas.fold<double>(
      0,
      (total, merma) =>
          total + merma.cantidadPerdida * (_costoActualMerma(merma) ?? 0),
    );
    final mermasSinCosto = mermas
        .where((merma) => _costoActualMerma(merma) == null)
        .toList();
    return TarjetaSeccion(
      titulo: TextoBilingue.mostrar(
        esIngles,
        'Control de Mermas y Desperdicios',
        'Waste and Spoilage Control',
      ),
      subtitulo: TextoBilingue.mostrar(
        esIngles,
        'Registra pérdidas de inventario y monitorea su impacto financiero.',
        'Record inventory losses and monitor their financial impact.',
      ),
      icono: Icons.delete_sweep_outlined,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Card(
            color: Theme.of(context).colorScheme.errorContainer,
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Row(
                children: [
                  Icon(
                    Icons.trending_down_rounded,
                    color: Theme.of(context).colorScheme.onErrorContainer,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      TextoBilingue.mostrar(
                        esIngles,
                        'Pérdida acumulada por mermas',
                        'Accumulated waste losses',
                      ),
                      style: Theme.of(context).textTheme.titleSmall,
                    ),
                  ),
                  Text(
                    'Bs ${totalConocido.toStringAsFixed(2)}',
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      color: Theme.of(context).colorScheme.onErrorContainer,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (mermasSinCosto.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(
                TextoBilingue.mostrar(
                  esIngles,
                  'No hay costo actual o histórico para: '
                      '${mermasSinCosto.map((merma) => merma.nombreInsumo).join(', ')}.',
                  'No current or historical cost is available for: '
                      '${mermasSinCosto.map((merma) => merma.nombreInsumo).join(', ')}.',
                ),
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ),
          Align(
            alignment: Alignment.centerRight,
            child: FilledButton.icon(
              onPressed: () => _abrirDialogoMerma(context),
              icon: const Icon(Icons.add_rounded),
              label: Text(
                TextoBilingue.mostrar(
                  esIngles,
                  '+ Registrar Merma',
                  '+ Record Waste',
                ),
              ),
            ),
          ),
          const SizedBox(height: 10),
          if (mermas.isEmpty)
            Text(
              TextoBilingue.mostrar(
                esIngles,
                'Todavía no hay mermas registradas.',
                'No waste has been recorded yet.',
              ),
            )
          else
            ...mermas.map((merma) {
              final costo = _costoActualMerma(merma);
              final perdida = costo == null
                  ? null
                  : merma.cantidadPerdida * costo;
              return Card(
                child: ListTile(
                  dense: true,
                  leading: const Icon(Icons.warning_amber_rounded),
                  title: Text(
                    '${merma.id} · ${_formatearFecha(merma.fecha)} · '
                    '${merma.nombreInsumo}',
                  ),
                  subtitle: Text(
                    '${_formatearCantidadMerma(merma.cantidadPerdida)} '
                    '${merma.unidad} · ${merma.motivo}',
                  ),
                  trailing: Text(
                    perdida == null ? '—' : 'Bs ${perdida.toStringAsFixed(2)}',
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      color: Theme.of(context).colorScheme.error,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              );
            }),
        ],
      ),
    );
  }

  double? _costoActualMerma(RegistroMerma merma) {
    for (final insumo in controlador.insumos) {
      if (insumo.id == merma.idInsumo) {
        return insumo.costoUnitario;
      }
    }
    final precios =
        controlador.historialPrecios
            .where((precio) => precio.idInsumo == merma.idInsumo)
            .toList()
          ..sort((a, b) => b.fecha.compareTo(a.fecha));
    return precios.isEmpty ? null : precios.first.precioUnitario;
  }

  Future<void> _abrirDialogoMerma(BuildContext context) async {
    final datos = await showDialog<_DatosMerma>(
      context: context,
      builder: (context) => _DialogoMerma(
        insumos: controlador.insumos,
        esIngles: controlador.esIngles,
      ),
    );
    if (datos == null || !context.mounted) {
      return;
    }
    final error = controlador.registrarMerma(
      idInsumo: datos.idInsumo,
      cantidadPerdida: datos.cantidadPerdida,
      motivo: datos.motivo,
    );
    if (error != null) {
      _mostrarSnackBar(context, error, esError: true);
      return;
    }
    _mostrarSnackBar(
      context,
      TextoBilingue.mostrar(
        controlador.esIngles,
        'Merma ${controlador.mermas.first.id} registrada.',
        'Waste ${controlador.mermas.first.id} recorded.',
      ),
    );
  }

  Widget _crearSeccionIa(BuildContext context, bool esIngles) {
    final recomendacion = controlador.recomendacionActual;
    return TarjetaSeccion(
      titulo: TextoBilingue.mostrar(
        esIngles,
        'Asistente IA de Decisiones',
        'AI Decision Assistant',
      ),
      subtitulo: TextoBilingue.mostrar(
        esIngles,
        'Análisis contextual en línea o consultas analíticas locales.',
        'Contextual online analysis or local analytical queries.',
      ),
      icono: AppleIcons.auto_awesome_rounded,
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
                : const Icon(AppleIcons.psychology_alt_rounded),
            label: Text(
              TextoBilingue.mostrar(
                esIngles,
                'Analizar operación con IA',
                'Analyze operation with AI',
              ),
            ),
          ),
          if (controlador.asistenteIaIniciado) ...[
            const SizedBox(height: 16),
<<<<<<< HEAD
            if (controlador.modoIaEnLinea)
              _crearChatGemini(context, esIngles, recomendacion)
            else
              _crearConsultasOffline(context, esIngles, recomendacion),
=======
            _DashboardInteligencia(
              recomendacion: recomendacion,
              esIngles: esIngles,
            ),
            const SizedBox(height: 18),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Chip(
                  avatar: const Icon(AppleIcons.auto_awesome, size: 18),
                  label: Text(recomendacion.origen),
                ),
                if (recomendacion.aprobadaPorAdmin)
                  Chip(
                    avatar: const Icon(AppleIcons.verified_outlined, size: 18),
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
              icon: const Icon(AppleIcons.fact_check_outlined),
              label: Text(
                TextoBilingue.mostrar(
                  esIngles,
                  'Aprobar y ejecutar plan de compra (Supervisión Humana)',
                  'Approve and execute purchase plan (Human oversight)',
                ),
                textAlign: TextAlign.center,
              ),
            ),
>>>>>>> a171b2a (modo oscuro)
          ],
        ],
      ),
    );
  }

  Widget _crearChatGemini(
    BuildContext context,
    bool esIngles,
    RecomendacionIa? recomendacion,
  ) {
    final mensajes = controlador.mensajesChatIa;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Icon(Icons.cloud_done_rounded, color: Colors.green.shade700),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                TextoBilingue.mostrar(
                  esIngles,
                  'Chat en línea · Gemini 4 Hydrogen',
                  'Online chat · Gemini 4 Hydrogen',
                ),
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        if (recomendacion != null)
          Card(
            color: Theme.of(context).colorScheme.errorContainer,
            child: ListTile(
              leading: Icon(
                Icons.delete_sweep_outlined,
                color: Theme.of(context).colorScheme.onErrorContainer,
              ),
              title: Text(
                TextoBilingue.mostrar(
                  esIngles,
                  'Impacto actual de mermas',
                  'Current waste impact',
                ),
              ),
              subtitle: Text(
                '${TextoBilingue.mostrar(esIngles, 'Pérdidas por merma', 'Waste losses')}: '
                'Bs ${recomendacion.perdidasMermasBs.toStringAsFixed(2)}\n'
                '${TextoBilingue.mostrar(esIngles, 'Insumo con mayor merma', 'Ingredient with most waste')}: '
                '${recomendacion.insumoMayorMerma}',
              ),
            ),
          ),
        Container(
          height: 340,
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surfaceContainerLow,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: Theme.of(context).colorScheme.outlineVariant,
            ),
          ),
          child: ListView.builder(
            reverse: true,
            itemCount: mensajes.length,
            itemBuilder: (context, indice) {
              final mensaje = mensajes[mensajes.length - indice - 1];
              final esAdministrador =
                  mensaje.remitente == RemitenteMensajeIa.administrador;
              return Align(
                alignment: esAdministrador
                    ? Alignment.centerRight
                    : Alignment.centerLeft,
                child: Container(
                  constraints: BoxConstraints(
                    maxWidth: MediaQuery.sizeOf(context).width * 0.72,
                  ),
                  margin: const EdgeInsets.symmetric(vertical: 5),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: esAdministrador
                        ? Theme.of(context).colorScheme.primaryContainer
                        : Theme.of(context).colorScheme.surface,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(mensaje.contenido),
                ),
              );
            },
          ),
        ),
        if (controlador.mensajeEstadoIa case final mensaje?) ...[
          const SizedBox(height: 8),
          Text(
            mensaje,
            style: TextStyle(color: Theme.of(context).colorScheme.error),
          ),
        ],
        const SizedBox(height: 10),
        LayoutBuilder(
          builder: (context, restricciones) {
            final campo = TextField(
              controller: _entradaChatIa,
              enabled: !controlador.cargandoIa,
              textInputAction: TextInputAction.send,
              onSubmitted: (_) => _enviarPreguntaChat(),
              decoration: InputDecoration(
                hintText: TextoBilingue.mostrar(
                  esIngles,
                  'Escribe una pregunta sobre la operación…',
                  'Ask a question about operations…',
                ),
                border: const OutlineInputBorder(),
              ),
            );
            final boton = FilledButton.icon(
              onPressed: controlador.cargandoIa ? null : _enviarPreguntaChat,
              icon: controlador.cargandoIa
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.send_rounded),
              label: Text(TextoBilingue.mostrar(esIngles, 'Enviar', 'Send')),
            );
            if (restricciones.maxWidth < 500) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [campo, const SizedBox(height: 8), boton],
              );
            }
            return Row(
              children: [
                Expanded(child: campo),
                const SizedBox(width: 8),
                boton,
              ],
            );
          },
        ),
        if (recomendacion != null) ...[
          const SizedBox(height: 12),
          _crearBotonAprobacion(context, esIngles, recomendacion),
        ],
      ],
    );
  }

  Widget _crearConsultasOffline(
    BuildContext context,
    bool esIngles,
    RecomendacionIa? recomendacion,
  ) {
    final consulta = controlador.consultaOfflineActual;
    final respuesta = controlador.respuestaOffline;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Icon(
              Icons.cloud_off_rounded,
              color: Theme.of(context).colorScheme.tertiary,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                TextoBilingue.mostrar(
                  esIngles,
                  'Motor local · disponible sin conexión',
                  'Local engine · available offline',
                ),
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ),
          ],
        ),
        if (controlador.mensajeEstadoIa case final mensaje?) ...[
          const SizedBox(height: 8),
          Text(mensaje, style: Theme.of(context).textTheme.bodySmall),
        ],
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            _botonConsultaOffline(
              esIngles,
              TipoConsultaOfflineIa.visionFutura,
              Icons.trending_up_rounded,
              'Visión Futura',
              'Future Outlook',
            ),
            _botonConsultaOffline(
              esIngles,
              TipoConsultaOfflineIa.estadoActual,
              Icons.fact_check_outlined,
              'Estado Actual',
              'Current Status',
            ),
            _botonConsultaOffline(
              esIngles,
              TipoConsultaOfflineIa.historia,
              Icons.history_rounded,
              'Historia',
              'History',
            ),
          ],
        ),
        if (respuesta != null && consulta != null) ...[
          const SizedBox(height: 14),
          Card(
            color: Theme.of(context).colorScheme.surfaceContainerLow,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (consulta != TipoConsultaOfflineIa.historia ||
                      recomendacion == null)
                    Text(
                      _tituloConsulta(esIngles, consulta),
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  if (consulta == TipoConsultaOfflineIa.historia &&
                      recomendacion != null) ...[
                    const SizedBox(height: 12),
                    _DashboardInteligencia(
                      recomendacion: recomendacion,
                      esIngles: esIngles,
                    ),
                    const SizedBox(height: 12),
                    const Divider(),
                    const SizedBox(height: 8),
                    Text(
                      TextoBilingue.mostrar(
                        esIngles,
                        'Veredicto ejecutivo',
                        'Executive verdict',
                      ),
                      style: Theme.of(context).textTheme.titleSmall,
                    ),
                  ],
                  const SizedBox(height: 6),
                  Text(respuesta),
                ],
              ),
            ),
          ),
        ],
        if (recomendacion != null) ...[
          const SizedBox(height: 12),
          _crearBotonAprobacion(context, esIngles, recomendacion),
        ],
      ],
    );
  }

  Widget _botonConsultaOffline(
    bool esIngles,
    TipoConsultaOfflineIa consulta,
    IconData icono,
    String tituloEspanol,
    String tituloIngles,
  ) {
    return FilledButton.tonalIcon(
      onPressed: () => controlador.consultarAnalisisOffline(consulta),
      icon: Icon(icono),
      label: Text(TextoBilingue.mostrar(esIngles, tituloEspanol, tituloIngles)),
    );
  }

  String _tituloConsulta(bool esIngles, TipoConsultaOfflineIa consulta) =>
      switch (consulta) {
        TipoConsultaOfflineIa.visionFutura => TextoBilingue.mostrar(
          esIngles,
          'Visión Futura',
          'Future Outlook',
        ),
        TipoConsultaOfflineIa.estadoActual => TextoBilingue.mostrar(
          esIngles,
          'Estado Actual',
          'Current Status',
        ),
        TipoConsultaOfflineIa.historia => TextoBilingue.mostrar(
          esIngles,
          'Dashboard Histórico',
          'Historical Dashboard',
        ),
      };

  Widget _crearBotonAprobacion(
    BuildContext context,
    bool esIngles,
    RecomendacionIa recomendacion,
  ) {
    return FilledButton.icon(
      onPressed: recomendacion.aprobadaPorAdmin
          ? null
          : controlador.aprobarRecomendacionIa,
      icon: Icon(
        recomendacion.aprobadaPorAdmin
            ? Icons.verified_outlined
            : Icons.fact_check_outlined,
      ),
<<<<<<< HEAD
      label: Text(
        TextoBilingue.mostrar(
          esIngles,
          recomendacion.aprobadaPorAdmin
              ? 'Recomendación aprobada'
              : 'Aprobar recomendación (Supervisión humana)',
          recomendacion.aprobadaPorAdmin
              ? 'Recommendation approved'
              : 'Approve recommendation (Human oversight)',
        ),
        textAlign: TextAlign.center,
=======
      icono: AppleIcons.rule_rounded,
      color: Theme.of(context).colorScheme.outline,
      texto: TextoBilingue.mostrar(
        esIngles,
        'Reorden fijo al llegar al mínimo. No anticipa el consumo de pedidos ni integra mermas y variaciones de costo al analizar el margen.',
        'Fixed reorder at minimum stock. It does not forecast order demand or include waste and cost changes in margin analysis.',
>>>>>>> a171b2a (modo oscuro)
      ),
    );
  }

<<<<<<< HEAD
  Future<void> _enviarPreguntaChat() async {
    final pregunta = _entradaChatIa.text.trim();
    if (pregunta.isEmpty) {
      return;
    }
    _entradaChatIa.clear();
    await controlador.enviarPreguntaChatIa(pregunta);
=======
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
      icono: AppleIcons.auto_awesome_rounded,
      color: Theme.of(context).colorScheme.primary,
      texto:
          '${TextoBilingue.mostrar(controlador.esIngles, 'Compras', 'Purchases')}: '
          '${recomendacion.planComprasSugerido}\n\n'
          '${TextoBilingue.mostrar(controlador.esIngles, 'Comparación', 'Comparison')}: '
          '${recomendacion.comparacionReglaTradicional}',
    );
>>>>>>> a171b2a (modo oscuro)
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
          height: dimensiones.height < 720 ? dimensiones.height * 0.52 : 430,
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
                                  (producto) => producto.id == item.idProducto,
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
                                            ? Theme.of(context)
                                                  .colorScheme
                                                  .error
                                            : PaletaSilpancheria.verdeEsmeralda,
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

  Future<void> _abrirDialogoInsumo(
    BuildContext context, {
    Insumo? insumo,
  }) async {
    final datos = await showDialog<_DatosInsumo>(
      context: context,
      builder: (context) =>
          _DialogoInsumo(insumo: insumo, esIngles: controlador.esIngles),
    );
    if (datos == null || !context.mounted) {
      return;
    }
    try {
      if (insumo == null) {
        controlador.agregarInsumo(
          nombre: datos.nombre,
          unidad: datos.unidad,
          nombreProveedor: datos.nombreProveedor,
          costoUnitario: datos.costoUnitario,
          stockInicial: datos.stock,
          stockMinimo: datos.stockMinimo,
        );
      } else {
        controlador.editarInsumo(
          idInsumo: insumo.id,
          nombre: datos.nombre,
          unidad: datos.unidad,
          nombreProveedor: datos.nombreProveedor,
          costoUnitario: datos.costoUnitario,
          stockActual: datos.stock,
          stockMinimo: datos.stockMinimo,
        );
      }
    } on ArgumentError catch (error) {
      _mostrarSnackBar(context, error.message.toString(), esError: true);
    } on StateError catch (error) {
      _mostrarSnackBar(context, error.message.toString(), esError: true);
    }
  }

  Future<void> _confirmarEliminarInsumo(
    BuildContext context,
    Insumo insumo,
  ) async {
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(
          TextoBilingue.mostrar(
            controlador.esIngles,
            'Eliminar insumo',
            'Delete ingredient',
          ),
        ),
        content: Text(
          TextoBilingue.mostrar(
            controlador.esIngles,
            '¿Eliminar ${insumo.nombre}? Esta acción no se puede deshacer.',
            'Delete ${insumo.nombre}? This action cannot be undone.',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(
              TextoBilingue.mostrar(controlador.esIngles, 'Cancelar', 'Cancel'),
            ),
          ),
          FilledButton.tonal(
            onPressed: () => Navigator.pop(context, true),
            child: Text(
              TextoBilingue.mostrar(controlador.esIngles, 'Eliminar', 'Delete'),
            ),
          ),
        ],
      ),
    );
    if (confirmar != true || !context.mounted) {
      return;
    }
    final error = controlador.eliminarInsumo(insumo.id);
    _mostrarSnackBar(
      context,
      error ??
          TextoBilingue.mostrar(
            controlador.esIngles,
            'Insumo eliminado.',
            'Ingredient deleted.',
          ),
      esError: error != null,
    );
  }

  Future<void> _editarReceta(
    BuildContext context,
    ProductoMenu producto,
  ) async {
    final receta = await showDialog<List<IngredienteReceta>>(
      context: context,
      builder: (context) => _DialogoEditorReceta(
        producto: producto,
        insumos: controlador.insumos,
        receta: producto.receta,
        costoUnitario: (id) => controlador.insumos
            .firstWhere((insumo) => insumo.id == id)
            .costoUnitario,
        esIngles: controlador.esIngles,
      ),
    );
    if (receta == null || !context.mounted) {
      return;
    }
    try {
      controlador.actualizarRecetaPlato(producto.id, receta);
    } on ArgumentError catch (error) {
      _mostrarSnackBar(context, error.message.toString(), esError: true);
    } on StateError catch (error) {
      _mostrarSnackBar(context, error.message.toString(), esError: true);
    }
  }

  void _mostrarSnackBar(
    BuildContext context,
    String mensaje, {
    bool esError = false,
  }) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          backgroundColor: esError ? Theme.of(context).colorScheme.error : null,
          content: Text(mensaje),
        ),
      );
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
<<<<<<< HEAD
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
=======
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
                    AppleIcons.arrow_forward_rounded,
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
>>>>>>> a171b2a (modo oscuro)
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

class _DashboardInteligencia extends StatelessWidget {
  const _DashboardInteligencia({
    required this.recomendacion,
    required this.esIngles,
  });

  final RecomendacionIa recomendacion;
  final bool esIngles;

  @override
  Widget build(BuildContext context) {
    final ventas = recomendacion.ventasTotalesBs;
    final ganancias = recomendacion.gananciasNetasBs;
    final perdidas = recomendacion.perdidasMermasBs;
    final ranking = recomendacion.rankingProductos;
    final ventaMaxima = ranking.fold<double>(
      0,
      (maximo, producto) => ((producto['ventasBs'] as num).toDouble() > maximo)
          ? (producto['ventasBs'] as num).toDouble()
          : maximo,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          TextoBilingue.mostrar(
            esIngles,
            'Dashboard Histórico',
            'Historical Dashboard',
          ),
          style: Theme.of(context).textTheme.titleLarge,
        ),
        const SizedBox(height: 12),
        LayoutBuilder(
          builder: (context, constraints) {
            final anchoTarjeta = constraints.maxWidth >= 720
                ? (constraints.maxWidth - 24) / 3
                : (constraints.maxWidth - 12) / 2;
            return Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                SizedBox(
                  width: anchoTarjeta,
                  child: _tarjetaIndicador(
                    context,
                    TextoBilingue.mostrar(
                      esIngles,
                      'Ventas totales',
                      'Total sales',
                    ),
                    'Bs ${ventas.toStringAsFixed(2)}',
                    Icons.point_of_sale_rounded,
                    Theme.of(context).colorScheme.primary,
                  ),
                ),
                SizedBox(
                  width: anchoTarjeta,
                  child: _tarjetaIndicador(
                    context,
                    TextoBilingue.mostrar(
                      esIngles,
                      'Ganancia neta estimada',
                      'Estimated net profit',
                    ),
                    'Bs ${ganancias.toStringAsFixed(2)}',
                    Icons.trending_up_rounded,
                    Colors.green.shade700,
                  ),
                ),
                SizedBox(
                  width: anchoTarjeta,
                  child: _tarjetaIndicador(
                    context,
                    TextoBilingue.mostrar(
                      esIngles,
                      'Pérdidas por merma',
                      'Waste losses',
                    ),
                    'Bs ${perdidas.toStringAsFixed(2)}',
                    Icons.trending_down_rounded,
                    Colors.red.shade700,
                  ),
                ),
              ],
            );
          },
        ),
        const SizedBox(height: 16),
        LayoutBuilder(
          builder: (context, constraints) {
            final anchoTarjeta = constraints.maxWidth >= 850
                ? (constraints.maxWidth - 24) / 3
                : constraints.maxWidth >= 560
                ? (constraints.maxWidth - 12) / 2
                : constraints.maxWidth;
            return Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                SizedBox(
                  width: anchoTarjeta,
                  child: _tarjetaIndicador(
                    context,
                    TextoBilingue.mostrar(
                      esIngles,
                      'Día tope',
                      'Top sales day',
                    ),
                    recomendacion.diaTope,
                    Icons.calendar_month_rounded,
                    Theme.of(context).colorScheme.primary,
                  ),
                ),
                SizedBox(
                  width: anchoTarjeta,
                  child: _tarjetaIndicador(
                    context,
                    TextoBilingue.mostrar(
                      esIngles,
                      'Producto mejor vendido',
                      'Best-selling product',
                    ),
                    recomendacion.productoMejorVendido,
                    Icons.star_rounded,
                    Colors.amber.shade800,
                  ),
                ),
                SizedBox(
                  width: anchoTarjeta,
                  child: _tarjetaIndicador(
                    context,
                    TextoBilingue.mostrar(
                      esIngles,
                      'Producto menos vendido',
                      'Lowest-selling product',
                    ),
                    recomendacion.productoMenosVendido,
                    Icons.remove_shopping_cart_rounded,
                    Theme.of(context).colorScheme.secondary,
                  ),
                ),
                SizedBox(
                  width: anchoTarjeta,
                  child: _tarjetaIndicador(
                    context,
                    TextoBilingue.mostrar(
                      esIngles,
                      'Producto con mayor margen',
                      'Highest-margin product',
                    ),
                    recomendacion.productoMayorMargen,
                    Icons.percent_rounded,
                    Colors.green.shade700,
                  ),
                ),
                SizedBox(
                  width: anchoTarjeta,
                  child: _tarjetaIndicador(
                    context,
                    TextoBilingue.mostrar(
                      esIngles,
                      'Ingrediente más caro',
                      'Most expensive ingredient',
                    ),
                    recomendacion.ingredienteMasCaro,
                    Icons.inventory_2_rounded,
                    Colors.deepOrange.shade700,
                  ),
                ),
                SizedBox(
                  width: anchoTarjeta,
                  child: _tarjetaIndicador(
                    context,
                    TextoBilingue.mostrar(
                      esIngles,
                      'Insumo con mayor merma',
                      'Ingredient with most waste',
                    ),
                    recomendacion.insumoMayorMerma,
                    Icons.delete_sweep_outlined,
                    Colors.red.shade700,
                  ),
                ),
              ],
            );
          },
        ),
        const SizedBox(height: 16),
        Text(
          TextoBilingue.mostrar(
            esIngles,
            'Ventas por producto',
            'Sales by product',
          ),
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 8),
        if (ranking.isEmpty)
          Text(
            TextoBilingue.mostrar(
              esIngles,
              'No hay productos para mostrar.',
              'There are no products to display.',
            ),
          )
        else
          ...ranking.map((producto) {
            final cantidad = (producto['cantidadVendida'] as num).toDouble();
            final venta = (producto['ventasBs'] as num).toDouble();
            final proporcion = ventaMaxima > 0 ? venta / ventaMaxima : 0.0;
            return Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          producto['nombreProducto'] as String,
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                      ),
                      Text(
                        '${cantidad.toStringAsFixed(cantidad % 1 == 0 ? 0 : 1)} '
                        '${TextoBilingue.mostrar(esIngles, 'unid', 'units')} · '
                        'Bs ${venta.toStringAsFixed(2)}',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                  const SizedBox(height: 5),
                  LinearProgressIndicator(
                    value: proporcion.clamp(0.0, 1.0),
                    minHeight: 8,
                    borderRadius: BorderRadius.circular(8),
                    color: Theme.of(context).colorScheme.primary,
                    backgroundColor: Theme.of(context)
                        .colorScheme
                        .surfaceContainerHighest,
                  ),
                ],
              ),
            );
          }),
      ],
    );
  }

  Widget _tarjetaIndicador(
    BuildContext context,
    String etiqueta,
    String valor,
    IconData icono,
    Color color,
  ) {
    return Card(
      color: Theme.of(context).colorScheme.surfaceContainerLow,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(icono, color: color, size: 20),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    etiqueta,
                    style: Theme.of(context).textTheme.labelLarge,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              valor,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.titleMedium
                  ?.copyWith(color: color, fontWeight: FontWeight.w700),
            ),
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
    required this.alEliminar,
  });

  final Insumo insumo;
  final bool esIngles;
  final double costoAnterior;
  final VoidCallback alEditar;
  final VoidCallback alEliminar;

  @override
  Widget build(BuildContext context) {
    final alerta = insumo.estaEnAlerta;
    final alertaPreventiva =
        !alerta && insumo.stockActual <= insumo.stockMinimo * 1.4;
    final color = alerta
        ? Theme.of(context).colorScheme.error
        : alertaPreventiva
        ? PaletaSilpancheria.naranjaAlerta
        : PaletaSilpancheria.verdeEsmeralda;
    final factorProgreso = insumo.stockInicial <= 0
        ? 0.0
        : (insumo.stockActual / insumo.stockInicial).clamp(0.0, 1.0).toDouble();
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        color: color.withValues(alpha: alerta ? 0.06 : 0.035),
        border: Border.all(
          color: color.withValues(
            alpha: alertaPreventiva || alerta ? 0.35 : 0.2,
          ),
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
<<<<<<< HEAD
                    avatar: Icon(
                      alerta
                          ? Icons.warning_rounded
                          : alertaPreventiva
                          ? Icons.trending_down_rounded
                          : Icons.check_circle_outline_rounded,
                      size: 17,
                      color: color,
=======
                      avatar: Icon(
                        alerta
                            ? AppleIcons.warning_rounded
                            : alertaPreventiva
                            ? AppleIcons.trending_down_rounded
                            : AppleIcons.check_circle_outline_rounded,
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
>>>>>>> a171b2a (modo oscuro)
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
              IconButton(
                tooltip: TextoBilingue.mostrar(
                  esIngles,
                  'Editar insumo',
                  'Edit ingredient',
                ),
                onPressed: alEditar,
                icon: const Icon(AppleIcons.edit_outlined),
              ),
              IconButton(
                tooltip: TextoBilingue.mostrar(
                  esIngles,
                  'Eliminar insumo',
                  'Delete ingredient',
                ),
                onPressed: alEliminar,
                icon: const Icon(Icons.delete_outline_rounded),
                color: Theme.of(context).colorScheme.error,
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
    required this.alEditar,
  });

  final ProductoMenu producto;
  final List<Insumo> insumos;
  final bool esIngles;
  final VoidCallback alEditar;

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
        leading: const Icon(AppleIcons.receipt_long_outlined),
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
                for (var indice = 0; indice < ingredientes.length; indice++)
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
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: Align(
              alignment: Alignment.centerRight,
              child: OutlinedButton.icon(
                onPressed: alEditar,
                icon: const Icon(Icons.edit_note_rounded),
                label: Text(
                  TextoBilingue.mostrar(
                    esIngles,
                    'Editar Receta',
                    'Edit Recipe',
                  ),
                ),
              ),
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
            Icon(AppleIcons.star_rounded, size: 18, color: color.tertiary),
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
            style: Theme.of(context).textTheme.labelLarge
                ?.copyWith(fontWeight: esMasCostoso ? FontWeight.w800 : null),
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

class _DatosInsumo {
  const _DatosInsumo({
    required this.nombre,
    required this.unidad,
    required this.nombreProveedor,
    required this.costoUnitario,
    required this.stock,
    required this.stockMinimo,
  });

  final String nombre;
  final String unidad;
  final String nombreProveedor;
  final double costoUnitario;
  final double stock;
  final double stockMinimo;
}

class _DialogoInsumo extends StatefulWidget {
  const _DialogoInsumo({required this.esIngles, this.insumo});

  final bool esIngles;
  final Insumo? insumo;

  @override
  State<_DialogoInsumo> createState() => _EstadoDialogoInsumo();
}

class _EstadoDialogoInsumo extends State<_DialogoInsumo> {
  final GlobalKey<FormState> _formulario = GlobalKey<FormState>();
  late final TextEditingController _nombre;
  late final TextEditingController _proveedor;
  late final TextEditingController _costo;
  late final TextEditingController _stock;
  late final TextEditingController _stockMinimo;
  late String _unidad;

  bool get _esEdicion => widget.insumo != null;

  @override
  void initState() {
    super.initState();
    final insumo = widget.insumo;
    _nombre = TextEditingController(text: insumo?.nombre ?? '');
    _proveedor = TextEditingController(text: insumo?.nombreProveedor ?? '');
    _costo = TextEditingController(
      text: insumo?.costoUnitario.toString() ?? '',
    );
    _stock = TextEditingController(text: _textoNumero(insumo?.stockActual));
    _stockMinimo = TextEditingController(
      text: _textoNumero(insumo?.stockMinimo),
    );
    _unidad = insumo?.unidad ?? 'g';
  }

  @override
  void dispose() {
    _nombre.dispose();
    _proveedor.dispose();
    _costo.dispose();
    _stock.dispose();
    _stockMinimo.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final esIngles = widget.esIngles;
    final tamano = MediaQuery.sizeOf(context);
    final etiquetaStock = TextoBilingue.mostrar(
      esIngles,
      _esEdicion ? 'Stock actual' : 'Stock inicial',
      _esEdicion ? 'Current stock' : 'Initial stock',
    );
    return AlertDialog(
      title: Text(
        TextoBilingue.mostrar(
          esIngles,
          _esEdicion ? 'Editar insumo' : 'Nuevo ingrediente',
          _esEdicion ? 'Edit ingredient' : 'New ingredient',
        ),
      ),
      content: SizedBox(
        width: tamano.width < 680 ? tamano.width * 0.78 : 480,
        child: Form(
          key: _formulario,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: _nombre,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: InputDecoration(
                    labelText: TextoBilingue.mostrar(
                      esIngles,
                      'Nombre del insumo',
                      'Ingredient name',
                    ),
                  ),
                  validator: (valor) => (valor ?? '').trim().isEmpty
                      ? TextoBilingue.mostrar(
                          esIngles,
                          'Ingresa un nombre.',
                          'Enter a name.',
                        )
                      : null,
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: _unidad,
                  decoration: InputDecoration(
                    labelText: TextoBilingue.mostrar(
                      esIngles,
                      'Unidad base',
                      'Base unit',
                    ),
                  ),
                  items: const ['g', 'ml', 'unid']
                      .map(
                        (unidad) => DropdownMenuItem(
                          value: unidad,
                          child: Text(unidad),
                        ),
                      )
                      .toList(),
                  onChanged: (unidad) {
                    if (unidad != null) {
                      setState(() => _unidad = unidad);
                    }
                  },
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _proveedor,
                  textCapitalization: TextCapitalization.words,
                  decoration: InputDecoration(
                    labelText: TextoBilingue.mostrar(
                      esIngles,
                      'Proveedor',
                      'Supplier',
                    ),
                  ),
                  validator: (valor) => (valor ?? '').trim().isEmpty
                      ? TextoBilingue.mostrar(
                          esIngles,
                          'Ingresa un proveedor.',
                          'Enter a supplier.',
                        )
                      : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _costo,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: InputDecoration(
                    labelText: TextoBilingue.mostrar(
                      esIngles,
                      'Costo por $_unidad',
                      'Cost per $_unidad',
                    ),
                    prefixText: 'Bs ',
                    helperText: _ayudaCosto(esIngles, _unidad),
                    helperMaxLines: 2,
                  ),
                  validator: (valor) =>
                      _validarNumero(esIngles, valor, permitirCero: true),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _stock,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: InputDecoration(
                    labelText: '$etiquetaStock ($_unidad)',
                  ),
                  validator: (valor) =>
                      _validarNumero(esIngles, valor, permitirCero: true),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _stockMinimo,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: InputDecoration(
                    labelText: TextoBilingue.mostrar(
                      esIngles,
                      'Stock mínimo ($_unidad)',
                      'Minimum stock ($_unidad)',
                    ),
                  ),
                  validator: (valor) =>
                      _validarNumero(esIngles, valor, permitirCero: true),
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(TextoBilingue.mostrar(esIngles, 'Cancelar', 'Cancel')),
        ),
        FilledButton(
          onPressed: () {
            if (!_formulario.currentState!.validate()) {
              return;
            }
            Navigator.pop(
              context,
              _DatosInsumo(
                nombre: _nombre.text.trim(),
                unidad: _unidad,
                nombreProveedor: _proveedor.text.trim(),
                costoUnitario: _leerNumero(_costo.text),
                stock: _leerNumero(_stock.text),
                stockMinimo: _leerNumero(_stockMinimo.text),
              ),
            );
          },
          child: Text(
            TextoBilingue.mostrar(
              esIngles,
              _esEdicion ? 'Guardar cambios' : 'Crear insumo',
              _esEdicion ? 'Save changes' : 'Create ingredient',
            ),
          ),
        ),
      ],
    );
  }

  String _ayudaCosto(bool esIngles, String unidad) {
    final ayuda = switch (unidad) {
      'g' => TextoBilingue.mostrar(
        esIngles,
        'Se guarda en Bs/g. Ej.: Bs 48/kg = Bs 0,048/g.',
        'Stored in Bs/g. Example: Bs 48/kg = Bs 0.048/g.',
      ),
      'ml' => TextoBilingue.mostrar(
        esIngles,
        'Se guarda en Bs/ml. Ej.: Bs 16/L = Bs 0,016/ml.',
        'Stored in Bs/ml. Example: Bs 16/L = Bs 0.016/ml.',
      ),
      _ => TextoBilingue.mostrar(
        esIngles,
        'Se guarda en Bs/unid.',
        'Stored in Bs/unit.',
      ),
    };
    return ayuda;
  }

  String? _validarNumero(
    bool esIngles,
    String? valor, {
    required bool permitirCero,
  }) {
    final numero = double.tryParse((valor ?? '').replaceAll(',', '.'));
    if (numero == null ||
        !numero.isFinite ||
        numero < 0 ||
        (!permitirCero && numero == 0)) {
      return TextoBilingue.mostrar(
        esIngles,
        'Ingresa un número válido no negativo.',
        'Enter a valid non-negative number.',
      );
    }
    return null;
  }
}

String _textoNumero(double? valor) => valor?.toString() ?? '';
double _leerNumero(String texto) =>
    double.parse(texto.trim().replaceAll(',', '.'));

String _formatearCantidadMerma(double cantidad) {
  if (cantidad == cantidad.roundToDouble()) {
    return cantidad.toStringAsFixed(0);
  }
  return cantidad
      .toStringAsFixed(2)
      .replaceFirst(RegExp(r'0+$'), '')
      .replaceFirst(RegExp(r'\.$'), '');
}

class _DatosMerma {
  const _DatosMerma({
    required this.idInsumo,
    required this.cantidadPerdida,
    required this.motivo,
  });

  final String idInsumo;
  final double cantidadPerdida;
  final String motivo;
}

class _DialogoMerma extends StatefulWidget {
  const _DialogoMerma({required this.insumos, required this.esIngles});

  final List<Insumo> insumos;
  final bool esIngles;

  @override
  State<_DialogoMerma> createState() => _EstadoDialogoMerma();
}

class _EstadoDialogoMerma extends State<_DialogoMerma> {
  final GlobalKey<FormState> _formulario = GlobalKey<FormState>();
  final TextEditingController _cantidad = TextEditingController();
  final TextEditingController _motivo = TextEditingController();
  Insumo? _insumoSeleccionado;

  @override
  void initState() {
    super.initState();
    if (widget.insumos.isNotEmpty) {
      _insumoSeleccionado = widget.insumos.first;
    }
  }

  @override
  void dispose() {
    _cantidad.dispose();
    _motivo.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final esIngles = widget.esIngles;
    final tamano = MediaQuery.sizeOf(context);
    return AlertDialog(
      title: Text(
        TextoBilingue.mostrar(esIngles, 'Registrar merma', 'Record waste'),
      ),
      content: SizedBox(
        width: tamano.width < 680 ? tamano.width * 0.78 : 480,
        child: widget.insumos.isEmpty
            ? Text(
                TextoBilingue.mostrar(
                  esIngles,
                  'No hay insumos disponibles para registrar una merma.',
                  'There are no ingredients available to record waste.',
                ),
              )
            : Form(
                key: _formulario,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      DropdownButtonFormField<Insumo>(
                        initialValue: _insumoSeleccionado,
                        isExpanded: true,
                        decoration: InputDecoration(
                          labelText: TextoBilingue.mostrar(
                            esIngles,
                            'Insumo',
                            'Ingredient',
                          ),
                        ),
                        items: widget.insumos
                            .map(
                              (insumo) => DropdownMenuItem(
                                value: insumo,
                                child: Text(
                                  '${insumo.nombre} · stock '
                                  '${_formatearCantidadMerma(insumo.stockActual)} '
                                  '${insumo.unidad}',
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            )
                            .toList(),
                        onChanged: (insumo) {
                          if (insumo != null) {
                            setState(() => _insumoSeleccionado = insumo);
                          }
                        },
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _cantidad,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        decoration: InputDecoration(
                          labelText: TextoBilingue.mostrar(
                            esIngles,
                            'Cantidad perdida',
                            'Quantity lost',
                          ),
                          suffixText: _insumoSeleccionado?.unidad,
                          helperText: _insumoSeleccionado == null
                              ? null
                              : 'Stock actual: '
                                    '${_formatearCantidadMerma(_insumoSeleccionado!.stockActual)} '
                                    '${_insumoSeleccionado!.unidad}',
                        ),
                        validator: (valor) {
                          final cantidad = double.tryParse(
                            (valor ?? '').replaceAll(',', '.'),
                          );
                          final insumo = _insumoSeleccionado;
                          if (cantidad == null ||
                              !cantidad.isFinite ||
                              cantidad <= 0) {
                            return TextoBilingue.mostrar(
                              esIngles,
                              'Ingresa una cantidad mayor que cero.',
                              'Enter a quantity greater than zero.',
                            );
                          }
                          if (insumo != null && cantidad > insumo.stockActual) {
                            return TextoBilingue.mostrar(
                              esIngles,
                              'No puede superar el stock actual.',
                              'It cannot exceed current stock.',
                            );
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _motivo,
                        textCapitalization: TextCapitalization.sentences,
                        decoration: InputDecoration(
                          labelText: TextoBilingue.mostrar(
                            esIngles,
                            'Motivo',
                            'Reason',
                          ),
                          hintText: TextoBilingue.mostrar(
                            esIngles,
                            'Producto dañado, error de cocción, vencimiento…',
                            'Damaged product, cooking error, expiration…',
                          ),
                        ),
                        validator: (valor) => (valor ?? '').trim().isEmpty
                            ? TextoBilingue.mostrar(
                                esIngles,
                                'Describe el motivo de la merma.',
                                'Enter the reason for the waste.',
                              )
                            : null,
                      ),
                    ],
                  ),
                ),
              ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(TextoBilingue.mostrar(esIngles, 'Cancelar', 'Cancel')),
        ),
        FilledButton(
          onPressed: widget.insumos.isEmpty
              ? null
              : () {
                  if (!_formulario.currentState!.validate()) {
                    return;
                  }
                  Navigator.pop(
                    context,
                    _DatosMerma(
                      idInsumo: _insumoSeleccionado!.id,
                      cantidadPerdida: _leerNumero(_cantidad.text),
                      motivo: _motivo.text.trim(),
                    ),
                  );
                },
          child: Text(
            TextoBilingue.mostrar(esIngles, 'Registrar Merma', 'Record Waste'),
          ),
        ),
      ],
    );
  }
}

class _IngredienteBorradorReceta {
  _IngredienteBorradorReceta({
    required this.insumo,
    required this.controladorCantidad,
    required this.unidad,
  });

  final Insumo insumo;
  final TextEditingController controladorCantidad;
  String unidad;

  void dispose() => controladorCantidad.dispose();
}

class _DialogoEditorReceta extends StatefulWidget {
  const _DialogoEditorReceta({
    required this.producto,
    required this.insumos,
    required this.receta,
    required this.costoUnitario,
    required this.esIngles,
  });

  final ProductoMenu producto;
  final List<Insumo> insumos;
  final List<IngredienteReceta> receta;
  final double Function(String idInsumo) costoUnitario;
  final bool esIngles;

  @override
  State<_DialogoEditorReceta> createState() => _EstadoDialogoEditorReceta();
}

class _EstadoDialogoEditorReceta extends State<_DialogoEditorReceta> {
  final GlobalKey<FormState> _formulario = GlobalKey<FormState>();
  final TextEditingController _cantidadNueva = TextEditingController();
  late final List<_IngredienteBorradorReceta> _ingredientes;
  String? _idNuevoInsumo;
  String? _unidadNueva;
  String? _errorNuevo;
  String? _errorReceta;

  @override
  void initState() {
    super.initState();
    _ingredientes = widget.receta.map((ingrediente) {
      final insumo = widget.insumos.firstWhere(
        (insumo) => insumo.id == ingrediente.idInsumo,
      );
      return _IngredienteBorradorReceta(
        insumo: insumo,
        controladorCantidad: TextEditingController(
          text: _formatearCantidadReceta(ingrediente.cantidad),
        ),
        unidad: insumo.unidad,
      );
    }).toList();
    final disponible = _insumosDisponibles;
    if (disponible.isNotEmpty) {
      _idNuevoInsumo = disponible.first.id;
      _unidadNueva = disponible.first.unidad;
    }
  }

  @override
  void dispose() {
    _cantidadNueva.dispose();
    for (final ingrediente in _ingredientes) {
      ingrediente.dispose();
    }
    super.dispose();
  }

  List<Insumo> get _insumosDisponibles {
    final idsUsados = _ingredientes.map((ingrediente) => ingrediente.insumo.id);
    return widget.insumos
        .where((insumo) => !idsUsados.contains(insumo.id))
        .toList();
  }

  Insumo? get _insumoNuevo {
    for (final insumo in widget.insumos) {
      if (insumo.id == _idNuevoInsumo) {
        return insumo;
      }
    }
    return null;
  }

  double? get _costoTotalEstimado {
    if (_ingredientes.isEmpty) {
      return null;
    }
    var total = 0.0;
    for (final ingrediente in _ingredientes) {
      final cantidad = _cantidadBase(ingrediente);
      if (cantidad == null) {
        return null;
      }
      total += cantidad * widget.costoUnitario(ingrediente.insumo.id);
    }
    return total;
  }

  double? get _margenEstimado {
    final costo = _costoTotalEstimado;
    if (costo == null || widget.producto.precioVenta <= 0) {
      return null;
    }
    return (widget.producto.precioVenta - costo) /
        widget.producto.precioVenta *
        100;
  }

  @override
  Widget build(BuildContext context) {
    final esIngles = widget.esIngles;
    final dimensiones = MediaQuery.sizeOf(context);
    final formato = Theme.of(context);
    return AlertDialog(
      title: Text(
        '${TextoBilingue.mostrar(esIngles, 'Editar receta', 'Edit recipe')} · '
        '${esIngles ? widget.producto.nombreIngles : widget.producto.nombre}',
      ),
      content: SizedBox(
        width: dimensiones.width < 700 ? dimensiones.width * 0.78 : 620,
        height: dimensiones.height < 640 ? dimensiones.height * 0.48 : 460,
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                child: Form(
                  key: _formulario,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        TextoBilingue.mostrar(
                          esIngles,
                          'Modifica cantidades o agrega y quita ingredientes. '
                              'Las cantidades se guardan convertidas a la unidad base.',
                          'Change amounts or add and remove ingredients. '
                              'Amounts are saved in the ingredient base unit.',
                        ),
                        style: formato.textTheme.bodySmall,
                      ),
                      const SizedBox(height: 12),
                      for (final ingrediente in _ingredientes)
                        _filaIngrediente(context, ingrediente),
                      if (_errorReceta != null)
                        Padding(
                          padding: const EdgeInsets.only(top: 8),
                          child: Text(
                            _errorReceta!,
                            style: TextStyle(color: formato.colorScheme.error),
                          ),
                        ),
                      const SizedBox(height: 14),
                      _seccionAgregarIngrediente(context),
                    ],
                  ),
                ),
              ),
            ),
            const Divider(height: 18),
            _resumenCostos(context),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(TextoBilingue.mostrar(esIngles, 'Cancelar', 'Cancel')),
        ),
        FilledButton.icon(
          onPressed: _guardarReceta,
          icon: const Icon(Icons.save_outlined),
          label: Text(
            TextoBilingue.mostrar(esIngles, 'Guardar Receta', 'Save Recipe'),
          ),
        ),
      ],
    );
  }

  Widget _filaIngrediente(
    BuildContext context,
    _IngredienteBorradorReceta ingrediente,
  ) {
    final esIngles = widget.esIngles;
    final color = Theme.of(context).colorScheme;
    return Container(
      key: ValueKey(ingrediente.insumo.id),
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: color.surfaceContainerLow,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  ingrediente.insumo.nombre,
                  style: Theme.of(context).textTheme.titleSmall,
                ),
              ),
              IconButton(
                tooltip: TextoBilingue.mostrar(
                  esIngles,
                  'Quitar ingrediente',
                  'Remove ingredient',
                ),
                onPressed: () => _quitarIngrediente(ingrediente),
                icon: const Icon(Icons.remove_circle_outline_rounded),
                color: color.error,
                visualDensity: VisualDensity.compact,
              ),
            ],
          ),
          Row(
            children: [
              Expanded(
                child: TextFormField(
                  controller: ingrediente.controladorCantidad,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: InputDecoration(
                    labelText: TextoBilingue.mostrar(
                      esIngles,
                      'Cantidad',
                      'Amount',
                    ),
                    isDense: true,
                  ),
                  validator: (valor) {
                    final numero = _intentarLeerNumero(valor ?? '');
                    if (numero == null || !numero.isFinite || numero <= 0) {
                      return TextoBilingue.mostrar(
                        esIngles,
                        'Usa una cantidad mayor que cero.',
                        'Enter an amount greater than zero.',
                      );
                    }
                    return null;
                  },
                  onChanged: (_) => setState(() {}),
                ),
              ),
              const SizedBox(width: 8),
              SizedBox(
                width: 110,
                child: DropdownButtonFormField<String>(
                  initialValue: ingrediente.unidad,
                  isExpanded: true,
                  decoration: InputDecoration(
                    labelText: TextoBilingue.mostrar(
                      esIngles,
                      'Unidad',
                      'Unit',
                    ),
                    isDense: true,
                  ),
                  items: _unidadesDeEntrada(ingrediente.insumo.unidad)
                      .map(
                        (unidad) => DropdownMenuItem(
                          value: unidad,
                          child: Text(unidad),
                        ),
                      )
                      .toList(),
                  onChanged: (unidad) {
                    if (unidad != null) {
                      _cambiarUnidad(ingrediente, unidad);
                    }
                  },
                ),
              ),
            ],
          ),
          Align(
            alignment: Alignment.centerLeft,
            child: Text(
              '${TextoBilingue.mostrar(widget.esIngles, 'Costo', 'Cost')}: '
              'Bs ${widget.costoUnitario(ingrediente.insumo.id).toStringAsFixed(4)}'
              '/${ingrediente.insumo.unidad}',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ),
        ],
      ),
    );
  }

  Widget _seccionAgregarIngrediente(BuildContext context) {
    final esIngles = widget.esIngles;
    final disponibles = _insumosDisponibles;
    final insumoSeleccionado = _insumoNuevo;
    final unidades = insumoSeleccionado == null
        ? const <String>[]
        : _unidadesDeEntrada(insumoSeleccionado.unidad);
    return Card(
      color: Theme.of(context).colorScheme.surfaceContainerLow,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              TextoBilingue.mostrar(
                esIngles,
                'Agregar ingrediente',
                'Add ingredient',
              ),
              style: Theme.of(context).textTheme.titleSmall,
            ),
            const SizedBox(height: 8),
            if (disponibles.isEmpty)
              Text(
                TextoBilingue.mostrar(
                  esIngles,
                  'Todos los insumos están en esta receta.',
                  'All ingredients are already in this recipe.',
                ),
              )
            else ...[
              DropdownButtonFormField<String>(
                initialValue: _idNuevoInsumo,
                isExpanded: true,
                decoration: InputDecoration(
                  labelText: TextoBilingue.mostrar(
                    esIngles,
                    'Insumo',
                    'Ingredient',
                  ),
                ),
                items: disponibles
                    .map(
                      (insumo) => DropdownMenuItem(
                        value: insumo.id,
                        child: Text(
                          '${insumo.nombre} (${insumo.unidad})',
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    )
                    .toList(),
                onChanged: (id) {
                  setState(() {
                    _idNuevoInsumo = id;
                    _unidadNueva = _insumoNuevo?.unidad;
                    _errorNuevo = null;
                  });
                },
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _cantidadNueva,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: InputDecoration(
                        labelText: TextoBilingue.mostrar(
                          esIngles,
                          'Cantidad',
                          'Amount',
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  SizedBox(
                    width: 110,
                    child: DropdownButtonFormField<String>(
                      initialValue: _unidadNueva,
                      isExpanded: true,
                      decoration: InputDecoration(
                        labelText: TextoBilingue.mostrar(
                          esIngles,
                          'Unidad',
                          'Unit',
                        ),
                      ),
                      items: unidades
                          .map(
                            (unidad) => DropdownMenuItem(
                              value: unidad,
                              child: Text(unidad),
                            ),
                          )
                          .toList(),
                      onChanged: (unidad) {
                        if (unidad != null) {
                          setState(() {
                            _unidadNueva = unidad;
                            _errorNuevo = null;
                          });
                        }
                      },
                    ),
                  ),
                ],
              ),
              if (_errorNuevo != null)
                Padding(
                  padding: const EdgeInsets.only(top: 5),
                  child: Text(
                    _errorNuevo!,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                ),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton.icon(
                  onPressed: _agregarIngrediente,
                  icon: const Icon(Icons.add_rounded),
                  label: Text(
                    TextoBilingue.mostrar(
                      esIngles,
                      'Agregar a receta',
                      'Add to recipe',
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _resumenCostos(BuildContext context) {
    final costo = _costoTotalEstimado;
    final margen = _margenEstimado;
    return Wrap(
      alignment: WrapAlignment.spaceBetween,
      runSpacing: 8,
      children: [
        _datoResumen(
          context,
          TextoBilingue.mostrar(
            widget.esIngles,
            'Nuevo Costo Total (Bs)',
            'New Total Cost (Bs)',
          ),
          costo?.toStringAsFixed(2) ?? '—',
        ),
        _datoResumen(
          context,
          TextoBilingue.mostrar(
            widget.esIngles,
            'Nuevo Margen (%)',
            'New Margin (%)',
          ),
          margen == null ? '—' : '${margen.toStringAsFixed(1)}%',
        ),
      ],
    );
  }

  Widget _datoResumen(BuildContext context, String etiqueta, String valor) {
    return SizedBox(
      width: 190,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(etiqueta, style: Theme.of(context).textTheme.labelSmall),
          Text(valor, style: Theme.of(context).textTheme.titleMedium),
        ],
      ),
    );
  }

  void _agregarIngrediente() {
    final insumo = _insumoNuevo;
    final unidad = _unidadNueva;
    final cantidad = _intentarLeerNumero(_cantidadNueva.text);
    if (insumo == null ||
        unidad == null ||
        cantidad == null ||
        !cantidad.isFinite ||
        cantidad <= 0) {
      setState(() {
        _errorNuevo = TextoBilingue.mostrar(
          widget.esIngles,
          'Selecciona un insumo e ingresa una cantidad válida.',
          'Select an ingredient and enter a valid amount.',
        );
      });
      return;
    }
    setState(() {
      _ingredientes.add(
        _IngredienteBorradorReceta(
          insumo: insumo,
          controladorCantidad: TextEditingController(
            text: _cantidadNueva.text.trim().replaceAll(',', '.'),
          ),
          unidad: unidad,
        ),
      );
      _cantidadNueva.clear();
      _errorNuevo = null;
      _errorReceta = null;
      final disponibles = _insumosDisponibles;
      _idNuevoInsumo = disponibles.isEmpty ? null : disponibles.first.id;
      _unidadNueva = _insumoNuevo?.unidad;
    });
  }

  void _quitarIngrediente(_IngredienteBorradorReceta ingrediente) {
    setState(() {
      _ingredientes.remove(ingrediente);
      ingrediente.dispose();
      if (_idNuevoInsumo == null) {
        _idNuevoInsumo = _insumosDisponibles.firstOrNull?.id;
        _unidadNueva = _insumoNuevo?.unidad;
      }
    });
  }

  void _cambiarUnidad(
    _IngredienteBorradorReceta ingrediente,
    String nuevaUnidad,
  ) {
    final cantidad = _intentarLeerNumero(ingrediente.controladorCantidad.text);
    if (cantidad != null && cantidad.isFinite) {
      final cantidadBase =
          cantidad *
          _factorConversion(ingrediente.unidad, ingrediente.insumo.unidad);
      ingrediente.controladorCantidad.text = _formatearCantidadReceta(
        cantidadBase /
            _factorConversion(nuevaUnidad, ingrediente.insumo.unidad),
      );
    }
    setState(() => ingrediente.unidad = nuevaUnidad);
  }

  double? _cantidadBase(_IngredienteBorradorReceta ingrediente) {
    final cantidad = _intentarLeerNumero(ingrediente.controladorCantidad.text);
    if (cantidad == null || !cantidad.isFinite || cantidad <= 0) {
      return null;
    }
    return cantidad *
        _factorConversion(ingrediente.unidad, ingrediente.insumo.unidad);
  }

  void _guardarReceta() {
    if (_ingredientes.isEmpty) {
      setState(() {
        _errorReceta = TextoBilingue.mostrar(
          widget.esIngles,
          'La receta debe tener al menos un ingrediente.',
          'The recipe must contain at least one ingredient.',
        );
      });
      return;
    }
    if (!_formulario.currentState!.validate()) {
      return;
    }
    final receta = _ingredientes
        .map(
          (ingrediente) => IngredienteReceta(
            idInsumo: ingrediente.insumo.id,
            cantidad: _cantidadBase(ingrediente)!,
          ),
        )
        .toList();
    Navigator.pop(context, receta);
  }
}

List<String> _unidadesDeEntrada(String unidadBase) {
  switch (unidadBase) {
    case 'g':
      return const ['g', 'kg', 'oz'];
    case 'ml':
      return const ['ml', 'L', 'oz'];
    default:
      return const ['unid'];
  }
}

double _factorConversion(String unidadEntrada, String unidadBase) {
  if (unidadEntrada == unidadBase) {
    return 1;
  }
  if (unidadBase == 'g') {
    if (unidadEntrada == 'kg') {
      return 1000;
    }
    if (unidadEntrada == 'oz') {
      return 28.35;
    }
  }
  if (unidadBase == 'ml') {
    if (unidadEntrada == 'L') {
      return 1000;
    }
    if (unidadEntrada == 'oz') {
      return 29.57;
    }
  }
  throw ArgumentError('La unidad ingresada no corresponde a la unidad base.');
}

double? _intentarLeerNumero(String valor) =>
    double.tryParse(valor.trim().replaceAll(',', '.'));
