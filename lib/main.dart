import 'package:flutter/material.dart';

import 'nucleo/tema/tema_aplicacion.dart';
import 'presentacion/componentes_globales/texto_bilingue.dart';
import 'presentacion/modulos/administrador/pantallas/pantalla_administrador.dart';
import 'presentacion/modulos/cocina_barra/pantallas/pantalla_cocina_barra.dart';
import 'presentacion/modulos/mesero_caja/controladores/controlador_silpancheria.dart';
import 'presentacion/modulos/mesero_caja/pantallas/pantalla_mesero_caja.dart';

void main() {
  runApp(const AplicacionSilpancheria());
}

class AplicacionSilpancheria extends StatefulWidget {
  const AplicacionSilpancheria({super.key});

  @override
  State<AplicacionSilpancheria> createState() =>
      _EstadoAplicacionSilpancheria();
}

class _EstadoAplicacionSilpancheria extends State<AplicacionSilpancheria> {
  late final ControladorSilpancheria _controlador;

  @override
  void initState() {
    super.initState();
    _controlador = ControladorSilpancheria();
  }

  @override
  void dispose() {
    _controlador.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Silpanchería El Valle',
      debugShowCheckedModeBanner: false,
      theme: crearTemaAplicacion(),
      home: PantallaPrincipal(controlador: _controlador),
    );
  }
}

class PantallaPrincipal extends StatefulWidget {
  const PantallaPrincipal({required this.controlador, super.key});

  final ControladorSilpancheria controlador;

  @override
  State<PantallaPrincipal> createState() => _EstadoPantallaPrincipal();
}

class _EstadoPantallaPrincipal extends State<PantallaPrincipal> {
  int _indiceSeleccionado = 0;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, restricciones) {
        final esMovil = restricciones.maxWidth < 760;
        return AnimatedBuilder(
          animation: widget.controlador,
          builder: (context, _) {
            final esIngles = widget.controlador.esIngles;
            return Scaffold(
              body: SafeArea(
                child: Column(
                  children: [
                    _BarraSuperior(
                      controlador: widget.controlador,
                      esIngles: esIngles,
                      esMovil: esMovil,
                      alReiniciar: _confirmarReinicio,
                      alEjecutarDemo: _ejecutarDemo,
                    ),
                    if (!esMovil)
                      NavigationBar(
                        height: 72,
                        selectedIndex: _indiceSeleccionado,
                        onDestinationSelected: (indice) {
                          setState(() => _indiceSeleccionado = indice);
                        },
                        destinations: _destinos(esIngles),
                      ),
                    Expanded(
                      child: IndexedStack(
                        index: _indiceSeleccionado,
                        children: [
                          PantallaMeseroCaja(controlador: widget.controlador),
                          PantallaCocinaBarra(controlador: widget.controlador),
                          PantallaAdministrador(
                            controlador: widget.controlador,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              bottomNavigationBar: esMovil
                  ? NavigationBar(
                      selectedIndex: _indiceSeleccionado,
                      onDestinationSelected: (indice) {
                        setState(() => _indiceSeleccionado = indice);
                      },
                      destinations: _destinos(esIngles),
                    )
                  : null,
            );
          },
        );
      },
    );
  }

  List<NavigationDestination> _destinos(bool esIngles) => [
    NavigationDestination(
      icon: const Icon(Icons.point_of_sale_outlined),
      selectedIcon: const Icon(Icons.point_of_sale_rounded),
      label: TextoBilingue.mostrar(esIngles, 'Mesero / Caja', 'Waiter / Cash'),
    ),
    NavigationDestination(
      icon: const Icon(Icons.soup_kitchen_outlined),
      selectedIcon: const Icon(Icons.soup_kitchen_rounded),
      label: TextoBilingue.mostrar(esIngles, 'Cocina / Barra', 'Kitchen / Bar'),
    ),
    NavigationDestination(
      icon: const Icon(Icons.dashboard_outlined),
      selectedIcon: const Icon(Icons.dashboard_rounded),
      label: TextoBilingue.mostrar(esIngles, 'Administrador', 'Administrator'),
    ),
  ];

  void _ejecutarDemo() {
    widget.controlador.ejecutarEscenarioDemoOficial();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          TextoBilingue.mostrar(
            widget.controlador.esIngles,
            'Caso práctico aplicado. Carne: 440 g · Naranja: 500 g.',
            'Demo scenario applied. Beef: 440 g · Oranges: 500 g.',
          ),
        ),
      ),
    );
  }

  Future<void> _confirmarReinicio() async {
    final esIngles = widget.controlador.esIngles;
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(
          TextoBilingue.mostrar(esIngles, 'Reiniciar datos', 'Reset data'),
        ),
        content: Text(
          TextoBilingue.mostrar(
            esIngles,
            'Se restaurarán inventario, menú, pedidos y precios semilla.',
            'Inventory, menu, orders, and seed prices will be restored.',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(TextoBilingue.mostrar(esIngles, 'Cancelar', 'Cancel')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(TextoBilingue.mostrar(esIngles, 'Reiniciar', 'Reset')),
          ),
        ],
      ),
    );
    if (confirmar == true && mounted) {
      widget.controlador.reiniciarDatosIniciales();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            TextoBilingue.mostrar(
              esIngles,
              'Datos semilla restaurados.',
              'Seed data restored.',
            ),
          ),
        ),
      );
    }
  }
}

class _BarraSuperior extends StatelessWidget {
  const _BarraSuperior({
    required this.controlador,
    required this.esIngles,
    required this.esMovil,
    required this.alReiniciar,
    required this.alEjecutarDemo,
  });

  final ControladorSilpancheria controlador;
  final bool esIngles;
  final bool esMovil;
  final VoidCallback alReiniciar;
  final VoidCallback alEjecutarDemo;

  @override
  Widget build(BuildContext context) {
    final marca = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 46,
          height: 46,
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.primary,
            borderRadius: BorderRadius.circular(15),
          ),
          child: const Icon(Icons.restaurant_rounded, color: Colors.white),
        ),
        const SizedBox(width: 12),
        Flexible(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Silpanchería El Valle — Cochabamba',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.titleLarge,
              ),
              Text(
                TextoBilingue.mostrar(
                  esIngles,
                  'Gestión gastronómica inteligente',
                  'Smart restaurant operations',
                ),
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ),
        ),
      ],
    );
    final acciones = Wrap(
      spacing: 8,
      runSpacing: 8,
      alignment: WrapAlignment.end,
      children: [
        FilledButton.icon(
          onPressed: alEjecutarDemo,
          icon: const Icon(Icons.play_arrow_rounded),
          label: Text(
            TextoBilingue.mostrar(
              esIngles,
              'Demo Caso Práctico',
              'Run Case Demo',
            ),
          ),
        ),
        OutlinedButton.icon(
          onPressed: alReiniciar,
          icon: const Icon(Icons.restart_alt_rounded),
          label: Text(TextoBilingue.mostrar(esIngles, 'Reiniciar', 'Reset')),
        ),
        OutlinedButton(
          onPressed: controlador.alternarIdioma,
          child: Text(esIngles ? 'EN / ES' : 'ES / EN'),
        ),
      ],
    );

    return Padding(
      padding: EdgeInsets.fromLTRB(
        esMovil ? 16 : 24,
        14,
        esMovil ? 16 : 24,
        12,
      ),
      child: esMovil
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [marca, const SizedBox(height: 12), acciones],
            )
          : Row(
              children: [
                Expanded(child: marca),
                const SizedBox(width: 16),
                Flexible(child: acciones),
              ],
            ),
    );
  }
}
