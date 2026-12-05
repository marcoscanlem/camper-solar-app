import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// CHECKLIST CAMPER SOLAR PRO
/// Dos listas de recordatorio: "Al salir" y "Al llegar".
/// Se pueden marcar, editar, borrar cualquier tarea y crear tareas nuevas.
/// Todo se guarda en el móvil.

class _Tarea {
  _Tarea(this.texto, {this.hecha = false});

  String texto;
  bool hecha;
}

// Edita estas listas para cambiar las tareas que vienen de serie.
const List<String> _salirInicial = [
  'Cerrar claraboyas y ventanas',
  'Cerrar la llave del gas',
  'Nevera en modo 12 V (si es trivalente)',
  'Bombonas bien sujetas',
  'Moto o bicicletas sujetas (si se llevan)',
  'Cuñas y calzos recogidos',
  'Cable de 230 V desconectado y recogido',
  'Toldo, mesa y sillas recogidos',
  'Escalón recogido',
  'Armarios, cajones y nevera cerrados',
  'Objetos sueltos guardados',
  'Bomba de agua y calefacción apagadas',
];

const List<String> _llegarInicial = [
  'Freno de mano puesto y marcha metida',
  'Calzar y nivelar (usa el inclinómetro)',
  'Conectar el cable de 230 V (si hay toma)',
  'Abrir la llave del gas',
  'Nevera: pasar de 12 V a gas o 230 V',
  'Abrir claraboyas para ventilar',
  'Comprobar el agua limpia y conectar la bomba',
  'Sacar el escalón',
  'Revisar la batería de servicio',
];

List<_Tarea> _porDefecto(List<String> textos) =>
    [for (final t in textos) _Tarea(t)];

class ChecklistPage extends StatefulWidget {
  const ChecklistPage({super.key});

  @override
  State<ChecklistPage> createState() => _ChecklistPageState();
}

class _ChecklistPageState extends State<ChecklistPage> {
  static const String _kKey = 'checklist_v1';

  bool _salir = true;

  List<_Tarea> _listaSalir = _porDefecto(_salirInicial);
  List<_Tarea> _listaLlegar = _porDefecto(_llegarInicial);

  List<_Tarea> get _lista => _salir ? _listaSalir : _listaLlegar;

  @override
  void initState() {
    super.initState();
    _cargar();
  }

  // ------------------------------------------------------
  // Guardado y carga
  // ------------------------------------------------------

  Future<void> _cargar() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_kKey);
      if (raw == null) return;

      final m = jsonDecode(raw);
      if (m is! Map) return;

      List<_Tarea>? leer(dynamic l) {
        if (l is! List) return null;

        final out = <_Tarea>[];

        for (final e in l) {
          if (e is Map && e['t'] is String) {
            out.add(_Tarea(e['t'] as String, hecha: e['d'] == true));
          }
        }

        return out;
      }

      final s = leer(m['salir']);
      final l = leer(m['llegar']);

      if (!mounted) return;

      setState(() {
        if (s != null) _listaSalir = s;
        if (l != null) _listaLlegar = l;
      });
    } catch (_) {
      // Si algo falla se quedan las listas de serie.
    }
  }

  Future<void> _guardar() async {
    try {
      final prefs = await SharedPreferences.getInstance();

      List<Map<String, dynamic>> aJson(List<_Tarea> l) =>
          [for (final t in l) {'t': t.texto, 'd': t.hecha}];

      await prefs.setString(
        _kKey,
        jsonEncode({
          'salir': aJson(_listaSalir),
          'llegar': aJson(_listaLlegar),
        }),
      );
    } catch (_) {}
  }

  void _cambiar(VoidCallback fn) {
    setState(fn);
    _guardar();
  }

  // ------------------------------------------------------
  // Acciones
  // ------------------------------------------------------

  /// Pide un texto en un cuadro de diálogo. Devuelve null si se cancela.
  Future<String?> _pedirTexto({
    required String titulo,
    required String boton,
    String inicial = '',
  }) async {
    final c = TextEditingController(text: inicial);

    final r = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(titulo),
        content: TextField(
          controller: c,
          autofocus: true,
          textCapitalization: TextCapitalization.sentences,
          textInputAction: TextInputAction.done,
          onSubmitted: (v) => Navigator.pop(ctx, v.trim()),
          decoration: const InputDecoration(labelText: 'Tarea'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, c.text.trim()),
            child: Text(boton),
          ),
        ],
      ),
    );

    if (r == null || r.isEmpty) return null;

    return r;
  }

  Future<void> _nuevaTarea() async {
    final texto = await _pedirTexto(
      titulo: _salir ? 'Nueva tarea al salir' : 'Nueva tarea al llegar',
      boton: 'Añadir',
    );

    if (texto == null) return;

    _cambiar(() => _lista.add(_Tarea(texto)));
  }

  Future<void> _editar(int i) async {
    final lista = _lista;
    if (i >= lista.length) return;

    final texto = await _pedirTexto(
      titulo: 'Editar tarea',
      boton: 'Guardar',
      inicial: lista[i].texto,
    );

    if (texto == null || i >= lista.length) return;

    _cambiar(() => lista[i].texto = texto);
  }

  void _desmarcarTodo() {
    _cambiar(() {
      for (final t in _lista) {
        t.hecha = false;
      }
    });
  }

  Future<void> _restaurar() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(
          _salir
              ? 'Restaurar la lista "Al salir"'
              : 'Restaurar la lista "Al llegar"',
        ),
        content: const Text(
          'Se borrarán tus cambios y volverá la lista original.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Restaurar'),
          ),
        ],
      ),
    );

    if (ok != true) return;

    _cambiar(() {
      if (_salir) {
        _listaSalir = _porDefecto(_salirInicial);
      } else {
        _listaLlegar = _porDefecto(_llegarInicial);
      }
    });
  }

  void _borrar(int i) {
    final lista = _lista;
    if (i >= lista.length) return;

    final tarea = lista[i];

    _cambiar(() => lista.removeAt(i));

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('Tarea borrada: ${tarea.texto}'),
          action: SnackBarAction(
            label: 'Deshacer',
            onPressed: () {
              _cambiar(
                () => lista.insert(math.min(i, lista.length), tarea),
              );
            },
          ),
        ),
      );
  }

  // ------------------------------------------------------
  // Pantalla
  // ------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;

    final lista = _lista;
    final total = lista.length;
    final hechas = lista.where((t) => t.hecha).length;
    final completa = total > 0 && hechas == total;
    final colorProgreso =
        completa ? Colors.green.shade600 : cs.primary;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Checklist'),
        actions: [
          PopupMenuButton<String>(
            onSelected: (v) {
              if (v == 'desmarcar') _desmarcarTodo();
              if (v == 'restaurar') _restaurar();
            },
            itemBuilder: (_) => const [
              PopupMenuItem(
                value: 'desmarcar',
                child: Text('Desmarcar todo'),
              ),
              PopupMenuItem(
                value: 'restaurar',
                child: Text('Restaurar lista original'),
              ),
            ],
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _nuevaTarea,
        icon: const Icon(Icons.add),
        label: const Text('Nueva tarea'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
        children: [
          SegmentedButton<bool>(
            segments: const [
              ButtonSegment(
                value: true,
                icon: Icon(Icons.directions_car),
                label: Text('Al salir'),
              ),
              ButtonSegment(
                value: false,
                icon: Icon(Icons.local_parking),
                label: Text('Al llegar'),
              ),
            ],
            selected: {_salir},
            onSelectionChanged: (s) => setState(() => _salir = s.first),
          ),

          const SizedBox(height: 16),

          // Progreso
          AnimatedContainer(
            duration: const Duration(milliseconds: 300),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: colorProgreso.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: colorProgreso.withValues(alpha: 0.35),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      completa
                          ? Icons.check_circle
                          : Icons.checklist_rtl,
                      color: colorProgreso,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        completa
                            ? (_salir
                                ? 'Todo listo. ¡Buen viaje!'
                                : 'Todo listo. ¡A disfrutar!')
                            : '$hechas de $total tareas',
                        style: tt.titleSmall?.copyWith(
                          color: colorProgreso,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                LinearProgressIndicator(
                  value: total > 0 ? hechas / total : 0,
                  minHeight: 8,
                  borderRadius: BorderRadius.circular(6),
                  color: colorProgreso,
                ),
              ],
            ),
          ),

          const SizedBox(height: 12),

          if (lista.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 24),
              child: Text(
                'No hay tareas. Pulsa «Nueva tarea» para añadir la '
                'primera o restaura la lista original desde el menú.',
                style: tt.bodyMedium,
                textAlign: TextAlign.center,
              ),
            ),

          for (var i = 0; i < lista.length; i++)
            Dismissible(
              key: ObjectKey(lista[i]),
              direction: DismissDirection.endToStart,
              background: Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.only(right: 20),
                alignment: Alignment.centerRight,
                decoration: BoxDecoration(
                  color: Colors.red.shade700,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(Icons.delete, color: Colors.white),
              ),
              onDismissed: (_) => _borrar(i),
              child: Container(
                margin: const EdgeInsets.only(bottom: 8),
                decoration: BoxDecoration(
                  color: cs.surfaceContainerLow,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: cs.outlineVariant.withValues(alpha: 0.5),
                  ),
                ),
                child: CheckboxListTile(
                  value: lista[i].hecha,
                  onChanged: (v) =>
                      _cambiar(() => lista[i].hecha = v ?? false),
                  controlAffinity: ListTileControlAffinity.leading,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                  title: Text(
                    lista[i].texto,
                    style: tt.bodyLarge?.copyWith(
                      decoration: lista[i].hecha
                          ? TextDecoration.lineThrough
                          : null,
                      color: lista[i].hecha
                          ? cs.onSurface.withValues(alpha: 0.45)
                          : null,
                    ),
                  ),
                  secondary: PopupMenuButton<String>(
                    tooltip: 'Editar o borrar',
                    onSelected: (v) {
                      if (v == 'editar') _editar(i);
                      if (v == 'borrar') _borrar(i);
                    },
                    itemBuilder: (_) => const [
                      PopupMenuItem(
                        value: 'editar',
                        child: Text('Editar texto'),
                      ),
                      PopupMenuItem(
                        value: 'borrar',
                        child: Text('Borrar tarea'),
                      ),
                    ],
                  ),
                ),
              ),
            ),

          const SizedBox(height: 8),

          Text(
            'Toca los tres puntos de una tarea para editarla o borrarla '
            '(también puedes deslizarla hacia la izquierda). '
            'Tus cambios se guardan solos.',
            style: tt.bodySmall,
          ),
        ],
      ),
    );
  }
}
