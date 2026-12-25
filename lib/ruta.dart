import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

import 'cabecera.dart';
import 'idiomas.dart';
import 'premium.dart';

// Textos: español, English, Deutsch, Français, Italiano
const Map<String, List<String>> _tx = {
  'lugares': ['Mis sitios', 'My places', 'Meine Orte', 'Mes lieux', 'I miei luoghi'],
  'titulo': ['Lugares', 'Places', 'Orte', 'Lieux', 'Luoghi'],
  'mi_ruta': ['Planifica tu ruta', 'Plan your route', 'Route planen', 'Planifiez votre trajet', 'Pianifica il percorso'],
  'ruta': ['Mi ruta', 'My route', 'Meine Route', 'Mon itinéraire', 'Il mio percorso'],
  'ayuda': [
    'Marca los sitios que quieres visitar y calcula el mejor orden.',
    'Tick the places you want to visit and calculate the best order.',
    'Markiere die Orte, die du besuchen willst, und berechne die beste Reihenfolge.',
    'Cochez les lieux à visiter et calculez le meilleur ordre.',
    'Seleziona i luoghi da visitare e calcola l\'ordine migliore.',
  ],
  'desde_aqui': [
    'Salir desde mi ubicación',
    'Start from my location',
    'Von meinem Standort starten',
    'Partir de ma position',
    'Parti dalla mia posizione',
  ],
  'volver': [
    'Volver al punto de salida',
    'Return to the start',
    'Zum Start zurückkehren',
    'Revenir au départ',
    'Torna alla partenza',
  ],
  'ciudad': [
    'Ciudad del viaje (ej.: A Coruña)',
    'Trip city (e.g. A Coruña)',
    'Reiseziel (z. B. A Coruña)',
    'Ville du voyage (ex. A Coruña)',
    'Città del viaggio (es. A Coruña)',
  ],
  'no_encontrado': [
    'No encontrados: {0}. Cambia el nombre o revisa la ciudad.',
    'Not found: {0}. Rename them or check the city.',
    'Nicht gefunden: {0}. Umbenennen oder Stadt prüfen.',
    'Introuvables : {0}. Renommez-les ou vérifiez la ville.',
    'Non trovati: {0}. Rinominali o controlla la città.',
  ],
  'sin_red': [
    'No se ha podido buscar. Revisa la conexión a internet.',
    'Search failed. Check your internet connection.',
    'Suche fehlgeschlagen. Prüfe die Internetverbindung.',
    'Recherche impossible. Vérifiez la connexion internet.',
    'Ricerca non riuscita. Controlla la connessione.',
  ],
  'aviso_osm': [
    'Los nombres y la ciudad se envían a OpenStreetMap para localizarlos. Datos © colaboradores de OpenStreetMap.',
    'Names and city are sent to OpenStreetMap to locate them. Data © OpenStreetMap contributors.',
    'Namen und Stadt werden zur Suche an OpenStreetMap gesendet. Daten © OpenStreetMap-Mitwirkende.',
    'Les noms et la ville sont envoyés à OpenStreetMap pour les localiser. Données © contributeurs OpenStreetMap.',
    'Nomi e città vengono inviati a OpenStreetMap per trovarli. Dati © contributori di OpenStreetMap.',
  ],
  'calcular': ['Calcular ruta', 'Calculate route', 'Route berechnen', 'Calculer', 'Calcola percorso'],
  'minimo': [
    'Marca al menos 2 sitios.',
    'Tick at least 2 places.',
    'Markiere mindestens 2 Orte.',
    'Cochez au moins 2 lieux.',
    'Seleziona almeno 2 luoghi.',
  ],
  'sin_gps': [
    'No se ha podido obtener tu ubicación. Revisa el GPS y los permisos.',
    'Your location could not be obtained. Check GPS and permissions.',
    'Standort nicht verfügbar. Prüfe GPS und Berechtigungen.',
    'Position indisponible. Vérifiez le GPS et les autorisations.',
    'Posizione non disponibile. Controlla GPS e permessi.',
  ],
  'total': [
    'Total aproximado: {0} km en línea recta',
    'Approx. total: {0} km in a straight line',
    'Ca. {0} km Luftlinie',
    'Environ {0} km à vol d\'oiseau',
    'Circa {0} km in linea d\'aria',
  ],
  'abrir': [
    'Abrir en Google Maps',
    'Open in Google Maps',
    'In Google Maps öffnen',
    'Ouvrir dans Google Maps',
    'Apri in Google Maps',
  ],
  'tramo': ['Tramo {0}', 'Leg {0}', 'Abschnitt {0}', 'Étape {0}', 'Tratta {0}'],
  'no_maps': [
    'No se ha podido abrir Google Maps.',
    'Google Maps could not be opened.',
    'Google Maps konnte nicht geöffnet werden.',
    'Impossible d\'ouvrir Google Maps.',
    'Impossibile aprire Google Maps.',
  ],
  'vacio': [
    'Guarda primero algunos lugares.',
    'Save some places first.',
    'Speichere zuerst einige Orte.',
    'Enregistrez d\'abord quelques lieux.',
    'Salva prima alcuni luoghi.',
  ],
};

/// Envuelve la pantalla de Lugares y añade la pestaña Ruta.
class LugaresConRuta extends StatelessWidget {
  const LugaresConRuta({super.key, required this.lugares});

  final Widget lugares;

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: CamperAppBar(
          icono: Icons.place,
          titulo: tr(_tx, 'titulo'),
          color: const Color(0xFF38BDF8),
          bottom: TabBar(
            indicatorColor: const Color(0xFFFBBF24),
            labelColor: const Color(0xFFFBBF24),
            tabs: [
              Tab(icon: const Icon(Icons.place), text: tr(_tx, 'lugares')),
              Tab(icon: const Icon(Icons.route), text: tr(_tx, 'ruta')),
            ],
          ),
        ),
        body: TabBarView(children: [lugares, const _RutaTab()]),
      ),
    );
  }
}

class _Punto {
  const _Punto(this.nombre, this.lat, this.lon, {this.direccion, this.buscable = true});

  final String nombre;
  final String? direccion;
  final bool buscable;
  final double? lat;
  final double? lon;

  bool get ok => lat != null && lon != null;
  String get coords => '${lat!.toStringAsFixed(6)},${lon!.toStringAsFixed(6)}';
}

/// Busca un sitio por su nombre en OpenStreetMap.
/// Devuelve [lat, lon, dirección] o null si no existe.
Future<List<dynamic>?> _buscar(String texto) async {
  final cliente = HttpClient()
    ..connectionTimeout = const Duration(seconds: 10)
    ..userAgent = 'CamperPro (app Android para autocaravanas)';
  try {
    final uri = Uri.https('nominatim.openstreetmap.org', '/search', {
      'q': texto,
      'format': 'json',
      'limit': '1',
    });
    final peticion = await cliente.getUrl(uri);
    final resp = await peticion.close().timeout(const Duration(seconds: 15));
    if (resp.statusCode != 200) throw const HttpException('error');
    final l = jsonDecode(await resp.transform(utf8.decoder).join()) as List;
    if (l.isEmpty) return null;
    final j = l.first as Map;
    return [
      double.parse('${j['lat']}'),
      double.parse('${j['lon']}'),
      '${j['display_name']}',
    ];
  } finally {
    cliente.close();
  }
}

/// Distancia en línea recta, en metros.
double _dist(_Punto a, _Punto b) =>
    Geolocator.distanceBetween(a.lat!, a.lon!, b.lat!, b.lon!);

double _largo(List<_Punto> r, _Punto? inicio, bool volver) {
  var total = 0.0;
  var ant = inicio ?? r.first;
  for (final p in r) {
    total += _dist(ant, p);
    ant = p;
  }
  if (volver) total += _dist(ant, inicio ?? r.first);
  return total;
}

/// Busca el orden más corto.
List<_Punto> _ordenar(List<_Punto> puntos, _Punto? inicio, bool volver) {
  var mejor = List<_Punto>.of(puntos);
  var mejorD = _largo(mejor, inicio, volver);

  // Hasta 9 sitios: prueba todos los órdenes posibles.
  if (puntos.length <= 9) {
    void probar(List<_Punto> hecho, List<_Punto> faltan) {
      if (faltan.isEmpty) {
        final d = _largo(hecho, inicio, volver);
        if (d < mejorD) {
          mejorD = d;
          mejor = List.of(hecho);
        }
        return;
      }
      for (var i = 0; i < faltan.length; i++) {
        final resto = List.of(faltan);
        final p = resto.removeAt(i);
        probar([...hecho, p], resto);
      }
    }

    probar([], puntos);
    return mejor;
  }

  // Con más sitios: mejora el orden invirtiendo trozos.
  var cambia = true;
  while (cambia) {
    cambia = false;
    for (var i = 0; i < mejor.length - 1; i++) {
      for (var j = i + 1; j < mejor.length; j++) {
        final r = List.of(mejor)
          ..setRange(i, j + 1, mejor.sublist(i, j + 1).reversed);
        final d = _largo(r, inicio, volver);
        if (d < mejorD - 1) {
          mejor = r;
          mejorD = d;
          cambia = true;
        }
      }
    }
  }
  return mejor;
}

class _RutaTab extends StatefulWidget {
  const _RutaTab();

  @override
  State<_RutaTab> createState() => _RutaTabState();
}

class _RutaTabState extends State<_RutaTab> {
  List<_Punto> _puntos = [];
  final Set<_Punto> _marcados = {};
  List<_Punto> _ruta = [];
  _Punto? _inicio;
  bool _desdeAqui = true;
  bool _volver = false;
  bool _calculando = false;
  final _ciudad = TextEditingController();
  List<String> _fallos = [];

  @override
  void dispose() {
    _ciudad.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    _cargar();
  }

  Future<void> _cargar() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final l = jsonDecode(prefs.getString('lugares_v1') ?? '[]') as List;
      _ciudad.text = prefs.getString('ruta_ciudad') ?? '';
      final out = <_Punto>[];
      for (final j in l) {
        if (j is! Map) continue;
        var n = '${j['n']}';
        final generico =
            n == 'Lugar de aparcamiento' || n == 'Lugar de Google Maps';
        if (generico) {
          n = '$n ${out.length + 1}';
        }
        final la = j['la'];
        final lo = j['lo'];
        out.add(_Punto(
          n,
          la is num ? la.toDouble() : null,
          lo is num ? lo.toDouble() : null,
          buscable: !generico,
        ));
      }
      if (mounted) setState(() => _puntos = out);
    } catch (_) {}
  }

  void _aviso(String t) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(t)));
  }

  void _cambiar(VoidCallback fn) {
    setState(() {
      fn();
      _ruta = [];
      _fallos = [];
    });
  }

  Future<_Punto?> _miPosicion() async {
    try {
      var permiso = await Geolocator.checkPermission();
      if (permiso == LocationPermission.denied) {
        permiso = await Geolocator.requestPermission();
      }
      final pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 25),
        ),
      );
      return _Punto('', pos.latitude, pos.longitude);
    } catch (_) {
      return null;
    }
  }

  Future<void> _calcular() async {
    if (!PremiumService.instance.isPremium) {
      requirePremium(context);
      return;
    }
    if (_marcados.length < 2) {
      _aviso(tr(_tx, 'minimo'));
      return;
    }

    setState(() => _calculando = true);

    final inicio = _desdeAqui ? await _miPosicion() : null;

    if (!mounted) return;

    if (_desdeAqui && inicio == null) {
      setState(() => _calculando = false);
      _aviso(tr(_tx, 'sin_gps'));
      return;
    }

    final elegidos = <_Punto>[];
    final fallos = <String>[];

    try {
      final prefs = await SharedPreferences.getInstance();
      final ciudad = _ciudad.text.trim();
      await prefs.setString('ruta_ciudad', ciudad);
      // Lo ya buscado se recuerda en el móvil.
      final memoria =
          jsonDecode(prefs.getString('ruta_geo') ?? '{}') as Map;

      for (final p in _puntos.where(_marcados.contains).toList()) {
        if (p.ok) {
          elegidos.add(p);
          continue;
        }
        final texto = ciudad.isEmpty ? p.nombre : '${p.nombre}, $ciudad';
        var r = memoria[texto] as List?;
        if (r == null) {
          // OpenStreetMap pide como máximo una búsqueda por segundo.
          await Future.delayed(const Duration(milliseconds: 1100));
          r = await _buscar(texto);
          if (r != null) memoria[texto] = r;
        }
        if (r == null) {
          fallos.add(p.nombre);
        } else {
          elegidos.add(_Punto(
            p.nombre,
            (r[0] as num).toDouble(),
            (r[1] as num).toDouble(),
            direccion: '${r[2]}',
          ));
        }
      }
      await prefs.setString('ruta_geo', jsonEncode(memoria));
    } catch (_) {
      if (!mounted) return;
      setState(() => _calculando = false);
      _aviso(tr(_tx, 'sin_red'));
      return;
    }

    if (!mounted) return;

    setState(() {
      _fallos = fallos;
      _inicio = inicio;
      _ruta = elegidos.isEmpty ? [] : _ordenar(elegidos, inicio, _volver);
      _calculando = false;
    });
  }

  /// Google Maps admite 10 puntos por enlace: se divide en tramos.
  List<List<_Punto>> get _tramos {
    final todos = [
      ..._ruta,
      if (_volver) _inicio ?? _ruta.first,
    ];
    // Sin GPS, el primer sitio es el origen.
    var i = _inicio == null ? 1 : 0;
    final out = <List<_Punto>>[];
    while (i < todos.length) {
      final fin = i + 10 < todos.length ? i + 10 : todos.length;
      out.add(todos.sublist(i, fin));
      i = fin;
    }
    return out;
  }

  Future<void> _abrir(int n) async {
    final tramos = _tramos;
    final t = tramos[n];
    final _Punto? origen = n > 0
        ? tramos[n - 1].last
        : (_inicio == null ? _ruta.first : null);

    final uri = Uri.https('www.google.com', '/maps/dir/', {
      'api': '1',
      if (origen != null) 'origin': origen.coords,
      'destination': t.last.coords,
      if (t.length > 1)
        'waypoints': t.sublist(0, t.length - 1).map((p) => p.coords).join('|'),
      'travelmode': 'driving',
    });

    try {
      final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!ok) _aviso(tr(_tx, 'no_maps'));
    } catch (_) {
      _aviso(tr(_tx, 'no_maps'));
    }
  }

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;

    if (_puntos.isEmpty) {
      return Center(child: Text(tr(_tx, 'vacio')));
    }

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _Cabecera(
          icono: Icons.route,
          titulo: tr(_tx, 'mi_ruta'),
          texto: tr(_tx, 'ayuda'),
        ),
        const SizedBox(height: 8),
        SwitchListTile(
          title: Text(tr(_tx, 'desde_aqui')),
          value: _desdeAqui,
          onChanged: (v) => _cambiar(() => _desdeAqui = v),
        ),
        SwitchListTile(
          title: Text(tr(_tx, 'volver')),
          value: _volver,
          onChanged: (v) => _cambiar(() => _volver = v),
        ),
        TextField(
          controller: _ciudad,
          textCapitalization: TextCapitalization.words,
          onChanged: (_) => _cambiar(() {}),
          decoration: InputDecoration(
            labelText: tr(_tx, 'ciudad'),
            prefixIcon: const Icon(Icons.location_city),
            filled: true,
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
          ),
        ),
        const SizedBox(height: 12),
        for (final p in _puntos)
          Card(
            color: _marcados.contains(p)
                ? const Color(0xFF38BDF8).withValues(alpha: 0.18)
                : const Color(0xFF1E293B),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
              side: BorderSide(
                color: _marcados.contains(p)
                    ? const Color(0xFF38BDF8)
                    : Colors.white12,
              ),
            ),
            child: CheckboxListTile(
              secondary: const Icon(Icons.place, color: Color(0xFFFBBF24)),
              title: Text(p.nombre),
              value: _marcados.contains(p),
              onChanged: p.ok || p.buscable
                  ? (v) => _cambiar(
                        () =>
                            v == true ? _marcados.add(p) : _marcados.remove(p),
                      )
                  : null,
            ),
          ),
        const SizedBox(height: 8),
        FilledButton.icon(
          onPressed: _calculando ? null : _calcular,
          icon: const Icon(Icons.route),
          label: Text(tr(_tx, 'calcular')),
        ),
        const SizedBox(height: 8),
        Text(tr(_tx, 'aviso_osm'), style: tt.bodySmall),
        if (_fallos.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Text(tr(_tx, 'no_encontrado', [_fallos.join(', ')])),
          ),
        if (_ruta.isNotEmpty) ...[
          const SizedBox(height: 16),
          for (var i = 0; i < _ruta.length; i++)
            _Parada(
              numero: i + 1,
              ultima: i == _ruta.length - 1,
              nombre: _ruta[i].nombre,
              direccion: _ruta[i].direccion,
            ),
          Text(
            tr(_tx, 'total', [
              (_largo(_ruta, _inicio, _volver) / 1000).round(),
            ]),
            style: tt.titleSmall,
          ),
          const SizedBox(height: 12),
          for (var n = 0; n < _tramos.length; n++)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: FilledButton.icon(
                onPressed: () => _abrir(n),
                icon: const Icon(Icons.map),
                label: Text(
                  _tramos.length == 1
                      ? tr(_tx, 'abrir')
                      : '${tr(_tx, 'abrir')} · ${tr(_tx, 'tramo', [n + 1])}',
                ),
              ),
            ),
        ],
        const SizedBox(height: 24),
      ],
    );
  }
}

class _Cabecera extends StatelessWidget {
  const _Cabecera({
    required this.icono,
    required this.titulo,
    required this.texto,
  });

  final IconData icono;
  final String titulo;
  final String texto;

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            const Color(0xFF38BDF8).withValues(alpha: 0.38),
            const Color(0xFF4ADE80).withValues(alpha: 0.12),
          ],
        ),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: const Color(0xFF38BDF8).withValues(alpha: 0.55),
        ),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 28,
            backgroundColor: const Color(0xFFFBBF24),
            child: Icon(icono, size: 30, color: const Color(0xFF0F172A)),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  titulo,
                  style: tt.titleMedium?.copyWith(fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 4),
                Text(texto, style: tt.bodySmall),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Una parada del recorrido, unida a la siguiente por una línea.
class _Parada extends StatelessWidget {
  const _Parada({
    required this.numero,
    required this.ultima,
    required this.nombre,
    this.direccion,
  });

  final int numero;
  final bool ultima;
  final String nombre;
  final String? direccion;

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final color = ultima ? const Color(0xFF4ADE80) : const Color(0xFFFBBF24);
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Column(
            children: [
              CircleAvatar(
                radius: 17,
                backgroundColor: color,
                child: Text(
                  '$numero',
                  style: const TextStyle(
                    color: Color(0xFF0F172A),
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              if (!ultima)
                Expanded(
                  child: Container(width: 3, color: const Color(0xFF38BDF8)),
                ),
            ],
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Container(
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFF1E293B),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: color.withValues(alpha: 0.4)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    nombre,
                    style: tt.titleSmall?.copyWith(fontWeight: FontWeight.w700),
                  ),
                  if (direccion != null)
                    Text(
                      direccion!,
                      style: tt.bodySmall,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
