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
/// Guarda sitios para volver a ellos con Google Maps:
///  - la ubicación GPS de donde has aparcado,
///  - enlaces de Google Maps (por ejemplo, un parking que has visto),
///  - direcciones escritas o coordenadas.
/// Todo se guarda SOLO en el móvil.
///
/// GRATIS:  hasta [_kMaxGratis] lugares.
/// PREMIUM: todos los que quieras.

/// Máximo de lugares en la versión gratis (pon 1 para limitarlo más).
const int _kMaxGratis = 3;

class _Lugar {
  _Lugar({
    required this.nombre,
    required this.ms,
    this.lat,
    this.lon,
    this.precision,
    this.enlace,
  });

  String nombre;

  /// Fecha y hora en milisegundos desde 1970.
  final int ms;

  final double? lat;
  final double? lon;

  /// Precisión del GPS en metros (si se conoce).
  final double? precision;

  /// Enlace de mapas o dirección escrita (si se añadió así).
  final String? enlace;

  bool get tieneCoords => lat != null && lon != null;

  bool get esUrl =>
      enlace != null &&
      RegExp(r'^https?://', caseSensitive: false).hasMatch(enlace!);

  Map<String, dynamic> toJson() => {
        'n': nombre,
        't': ms,
        if (lat != null) 'la': lat,
        if (lon != null) 'lo': lon,
        if (precision != null) 'p': precision,
        if (enlace != null) 'e': enlace,
      };

  static _Lugar? fromJson(dynamic j) {
    if (j is! Map) return null;

    final n = j['n'];
    final t = j['t'];
    final la = j['la'];
    final lo = j['lo'];
    final p = j['p'];
    final e = j['e'];

    if (n is! String || t is! num) return null;

    final conCoords = la is num && lo is num;

    return _Lugar(
      nombre: n,
      ms: t.toInt(),
      lat: conCoords ? la.toDouble() : null,
      lon: conCoords ? lo.toDouble() : null,
      precision: p is num ? p.toDouble() : null,
      enlace: e is String ? e : null,
    );
  }
}

class _DatosEnlace {
  const _DatosEnlace(this.texto, this.nombre);

  final String texto;
  final String nombre;
}

final RegExp _reUrl = RegExp(r'https?://[^\s<>"]+', caseSensitive: false);

/// Busca unas coordenadas dentro de un enlace de Google Maps.
/// Devuelve [latitud, longitud] o null si no las encuentra.
List<double>? _coordsDeUrl(String url) {
  var u = url;

  try {
    u = Uri.decodeFull(url);
  } catch (_) {}

  final patrones = <RegExp>[
    RegExp(r'!3d(-?\d{1,3}\.\d+)!4d(-?\d{1,3}\.\d+)'),
    RegExp(r'@(-?\d{1,3}\.\d+),(-?\d{1,3}\.\d+)'),
    RegExp(
      r'[?&](?:q|query|ll|destination|daddr|center)='
      r'(-?\d{1,3}\.\d+),\s*(-?\d{1,3}\.\d+)',
    ),
  ];

  for (final p in patrones) {
    final m = p.firstMatch(u);
    if (m == null) continue;

    final la = double.tryParse(m.group(1)!);
    final lo = double.tryParse(m.group(2)!);

    if (la == null || lo == null) continue;
    if (la.abs() > 90 || lo.abs() > 180) continue;

    return [la, lo];
  }

  return null;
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
      '${l.lat!.toStringAsFixed(5)}, ${l.lon!.toStringAsFixed(5)}';

  /// Comprueba el límite de la versión gratis.
  bool _puedeAnadir() {
    final premium = PremiumService.instance.isPremium;

    if (!premium && _lugares.length >= _kMaxGratis) {
      _aviso(
        'La versión gratis guarda hasta $_kMaxGratis lugares. '
        'Borra alguno o pásate a Premium.',
        accion: 'Premium',
        alPulsar: () {
          requirePremium(context);
        },
      );
      return false;
    }

    return true;
  }

  // ------------------------------------------------------
  // Guardar la ubicación actual (GPS)
  // ------------------------------------------------------

  Future<void> _guardarAqui() async {
    if (_buscando) return;
    if (!_puedeAnadir()) return;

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

      final nuevo = _Lugar(
        nombre: _nombreInicial,
        ms: DateTime.now().millisecondsSinceEpoch,
        lat: pos.latitude,
        lon: pos.longitude,
        precision: pos.accuracy,
      );

      _cambiar(() => _lugares.insert(0, nuevo));

      _aviso('Lugar guardado.');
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
  // Añadir un enlace, una dirección o unas coordenadas
  // ------------------------------------------------------

  Future<_DatosEnlace?> _pedirEnlace() {
    final cTexto = TextEditingController();
    final cNombre = TextEditingController();

    return showDialog<_DatosEnlace>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Añadir enlace o dirección'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'En Google Maps pulsa Compartir → Copiar enlace y '
                'pégalo aquí. También vale una dirección o unas '
                'coordenadas.',
                style: Theme.of(ctx).textTheme.bodySmall,
              ),
              const SizedBox(height: 12),
              TextField(
                controller: cTexto,
                minLines: 1,
                maxLines: 4,
                decoration: InputDecoration(
                  labelText: 'Enlace, dirección o coordenadas',
                  suffixIcon: IconButton(
                    tooltip: 'Pegar',
                    icon: const Icon(Icons.content_paste),
                    onPressed: () async {
                      final d = await Clipboard.getData(
                        Clipboard.kTextPlain,
                      );
                      final t = d?.text;
                      if (t != null && t.isNotEmpty) cTexto.text = t;
                    },
                  ),
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: cNombre,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(
                  labelText: 'Nombre (opcional)',
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(
              ctx,
              _DatosEnlace(cTexto.text, cNombre.text),
            ),
            child: const Text('Añadir'),
          ),
        ],
      ),
    );
  }

  Future<void> _anadirEnlace() async {
    if (!_puedeAnadir()) return;

    final datos = await _pedirEnlace();
    if (datos == null) return;

    final texto = datos.texto.trim();

    if (texto.isEmpty) {
      _aviso('Pega un enlace, una dirección o unas coordenadas.');
      return;
    }

    String? enlace;
    double? lat;
    double? lon;
    var sugerido = '';

    // 1) ¿Son solo unas coordenadas? Ejemplo: 41.38512, 2.17340
    final mc = RegExp(
      r'^\s*(-?\d{1,3}(?:\.\d+)?)\s*[,;\s]\s*(-?\d{1,3}(?:\.\d+)?)\s*$',
    ).firstMatch(texto);

    if (mc != null) {
      final la = double.tryParse(mc.group(1)!);
      final lo = double.tryParse(mc.group(2)!);

      if (la != null && lo != null && la.abs() <= 90 && lo.abs() <= 180) {
        lat = la;
        lon = lo;
      }
    }

    // 2) ¿Hay un enlace dentro del texto?
    if (lat == null) {
      final m = _reUrl.firstMatch(texto);

      if (m != null) {
        final bruto = m.group(0)!;

        enlace = bruto.replaceAll(RegExp(r'[).,;]+$'), '');

        sugerido = texto.replaceFirst(bruto, '').trim().split('\n').first.trim();

        final c = _coordsDeUrl(enlace);

        if (c != null) {
          lat = c[0];
          lon = c[1];
        }
      } else {
        // 3) Una dirección escrita.
        enlace = texto;
        sugerido = texto.split('\n').first.trim();
      }
    }

    var nombre = datos.nombre.trim();

    if (nombre.isEmpty) {
      nombre = sugerido.isNotEmpty ? sugerido : 'Lugar de Google Maps';
    }

    if (nombre.length > 60) nombre = '${nombre.substring(0, 60)}…';

    final nuevo = _Lugar(
      nombre: nombre,
      ms: DateTime.now().millisecondsSinceEpoch,
      lat: lat,
      lon: lon,
      enlace: enlace,
    );

    _cambiar(() => _lugares.insert(0, nuevo));

    _aviso('Lugar añadido.');
  }

  // ------------------------------------------------------
  // Acciones sobre un lugar
  // ------------------------------------------------------

  Future<void> _abrir(_Lugar l, {required bool navegar}) async {
    Uri? uri;

    if (navegar && l.tieneCoords) {
      final lat = l.lat!.toStringAsFixed(6);
      final lon = l.lon!.toStringAsFixed(6);

      uri = Uri.parse(
        'https://www.google.com/maps/dir/?api=1'
        '&destination=$lat,$lon&travelmode=driving',
      );
    } else if (l.esUrl) {
      uri = Uri.tryParse(l.enlace!);
    } else if (l.tieneCoords) {
      final lat = l.lat!.toStringAsFixed(6);
      final lon = l.lon!.toStringAsFixed(6);

      uri = Uri.parse(
        'https://www.google.com/maps/search/?api=1&query=$lat,$lon',
      );
    } else if (l.enlace != null) {
      final q = Uri.encodeComponent(l.enlace!);

      uri = navegar
          ? Uri.parse(
              'https://www.google.com/maps/dir/?api=1'
              '&destination=$q&travelmode=driving',
            )
          : Uri.parse(
              'https://www.google.com/maps/search/?api=1&query=$q',
            );
    }

    if (uri == null) {
      _aviso('No se puede abrir este lugar.');
      return;
    }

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

  Future<void> _copiar(String texto, String aviso) async {
    await Clipboard.setData(ClipboardData(text: texto));
    _aviso(aviso);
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
            labelText: 'Por ejemplo: Parking del centro',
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

  Widget _tarjeta(_Lugar l) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;

    final soloEnlace = !l.tieneCoords && l.esUrl;

    String detalle;

    if (l.tieneCoords) {
      detalle = l.precision != null
          ? '${_coords(l)}  ·  ±${l.precision!.round()} m'
          : _coords(l);
    } else if (l.esUrl) {
      detalle = 'Enlace de Google Maps';
    } else {
      detalle = l.enlace ?? '';
    }

    return Container(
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
              Icon(
                l.enlace != null ? Icons.link : Icons.place,
                color: const Color(0xFFFBBF24),
              ),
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
                  if (v == 'coords') {
                    _copiar(_coords(l), 'Coordenadas copiadas.');
                  }
                  if (v == 'enlace') {
                    _copiar(l.enlace!, 'Enlace copiado.');
                  }
                  if (v == 'borrar') _borrar(l);
                },
                itemBuilder: (_) => [
                  const PopupMenuItem(
                    value: 'renombrar',
                    child: Text('Cambiar nombre'),
                  ),
                  if (l.tieneCoords)
                    const PopupMenuItem(
                      value: 'coords',
                      child: Text('Copiar coordenadas'),
                    ),
                  if (l.enlace != null)
                    PopupMenuItem(
                      value: 'enlace',
                      child: Text(
                        l.esUrl ? 'Copiar enlace' : 'Copiar dirección',
                      ),
                    ),
                  const PopupMenuItem(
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
                if (detalle.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    detalle,
                    style: tt.bodySmall,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
                const SizedBox(height: 12),
                if (soloEnlace) ...[
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: () => _abrir(l, navegar: false),
                      icon: const Icon(Icons.map),
                      label: const Text('Abrir en Google Maps'),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Se abre en Google Maps; desde ahí pulsa «Cómo llegar».',
                    style: tt.bodySmall,
                  ),
                ] else
                  Row(
                    children: [
                      Expanded(
                        child: FilledButton.icon(
                          onPressed: () => _abrir(l, navegar: true),
                          icon: const Icon(Icons.directions),
                          label: const Text('Cómo llegar'),
                        ),
                      ),
                      const SizedBox(width: 8),
                      OutlinedButton.icon(
                        onPressed: () => _abrir(l, navegar: false),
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
    );
  }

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
                  'Guardar un sitio',
                  style: tt.titleMedium
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 6),
                Text(
                  'Guarda con el GPS donde has aparcado, o añade el '
                  'enlace de un parking que hayas visto en Google Maps. '
                  'Después pulsa «Cómo llegar» para ir hasta allí.',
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
                const SizedBox(height: 8),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: _anadirEnlace,
                    icon: const Icon(Icons.add_link),
                    label: const Text('Añadir enlace o dirección'),
                  ),
                ),
              ],
            ),
          ),

          if (!premium)
            _BandaPremium(
              texto: 'La versión gratis guarda hasta $_kMaxGratis lugares '
                  '(${_lugares.length} guardados). '
                  'Premium guarda todos los que quieras.',
            ),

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

          for (final l in _lugares) _tarjeta(l),

          const SizedBox(height: 4),

          Text(
            'Las ubicaciones y enlaces se guardan solo en tu móvil y no '
            'se envían a ningún servidor. La app solo usa el GPS cuando '
            'pulsas el botón.',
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
  const _BandaPremium({required this.texto});

  final String texto;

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
              texto,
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
