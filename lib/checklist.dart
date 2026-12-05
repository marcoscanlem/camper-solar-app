import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// CHECKLIST CAMPER SOLAR PRO
/// Dos listas de recordatorio: "Al salir" y "Al llegar".
/// Se pueden marcar, editar, borrar cualquier tarea y crear tareas nuevas.
/// Todo se guarda en el móvil.

// Colores de la app
const Color _kCard = Color(0xFF1E293B);
const Color _kOscuro = Color(0xFF0B1220);
const Color _kAmbar = Color(0xFFFBBF24);
const Color _kNaranja = Color(0xFFF97316);
const Color _kVerde = Color(0xFF4ADE80);
const Color _kAzul = Color(0xFF38BDF8);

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

/// Icono de cada tarea según las palabras que contiene.
IconData _iconoPara(String texto) {
  final t = texto.toLowerCase();

  bool tiene(List<String> palabras) => palabras.any(t.contains);

  if (tiene(['armario', 'cajon', 'cajón', 'objeto'])) {
    return Icons.inventory_2;
  }
  if (tiene(['nevera', 'frigor'])) return Icons.kitchen;
  if (tiene(['gas', 'bombona'])) return Icons.local_fire_department;
  if (tiene(['claraboya', 'ventana', 'ventil'])) return Icons.window;
  if (tiene(['moto', 'bici'])) return Icons.two_wheeler;
  if (tiene(['cuña', 'calz', 'nivel'])) return Icons.straighten;
  if (tiene(['230', 'cable', 'enchuf', 'corriente'])) return Icons.power;
  if (tiene(['toldo', 'mesa', 'silla'])) return Icons.deck;
  if (tiene(['escal'])) return Icons.stairs;
  if (tiene(['agua', 'bomba', 'grifo'])) return Icons.water_drop;
  if (tiene(['calefac'])) return Icons.whatshot;
  if (tiene(['freno', 'marcha'])) return Icons.local_parking;
  if (tiene(['bater', 'solar'])) return Icons.battery_charging_full;
  if (tiene(['llave', 'cerrar', 'puerta'])) return Icons.lock;

  return Icons.task_alt;
}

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
        backgroundColor: _kCard,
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

  void _alternar(int i, bool? valor) {
    final lista = _lista;
    if (i >= lista.length) return;

    final nuevo = valor ?? !lista[i].hecha;

    _cambiar(() => lista[i].hecha = nuevo);

    // Pequeña vibración al marcar; más marcada al completar la lista.
    if (nuevo && lista.every((t) => t.hecha)) {
      HapticFeedback.mediumImpact();
    } else {
      HapticFeedback.selectionClick();
    }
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
        backgroundColor: _kCard,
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
  // Piezas de la pantalla
  // ------------------------------------------------------

  /// Botón de cada lista (Al salir / Al llegar) con las tareas pendientes.
  Widget _pestana({
    required bool salir,
    required IconData icono,
    required String texto,
  }) {
    final seleccionada = _salir == salir;
    final lista = salir ? _listaSalir : _listaLlegar;
    final pendientes = lista.where((t) => !t.hecha).length;

    final a = salir ? _kAmbar : _kVerde;
    final b = salir ? _kNaranja : _kAzul;

    final colorTexto = seleccionada ? _kOscuro : Colors.white70;

    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _salir = salir),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 250),
          padding: const EdgeInsets.symmetric(vertical: 13),
          decoration: BoxDecoration(
            gradient: seleccionada ? LinearGradient(colors: [a, b]) : null,
            color: seleccionada ? null : _kCard,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: seleccionada ? Colors.transparent : Colors.white12,
            ),
            boxShadow: seleccionada
                ? [
                    BoxShadow(
                      color: a.withValues(alpha: 0.35),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ]
                : null,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icono, size: 20, color: colorTexto),
              const SizedBox(width: 8),
              Text(
                texto,
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  color: colorTexto,
                ),
              ),
              if (pendientes > 0) ...[
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 7,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: seleccionada
                        ? _kOscuro.withValues(alpha: 0.25)
                        : Colors.white12,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    '$pendientes',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: colorTexto,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  /// Cabecera con el anillo de progreso.
  Widget _cabecera({
    required int hechas,
    required int total,
    required Color acento,
    required Color acento2,
  }) {
    final tt = Theme.of(context).textTheme;
    final completa = total > 0 && hechas == total;

    final colorA = completa ? _kVerde : acento;
    final colorB = completa ? _kAzul : acento2;

    final titulo = completa
        ? '¡Todo listo!'
        : (_salir ? '¡A rodar!' : '¡Llegamos!');

    final subtitulo = completa
        ? (_salir ? 'Buen viaje.' : 'A disfrutar del sitio.')
        : (_salir
            ? 'Repasa todo antes de arrancar.'
            : 'Deja todo a punto en el sitio.');

    return AnimatedContainer(
      duration: const Duration(milliseconds: 400),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            colorA.withValues(alpha: 0.38),
            colorB.withValues(alpha: 0.12),
          ],
        ),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: colorA.withValues(alpha: 0.55)),
      ),
      child: Column(
        children: [
          Row(
            children: [
              SizedBox(
                width: 88,
                height: 88,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    SizedBox.expand(
                      child: TweenAnimationBuilder<double>(
                        tween: Tween<double>(
                          begin: 0,
                          end: total > 0 ? hechas / total : 0,
                        ),
                        duration: const Duration(milliseconds: 500),
                        curve: Curves.easeOutCubic,
                        builder: (context, v, _) => CircularProgressIndicator(
                          value: v,
                          strokeWidth: 9,
                          strokeCap: StrokeCap.round,
                          backgroundColor: Colors.white12,
                          color: colorA,
                        ),
                      ),
                    ),
                    Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          '$hechas/$total',
                          style: tt.titleLarge?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        Text(
                          'hechas',
                          style: tt.labelSmall?.copyWith(
                            color: Colors.white70,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      titulo,
                      style: tt.headlineSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(subtitulo, style: tt.bodyMedium),
                  ],
                ),
              ),
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 350),
                transitionBuilder: (child, anim) =>
                    ScaleTransition(scale: anim, child: child),
                child: Icon(
                  completa
                      ? Icons.celebration
                      : (_salir ? Icons.directions_car : Icons.holiday_village),
                  key: ValueKey('$completa$_salir'),
                  size: 44,
                  color: colorA,
                ),
              ),
            ],
          ),
          if (hechas > 0) ...[
            const SizedBox(height: 10),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                onPressed: _desmarcarTodo,
                icon: const Icon(Icons.refresh, size: 18),
                label: const Text('Empezar de nuevo'),
                style: TextButton.styleFrom(foregroundColor: Colors.white),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _casilla(bool hecha, Color acento) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      width: 28,
      height: 28,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: hecha ? acento : Colors.transparent,
        border: Border.all(
          color: hecha ? acento : Colors.white38,
          width: 2,
        ),
      ),
      child: hecha
          ? const Icon(Icons.check, size: 18, color: _kOscuro)
          : null,
    );
  }

  Widget _tarea(int i, List<_Tarea> lista, Color acento) {
    final tt = Theme.of(context).textTheme;
    final t = lista[i];

    return Dismissible(
      key: ObjectKey(t),
      direction: DismissDirection.endToStart,
      background: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.only(right: 22),
        alignment: Alignment.centerRight,
        decoration: BoxDecoration(
          color: Colors.red.shade700,
          borderRadius: BorderRadius.circular(18),
        ),
        child: const Icon(Icons.delete, color: Colors.white),
      ),
      onDismissed: (_) => _borrar(i),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        margin: const EdgeInsets.only(bottom: 10),
        decoration: BoxDecoration(
          color: t.hecha ? acento.withValues(alpha: 0.10) : _kCard,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: t.hecha ? acento.withValues(alpha: 0.5) : Colors.white10,
          ),
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(18),
            onTap: () => _alternar(i, !t.hecha),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 10, 2, 10),
              child: Row(
                children: [
                  _casilla(t.hecha, acento),
                  const SizedBox(width: 12),
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: acento.withValues(alpha: t.hecha ? 0.08 : 0.16),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      _iconoPara(t.texto),
                      size: 22,
                      color: acento.withValues(alpha: t.hecha ? 0.5 : 1),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      t.texto,
                      style: tt.bodyLarge?.copyWith(
                        fontWeight: FontWeight.w600,
                        decoration:
                            t.hecha ? TextDecoration.lineThrough : null,
                        color: t.hecha ? Colors.white38 : null,
                      ),
                    ),
                  ),
                  PopupMenuButton<String>(
                    tooltip: 'Editar o borrar',
                    icon: const Icon(Icons.more_vert, color: Colors.white54),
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
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  // ------------------------------------------------------
  // Pantalla
  // ------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;

    final lista = _lista;
    final total = lista.length;
    final hechas = lista.where((t) => t.hecha).length;

    final acento = _salir ? _kAmbar : _kVerde;
    final acento2 = _salir ? _kNaranja : _kAzul;

    return Scaffold(
      appBar: AppBar(
        backgroundColor: _kCard,
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: acento.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(Icons.fact_check, color: acento, size: 24),
            ),
            const SizedBox(width: 12),
            const Text(
              'Checklist',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
          ],
        ),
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
        backgroundColor: acento,
        foregroundColor: _kOscuro,
        icon: const Icon(Icons.add),
        label: const Text(
          'Nueva tarea',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
        children: [
          Row(
            children: [
              _pestana(
                salir: true,
                icono: Icons.directions_car,
                texto: 'Al salir',
              ),
              const SizedBox(width: 10),
              _pestana(
                salir: false,
                icono: Icons.local_parking,
                texto: 'Al llegar',
              ),
            ],
          ),

          const SizedBox(height: 16),

          _cabecera(
            hechas: hechas,
            total: total,
            acento: acento,
            acento2: acento2,
          ),

          const SizedBox(height: 16),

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

          for (var i = 0; i < lista.length; i++) _tarea(i, lista, acento),

          const SizedBox(height: 4),

          Text(
            'Toca una tarea para marcarla. Con los tres puntos puedes '
            'editarla o borrarla (también deslizándola hacia la '
            'izquierda). Tus cambios se guardan solos.',
            style: tt.bodySmall,
          ),
        ],
      ),
    );
  }
}
