import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:geolocator/geolocator.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

import 'premium.dart';

/// LUGARES CAMPER SOLAR PRO
/// Guarda las coordenadas del sitio donde aparcas y abre Google Maps
/// para volver. Las ubicaciones se guardan SOLO en el móvil.
///
/// GRATIS:  un lugar guardado (el último).
/// PREMIUM: todos los lugares que quieras, con nombre.

class _Lugar {
  _Lugar({
    required this.nombre,
    required this.lat,
    required this.lon,
    required this.ms,
    this.precision,
  });

  String nombre;
  final double lat;
  final double lon;

  /// Fecha y hora en milisegundos desde 1970.
  final int ms;

  /// Precisión del GPS en metros (si se conoce).
  final double? precision;

  Map<String, dynamic> toJson() => {
        'n': nombre,
        'la': lat,
        'lo': lon,
        't': ms,
        if (precision != null) 'p': precision,
      };

  static _Lugar? fromJson(dynamic j) {
    if (j is! Map) return null;

    final n = j['n'];
    final la = j['la'];
    final lo = j['lo'];
    final t = j['t'];
    final p = j['p'];

    if (n is! String || la is! num || lo is! num || t is! num) {
      return null;
    }

    return _Lugar(
      nombre: n,
      lat: la.toDouble(),
      lon: lo.toDouble(),
      ms: t.toInt(),
      precision: p is num ? p.toDouble() : null,
    );
  }
}

class LugaresPage extends StatefulWidget {
  const LugaresPage({super.key});

  @override
  State<LugaresPage> createState() => _LugaresPageState();
}

class _LugaresPageState extends State<LugaresPage> {
  static const String _kKey = 'lugares_v1';
  static const String _nombreInicial = 'Lugar de aparcamiento';

  List<_Lugar> _lugares = [];
  bool _buscando = false;

  void _alCambiarPremium() {
    if (mounted) setState(() {});
  }

  @override
  void initState() {
    super.initState();
    PremiumService.instance.addListener(_alCambiarPremium);
    _cargar();
  }

  @override
  void dispose() {
    PremiumService.instance.removeListener(_alCambiarPremium);
    super.dispose();
  }

  // ------------------------------------------------------
  // Guardado y carga
  // ------------------------------------------------------

  Future<void> _cargar() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_kKey);
      if (raw == null) return;

      final l = jsonDecode(raw);
      if (l is! List) return;

      final out = <_Lugar>[];

      for (final e in l) {
        final lugar = _Lugar.fromJson(e);
        if (lugar != null) out.add(lugar);
      }

      if (!mounted) return;

      setState(() => _lugares = out);
    } catch (_) {}
  }

  Future<void> _guardar() async {
    try {
      final prefs = await SharedPreferences.getInstance();

      await prefs.setString(
        _kKey,
        jsonEncode([for (final l in _lugares) l.toJson()]),
      );
    } catch (_) {}
  }

  void _cambiar(VoidCallback fn) {
    setState(fn);
    _guardar();
  }

  // ------------------------------------------------------
  // Utilidades
  // ------------------------------------------------------

  void _aviso(String texto, {String? accion, VoidCallback? alPulsar}) {
    if (!mounted) return;

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(texto),
          action: accion != null && alPulsar != null
              ? SnackBarAction(label: accion, onPressed: alPulsar)
              : null,
        ),
      );
  }

  String _fecha(int ms) {
    final d = DateTime.fromMillisecondsSinceEpoch(ms);

    String dos(int n) => n.toString().padLeft(2, '0');

    return '${dos(d.day)}/${dos(d.month)}/${d.year} '
        '${dos(d.hour)}:${dos(d.minute)}';
  }

  String _coords(_Lugar l) =>
      '${l.lat.toStringAsFixed(5)}, ${l.lon.toStringAsFixed(5)}';

  // ------------------------------------------------------
  // Guardar la ubicación actual
  // ------------------------------------------------------

  Future<void> _guardarAqui() async {
    if (_buscando) return;

    setState(() => _buscando = true);

    try {
      final servicio = await Geolocator.isLocationServiceEnabled();

      if (!servicio) {
        _aviso(
          'Activa la ubicación (GPS) del móvil para guardar el lugar.',
          accion: 'Ajustes',
          alPulsar: () => Geolocator.openLocationSettings(),
        );
        return;
      }

      var permiso = await Geolocator.checkPermission();

      if (permiso == LocationPermission.denied) {
        permiso = await Geolocator.requestPermission();
      }

      if (permiso == LocationPermission.denied) {
        _aviso(
          'Sin permiso de ubicación no se puede guardar el lugar.',
        );
        return;
      }

      if (permiso == LocationPermission.deniedForever) {
        _aviso(
          'El permiso de ubicación está bloqueado. '
          'Puedes activarlo en los ajustes de la app.',
          accion: 'Ajustes',
          alPulsar: () => Geolocator.openAppSettings(),
        );
        return;
      }

      final pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.best,
          timeLimit: Duration(seconds: 25),
        ),
      );

      if (!mounted) return;

      final premium = PremiumService.instance.isPremium;
      final habiaAnterior = _lugares.isNotEmpty;

      final nuevo = _Lugar(
        nombre: _nombreInicial,
        lat: pos.latitude,
        lon: pos.longitude,
        ms: DateTime.now().millisecondsSinceEpoch,
        precision: pos.accuracy,
      );

      _cambiar(() {
        if (premium) {
          _lugares.insert(0, nuevo);
        } else {
          // Versión gratis: un único lugar, el último.
          _lugares = [nuevo];
        }
      });

      _aviso(
        !premium && habiaAnterior
            ? 'Lugar guardado. La versión gratis guarda solo uno; '
                'se ha sustituido el anterior.'
            : 'Lugar guardado.',
      );
    } on TimeoutException {
      _aviso(
        'No se ha podido obtener la posición. '
        'Prueba al aire libre y vuelve a intentarlo.',
      );
    } catch (_) {
      _aviso('No se ha podido obtener la ubicación.');
    } finally {
      if (mounted) setState(() => _buscando = false);
    }
  }

  // ------------------------------------------------------
  // Acciones sobre un lugar
  // ------------------------------------------------------

  Future<void> _abrirMapas(_Lugar l, {required bool navegar}) async {
    final lat = l.lat.toStringAsFixed(6);
    final lon = l.lon.toStringAsFixed(6);

    final uri = navegar
        ? Uri.parse(
            'https://www.google.com/maps/dir/?api=1'
            '&destination=$lat,$lon&travelmode=driving',
          )
        : Uri.parse(
            'https://www.google.com/maps/search/?api=1&query=$lat,$lon',
          );

    try {
      final ok = await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );

      if (!ok) _aviso('No se ha podido abrir Google Maps.');
    } catch (_) {
      _aviso('No se ha podido abrir Google Maps.');
    }
  }

  Future<void> _copiar(_Lugar l) async {
    await Clipboard.setData(ClipboardData(text: _coords(l)));
    _aviso('Coordenadas copiadas.');
  }

  Future<void> _renombrar(_Lugar l) async {
    final c = TextEditingController(text: l.nombre);

    final nombre = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Nombre del lugar'),
        content: TextField(
          controller: c,
          autofocus: true,
          textCapitalization: TextCapitalization.sentences,
          decoration: const InputDecoration(
            labelText: 'Por ejemplo: Camping La Playa',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, c.text.trim()),
            child: const Text('Guardar'),
          ),
        ],
      ),
    );

    c.dispose();

    if (nombre == null || nombre.isEmpty) return;

    _cambiar(() => l.nombre = nombre);
  }

  void _borrar(_Lugar l) {
    final i = _lugares.indexOf(l);
    if (i < 0) return;

    _cambiar(() => _lugares.removeAt(i));

    _aviso(
      'Lugar borrado: ${l.nombre}',
      accion: 'Deshacer',
      alPulsar: () {
        _cambiar(
          () => _lugares.insert(math.min(i, _lugares.length), l),
        );
      },
    );
  }

  // ------------------------------------------------------
  // Pantalla
  // ------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final premium = PremiumService.instance.isPremium;

    return Scaffold(
      appBar: AppBar(title: const Text('Lugares')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: cs.surfaceContainerLow,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: cs.outlineVariant.withValues(alpha: 0.5),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Guardar sitio de aparcamiento',
                  style: tt.titleMedium
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 6),
                Text(
                  'Cuando estaciones, pulsa el botón y se guardarán las '
                  'coordenadas del GPS. Para volver, pulsa «Cómo llegar» '
                  'y se abrirá Google Maps.',
                  style: tt.bodyMedium,
                ),
                const SizedBox(height: 14),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: _buscando ? null : _guardarAqui,
                    icon: _buscando
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                            ),
                          )
                        : const Icon(Icons.add_location_alt),
                    label: Text(
                      _buscando
                          ? 'Buscando señal GPS…'
                          : 'Guardar mi ubicación aquí',
                    ),
                  ),
                ),
              ],
            ),
          ),

          if (!premium) const _BandaPremium(),

          const SizedBox(height: 16),

          if (_lugares.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 24),
              child: Text(
                'Todavía no has guardado ningún lugar.',
                style: tt.bodyMedium,
                textAlign: TextAlign.center,
              ),
            ),

          for (final l in _lugares)
            Container(
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.fromLTRB(16, 12, 4, 14),
              decoration: BoxDecoration(
                color: cs.surfaceContainerLow,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: cs.outlineVariant.withValues(alpha: 0.5),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.place, color: Color(0xFFFBBF24)),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          l.nombre,
                          style: tt.titleSmall
                              ?.copyWith(fontWeight: FontWeight.w700),
                        ),
                      ),
                      PopupMenuButton<String>(
                        onSelected: (v) {
                          if (v == 'renombrar') _renombrar(l);
                          if (v == 'copiar') _copiar(l);
                          if (v == 'borrar') _borrar(l);
                        },
                        itemBuilder: (_) => const [
                          PopupMenuItem(
                            value: 'renombrar',
                            child: Text('Cambiar nombre'),
                          ),
                          PopupMenuItem(
                            value: 'copiar',
                            child: Text('Copiar coordenadas'),
                          ),
                          PopupMenuItem(
                            value: 'borrar',
                            child: Text('Borrar'),
                          ),
                        ],
                      ),
                    ],
                  ),
                  Padding(
                    padding: const EdgeInsets.only(right: 12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(_fecha(l.ms), style: tt.bodySmall),
                        const SizedBox(height: 2),
                        Text(
                          l.precision != null
                              ? '${_coords(l)}  ·  '
                                  '±${l.precision!.round()} m'
                              : _coords(l),
                          style: tt.bodySmall,
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: FilledButton.icon(
                                onPressed: () =>
                                    _abrirMapas(l, navegar: true),
                                icon: const Icon(Icons.directions),
                                label: const Text('Cómo llegar'),
                              ),
                            ),
                            const SizedBox(width: 8),
                            OutlinedButton.icon(
                              onPressed: () =>
                                  _abrirMapas(l, navegar: false),
                              icon: const Icon(Icons.map_outlined),
                              label: const Text('Ver mapa'),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

          const SizedBox(height: 4),

          Text(
            'Las ubicaciones se guardan solo en tu móvil y no se envían '
            'a ningún servidor. La app solo usa el GPS cuando pulsas '
            'el botón.',
            style: tt.bodySmall,
          ),

          const SizedBox(height: 24),
        ],
      ),
    );
  }
}

// ======================================================
// BANDA "FUNCIÓN PREMIUM"
// ======================================================

class _BandaPremium extends StatelessWidget {
  const _BandaPremium();

  @override
  Widget build(BuildContext context) {
    const ambar = Color(0xFFFBBF24);

    return Container(
      margin: const EdgeInsets.only(top: 12),
      padding: const EdgeInsets.fromLTRB(12, 10, 10, 10),
      decoration: BoxDecoration(
        color: ambar.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: ambar.withValues(alpha: 0.5)),
      ),
      child: Row(
        children: [
          const Icon(Icons.lock_outline, color: ambar),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'La versión gratis guarda un lugar. '
              'Premium guarda todos los que quieras.',
              style: Theme.of(context)
                  .textTheme
                  .bodySmall
                  ?.copyWith(fontWeight: FontWeight.w600),
            ),
          ),
          const SizedBox(width: 8),
          FilledButton(
            style: FilledButton.styleFrom(
              visualDensity: VisualDensity.compact,
            ),
            onPressed: () {
              requirePremium(context);
            },
            child: const Text('Premium'),
          ),
        ],
      ),
    );
  }
}
