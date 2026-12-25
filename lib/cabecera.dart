import 'package:flutter/material.dart';

import 'idiomas.dart';
import 'premium.dart';

/// Cabecera común de todas las pantallas de CamperPro:
/// icono, nombre, idioma y botón PRO.
class CamperAppBar extends StatelessWidget implements PreferredSizeWidget {
  const CamperAppBar({
    super.key,
    required this.icono,
    required this.titulo,
    this.color = const Color(0xFFFBBF24),
    this.acciones = const [],
    this.bottom,
  });

  final IconData icono;
  final String titulo;
  final Color color;

  /// Botones propios de la pantalla (menú, etc.).
  final List<Widget> acciones;
  final PreferredSizeWidget? bottom;

  @override
  Size get preferredSize =>
      Size.fromHeight(kToolbarHeight + (bottom?.preferredSize.height ?? 0));

  @override
  Widget build(BuildContext context) {
    return AppBar(
      backgroundColor: const Color(0xFF1E293B),
      titleSpacing: 12,
      title: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icono, color: color, size: 24),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                titulo,
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
          ),
        ],
      ),
      actions: [const IdiomaButton(), const PremiumButton(), ...acciones],
      bottom: bottom,
    );
  }
}
