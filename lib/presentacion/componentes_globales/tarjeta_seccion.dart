import 'package:flutter/material.dart';

class TarjetaSeccion extends StatelessWidget {
  const TarjetaSeccion({
    required this.titulo,
    required this.icono,
    required this.child,
    this.subtitulo,
    super.key,
  });

  final String titulo;
  final String? subtitulo;
  final IconData icono;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(icono, color: Theme.of(context).colorScheme.primary),
                const SizedBox(width: 11),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        titulo,
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      if (subtitulo != null) ...[
                        const SizedBox(height: 3),
                        Text(
                          subtitulo!,
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            child,
          ],
        ),
      ),
    );
  }
}
