import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:geolocator/geolocator.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

import 'idiomas.dart';
import 'premium.dart';
import 'ruta.dart';

/// LUGARES CAMPERPRO
/// Guarda sitios para volver a ellos con Google Maps:
///  - la ubicación GPS de donde has aparcado,
///  - enlaces de Google Maps (por ejemplo, un parking que has visto),
///  - direcciones escritas o coordenadas.
/// Los lugares se guardan en el móvil (la ruta busca nombres en OpenStreetMap).
///
/// GRATIS:  hasta [kFreeMaxPlaces] lugares (definido en premium.dart).
/// PREMIUM: todos los que quieras.

/// Máximo de lugares en la versión gratis.
const int _kMaxGratis = kFreeMaxPlaces;

// ---------------------------------------------------------------------------
// Textos en cinco idiomas: español, English, Deutsch, Français, Italiano
// ---------------------------------------------------------------------------
const Map<String, List<String>> _tx = {
  'titulo': ['Lugares', 'Places', 'Orte', 'Lieux', 'Luoghi'],
  'lugar_aparc': [
    'Lugar de aparcamiento',
    'Parking spot',
    'Parkplatz',
    'Lieu de stationnement',
    'Luogo di parcheggio',
  ],
  'lugar_maps': [
    'Lugar de Google Maps',
    'Google Maps place',
    'Ort aus Google Maps',
    'Lieu Google Maps',
    'Luogo di Google Maps',
  ],
  'limite_gratis': [
    'Límite de la versión gratis alcanzado ({0}). Borra alguno o pásate a Premium.',
    'Free version limit reached ({0}). Delete one or go Premium.',
    'Limit der kostenlosen Version erreicht ({0}). Lösche einen Ort oder hole dir Premium.',
    'Limite de la version gratuite atteinte ({0}). Supprimez un lieu ou passez à Premium.',
    'Limite della versione gratuita raggiunto ({0}). Elimina un luogo o passa a Premium.',
  ],
  'premium': ['Premium', 'Premium', 'Premium', 'Premium', 'Premium'],
  'gps_off': [
    'Activa la ubicación (GPS) del móvil para guardar el lugar.',
    'Turn on your phone location (GPS) to save the place.',
    'Aktiviere den Standort (GPS) deines Handys, um den Ort zu speichern.',
    "Activez la localisation (GPS) du téléphone pour enregistrer le lieu.",
    'Attiva la posizione (GPS) del telefono per salvare il luogo.',
  ],
  'ajustes': ['Ajustes', 'Settings', 'Einstellungen', 'Réglages', 'Impostazioni'],
  'sin_permiso': [
    'Sin permiso de ubicación no se puede guardar el lugar.',
    'The place cannot be saved without location permission.',
    'Ohne Standortberechtigung kann der Ort nicht gespeichert werden.',
    "Sans autorisation de localisation, le lieu ne peut pas être enregistré.",
    'Senza il permesso di posizione non è possibile salvare il luogo.',
  ],
  'permiso_bloq': [
    'El permiso de ubicación está bloqueado. Puedes activarlo en los ajustes de la app.',
    'Location permission is blocked. You can enable it in the app settings.',
    'Die Standortberechtigung ist gesperrt. Du kannst sie in den App-Einstellungen aktivieren.',
    "L'autorisation de localisation est bloquée. Vous pouvez l'activer dans les réglages de l'appli.",
    "Il permesso di posizione è bloccato. Puoi attivarlo nelle impostazioni dell'app.",
  ],
  'guardado': ['Lugar guardado.', 'Place saved.', 'Ort gespeichert.', 'Lieu enregistré.', 'Luogo salvato.'],
  'sin_posicion': [
    'No se ha podido obtener la posición. Prueba al aire libre y vuelve a intentarlo.',
    'The position could not be obtained. Try outdoors and try again.',
    'Die Position konnte nicht ermittelt werden. Versuche es im Freien erneut.',
    'Impossible d’obtenir la position. Essayez en extérieur et réessayez.',
    'Impossibile ottenere la posizione. Prova all\'aperto e riprova.',
  ],
  'sin_ubicacion': [
    'No se ha podido obtener la ubicación.',
    'The location could not be obtained.',
    'Der Standort konnte nicht ermittelt werden.',
    'Impossible d’obtenir la localisation.',
    'Impossibile ottenere la posizione.',
  ],
  'dlg_titulo': [
    'Añadir enlace o dirección',
    'Add link or address',
    'Link oder Adresse hinzufügen',
    'Ajouter un lien ou une adresse',
    'Aggiungi link o indirizzo',
  ],
  'dlg_ayuda': [
    'En Google Maps pulsa Compartir → Copiar enlace y pégalo aquí. También vale una dirección o unas coordenadas.',
    'In Google Maps tap Share → Copy link and paste it here. An address or coordinates also work.',
    'Tippe in Google Maps auf Teilen → Link kopieren und füge ihn hier ein. Eine Adresse oder Koordinaten gehen auch.',
    'Dans Google Maps, appuyez sur Partager → Copier le lien et collez-le ici. Une adresse ou des coordonnées fonctionnent aussi.',
    'In Google Maps tocca Condividi → Copia link e incollalo qui. Vanno bene anche un indirizzo o delle coordinate.',
  ],
  'dlg_campo': [
    'Enlace, dirección o coordenadas',
    'Link, address or coordinates',
    'Link, Adresse oder Koordinaten',
    'Lien, adresse ou coordonnées',
    'Link, indirizzo o coordinate',
  ],
  'pegar': ['Pegar', 'Paste', 'Einfügen', 'Coller', 'Incolla'],
  'nombre_opc': [
    'Nombre (opcional)',
    'Name (optional)',
    'Name (optional)',
    'Nom (facultatif)',
    'Nome (facoltativo)',
  ],
  'cancelar': ['Cancelar', 'Cancel', 'Abbrechen', 'Annuler', 'Annulla'],
  'anadir': ['Añadir', 'Add', 'Hinzufügen', 'Ajouter', 'Aggiungi'],
  'pega_algo': [
    'Pega un enlace, una dirección o unas coordenadas.',
    'Paste a link, an address or coordinates.',
    'Füge einen Link, eine Adresse oder Koordinaten ein.',
    'Collez un lien, une adresse ou des coordonnées.',
    'Incolla un link, un indirizzo o delle coordinate.',
  ],
  'anadido': ['Lugar añadido.', 'Place added.', 'Ort hinzugefügt.', 'Lieu ajouté.', 'Luogo aggiunto.'],
  'no_abrir': [
    'No se puede abrir este lugar.',
    'This place cannot be opened.',
    'Dieser Ort kann nicht geöffnet werden.',
    'Ce lieu ne peut pas être ouvert.',
    'Impossibile aprire questo luogo.',
  ],
  'no_maps': [
    'No se ha podido abrir Google Maps.',
    'Google Maps could not be opened.',
    'Google Maps konnte nicht geöffnet werden.',
    "Impossible d'ouvrir Google Maps.",
    'Impossibile aprire Google Maps.',
  ],
  'coords_copiadas': [
    'Coordenadas copiadas.',
    'Coordinates copied.',
    'Koordinaten kopiert.',
    'Coordonnées copiées.',
    'Coordinate copiate.',
  ],
  'enlace_copiado': ['Enlace copiado.', 'Link copied.', 'Link kopiert.', 'Lien copié.', 'Link copiato.'],
  'nombre_lugar': ['Nombre del lugar', 'Place name', 'Name des Ortes', 'Nom du lieu', 'Nome del luogo'],
  'ej_nombre': [
    'Por ejemplo: Parking del centro',
    'For example: Town centre car park',
    'Zum Beispiel: Parkhaus im Zentrum',
    'Par exemple : Parking du centre',
    'Ad esempio: Parcheggio del centro',
  ],
  'guardar': ['Guardar', 'Save', 'Speichern', 'Enregistrer', 'Salva'],
  'borrado': [
    'Lugar borrado: {0}',
    'Place deleted: {0}',
    'Ort gelöscht: {0}',
    'Lieu supprimé : {0}',
    'Luogo eliminato: {0}',
  ],
  'deshacer': ['Deshacer', 'Undo', 'Rückgängig', 'Annuler', 'Annulla'],
  'enlace_maps': [
    'Enlace de Google Maps',
    'Google Maps link',
    'Google-Maps-Link',
    'Lien Google Maps',
    'Link di Google Maps',
  ],
  'cambiar_nombre': ['Cambiar nombre', 'Rename', 'Umbenennen', 'Renommer', 'Rinomina'],
  'copiar_coords': [
    'Copiar coordenadas',
    'Copy coordinates',
    'Koordinaten kopieren',
    'Copier les coordonnées',
    'Copia coordinate',
  ],
  'copiar_enlace': ['Copiar enlace', 'Copy link', 'Link kopieren', 'Copier le lien', 'Copia link'],
  'copiar_dir': ['Copiar dirección', 'Copy address', 'Adresse kopieren', "Copier l'adresse", 'Copia indirizzo'],
  'borrar': ['Borrar', 'Delete', 'Löschen', 'Supprimer', 'Elimina'],
  'abrir_maps': [
    'Abrir en Google Maps',
    'Open in Google Maps',
    'In Google Maps öffnen',
    'Ouvrir dans Google Maps',
    'Apri in Google Maps',
  ],
  'abre_maps': [
    'Se abre en Google Maps; desde ahí pulsa «Cómo llegar».',
    'Opens in Google Maps; from there tap "Directions".',
    'Öffnet sich in Google Maps; tippe dort auf „Route“.',
    'S\'ouvre dans Google Maps ; appuyez ensuite sur « Itinéraire ».',
    'Si apre in Google Maps; da lì tocca "Indicazioni".',
  ],
  'como_llegar': ['Cómo llegar', 'Directions', 'Route', 'Itinéraire', 'Indicazioni'],
  'ver_mapa': ['Ver mapa', 'View map', 'Karte', 'Voir la carte', 'Vedi mappa'],
  'guardar_sitio': ['Guardar un sitio', 'Save a place', 'Ort speichern', 'Enregistrer un lieu', 'Salva un luogo'],
  'intro': [
    'Guarda con el GPS donde has aparcado, o añade el enlace de un parking que hayas visto en Google Maps. Después pulsa «Cómo llegar» para ir hasta allí.',
    'Save with GPS where you parked, or add the link of a car park you saw in Google Maps. Then tap "Directions" to get there.',
    'Speichere per GPS, wo du geparkt hast, oder füge den Link eines Parkplatzes aus Google Maps hinzu. Tippe dann auf „Route“, um dorthin zu gelangen.',
    'Enregistrez avec le GPS où vous vous êtes garé, ou ajoutez le lien d\'un parking vu dans Google Maps. Appuyez ensuite sur « Itinéraire » pour vous y rendre.',
    'Salva con il GPS dove hai parcheggiato, oppure aggiungi il link di un parcheggio visto in Google Maps. Poi tocca "Indicazioni" per raggiungerlo.',
  ],
  'buscando_gps': [
    'Buscando señal GPS…',
    'Searching for GPS signal…',
    'Suche GPS-Signal…',
    'Recherche du signal GPS…',
    'Ricerca del segnale GPS…',
  ],
  'guardar_aqui': [
    'Guardar mi ubicación aquí',
    'Save my location here',
    'Meinen Standort hier speichern',
    'Enregistrer ma position ici',
    'Salva la mia posizione qui',
  ],
  'anadir_enlace': [
    'Añadir enlace o dirección',
    'Add link or address',
    'Link oder Adresse hinzufügen',
    'Ajouter un lien ou une adresse',
    'Aggiungi link o indirizzo',
  ],
  'banda_gratis': [
    'Lugares guardados: {1}/{0}. Con Premium guardas todos los que quieras.',
    'Saved places: {1}/{0}. Premium saves as many as you like.',
    'Gespeicherte Orte: {1}/{0}. Premium speichert beliebig viele.',
    'Lieux enregistrés : {1}/{0}. Premium en enregistre autant que vous voulez.',
    'Luoghi salvati: {1}/{0}. Premium ne salva quanti vuoi.',
  ],
  'ninguno': [
    'Todavía no has guardado ningún lugar.',
    "You haven't saved any places yet.",
    'Du hast noch keinen Ort gespeichert.',
    "Vous n'avez encore enregistré aucun lieu.",
    'Non hai ancora salvato nessun luogo.',
  ],
  'privacidad': [
    'Tus lugares se guardan en tu móvil. Al calcular una ruta, los nombres se buscan en OpenStreetMap.',
    'Your places are saved on your phone. When calculating a route, names are searched on OpenStreetMap.',
    'Deine Orte werden auf dem Handy gespeichert. Für Routen werden die Namen bei OpenStreetMap gesucht.',
    'Vos lieux restent sur votre téléphone. Pour un itinéraire, les noms sont recherchés sur OpenStreetMap.',
    'I luoghi restano sul telefono. Per il percorso, i nomi vengono cercati su OpenStreetMap.',
  ],
};

/// Nombres por defecto que se guardan en español y se muestran traducidos.
const String _nombreInicial = 'Lugar de aparcamiento';
const String _nombreMaps = 'Lugar de Google Maps';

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

  /// Nombre para mostrar: los nombres por defecto se traducen.
  String get titulo {
    if (nombre == _nombreInicial) return tr(_tx, 'lugar_aparc');
    if (nombre == _nombreMaps) return tr(_tx, 'lugar_maps');
    return nombre;
  }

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
        tr(_tx, 'limite_gratis', [_kMaxGratis]),
        accion: tr(_tx, 'premium'),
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
          tr(_tx, 'gps_off'),
          accion: tr(_tx, 'ajustes'),
          alPulsar: () => Geolocator.openLocationSettings(),
        );
        return;
      }

      var permiso = await Geolocator.checkPermission();

      if (permiso == LocationPermission.denied) {
        permiso = await Geolocator.requestPermission();
      }

      if (permiso == LocationPermission.denied) {
        _aviso(tr(_tx, 'sin_permiso'));
        return;
      }

      if (permiso == LocationPermission.deniedForever) {
        _aviso(
          tr(_tx, 'permiso_bloq'),
          accion: tr(_tx, 'ajustes'),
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

      _aviso(tr(_tx, 'guardado'));
    } on TimeoutException {
      _aviso(tr(_tx, 'sin_posicion'));
    } catch (_) {
      _aviso(tr(_tx, 'sin_ubicacion'));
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
        title: Text(tr(_tx, 'dlg_titulo')),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                tr(_tx, 'dlg_ayuda'),
                style: Theme.of(ctx).textTheme.bodySmall,
              ),
              const SizedBox(height: 12),
              TextField(
                controller: cTexto,
                minLines: 1,
                maxLines: 4,
                decoration: InputDecoration(
                  labelText: tr(_tx, 'dlg_campo'),
                  suffixIcon: IconButton(
                    tooltip: tr(_tx, 'pegar'),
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
                decoration: InputDecoration(
                  labelText: tr(_tx, 'nombre_opc'),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(tr(_tx, 'cancelar')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(
              ctx,
              _DatosEnlace(cTexto.text, cNombre.text),
            ),
            child: Text(tr(_tx, 'anadir')),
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
      _aviso(tr(_tx, 'pega_algo'));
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
      nombre = sugerido.isNotEmpty ? sugerido : _nombreMaps;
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

    _aviso(tr(_tx, 'anadido'));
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
      _aviso(tr(_tx, 'no_abrir'));
      return;
    }

    try {
      final ok = await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );

      if (!ok) _aviso(tr(_tx, 'no_maps'));
    } catch (_) {
      _aviso(tr(_tx, 'no_maps'));
    }
  }

  Future<void> _copiar(String texto, String aviso) async {
    await Clipboard.setData(ClipboardData(text: texto));
    _aviso(aviso);
  }

  Future<void> _renombrar(_Lugar l) async {
    final c = TextEditingController(text: l.titulo);

    final nombre = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(tr(_tx, 'nombre_lugar')),
        content: TextField(
          controller: c,
          autofocus: true,
          textCapitalization: TextCapitalization.sentences,
          decoration: InputDecoration(
            labelText: tr(_tx, 'ej_nombre'),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(tr(_tx, 'cancelar')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, c.text.trim()),
            child: Text(tr(_tx, 'guardar')),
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
      tr(_tx, 'borrado', [l.titulo]),
      accion: tr(_tx, 'deshacer'),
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
      detalle = tr(_tx, 'enlace_maps');
    } else {
      detalle = l.enlace ?? '';
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.fromLTRB(16, 12, 4, 14),
      decoration: BoxDecoration(
        color: const Color(0xFF1E293B),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: (l.enlace != null
                  ? const Color(0xFF38BDF8)
                  : const Color(0xFF4ADE80))
              .withValues(alpha: 0.55),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                backgroundColor: l.enlace != null
                    ? const Color(0xFF38BDF8)
                    : const Color(0xFF4ADE80),
                child: Icon(
                  l.enlace != null ? Icons.place : Icons.local_parking,
                  color: const Color(0xFF0F172A),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  l.titulo,
                  style: tt.titleSmall
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
              ),
              PopupMenuButton<String>(
                onSelected: (v) {
                  if (v == 'renombrar') _renombrar(l);
                  if (v == 'coords') {
                    _copiar(_coords(l), tr(_tx, 'coords_copiadas'));
                  }
                  if (v == 'enlace') {
                    _copiar(l.enlace!, tr(_tx, 'enlace_copiado'));
                  }
                  if (v == 'borrar') _borrar(l);
                },
                itemBuilder: (_) => [
                  PopupMenuItem(
                    value: 'renombrar',
                    child: Text(tr(_tx, 'cambiar_nombre')),
                  ),
                  if (l.tieneCoords)
                    PopupMenuItem(
                      value: 'coords',
                      child: Text(tr(_tx, 'copiar_coords')),
                    ),
                  if (l.enlace != null)
                    PopupMenuItem(
                      value: 'enlace',
                      child: Text(
                        l.esUrl
                            ? tr(_tx, 'copiar_enlace')
                            : tr(_tx, 'copiar_dir'),
                      ),
                    ),
                  PopupMenuItem(
                    value: 'borrar',
                    child: Text(tr(_tx, 'borrar')),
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
                      label: Text(tr(_tx, 'abrir_maps')),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    tr(_tx, 'abre_maps'),
                    style: tt.bodySmall,
                  ),
                ] else
                  Row(
                    children: [
                      Expanded(
                        child: FilledButton.icon(
                          onPressed: () => _abrir(l, navegar: true),
                          icon: const Icon(Icons.directions),
                          label: Text(tr(_tx, 'como_llegar')),
                        ),
                      ),
                      const SizedBox(width: 8),
                      OutlinedButton.icon(
                        onPressed: () => _abrir(l, navegar: false),
                        icon: const Icon(Icons.map_outlined),
                        label: Text(tr(_tx, 'ver_mapa')),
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
  Widget build(BuildContext context) =>
      LugaresConRuta(lugares: _paginaLugares(context));

  Widget _paginaLugares(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final premium = PremiumService.instance.isPremium;

    return Scaffold(
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  const Color(0xFFF97316).withValues(alpha: 0.35),
                  const Color(0xFF38BDF8).withValues(alpha: 0.12),
                ],
              ),
              borderRadius: BorderRadius.circular(22),
              border: Border.all(
                color: const Color(0xFFFBBF24).withValues(alpha: 0.55),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const CircleAvatar(
                      radius: 24,
                      backgroundColor: Color(0xFFFBBF24),
                      child: Icon(Icons.rv_hookup, color: Color(0xFF0F172A)),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        tr(_tx, 'guardar_sitio'),
                        style: tt.titleLarge
                            ?.copyWith(fontWeight: FontWeight.w800),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  tr(_tx, 'intro'),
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
                          ? tr(_tx, 'buscando_gps')
                          : tr(_tx, 'guardar_aqui'),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: _anadirEnlace,
                    icon: const Icon(Icons.add_link),
                    label: Text(tr(_tx, 'anadir_enlace')),
                  ),
                ),
              ],
            ),
          ),

          if (!premium)
            _BandaPremium(
              texto: tr(_tx, 'banda_gratis', [_kMaxGratis, _lugares.length]),
            ),

          const SizedBox(height: 16),

          if (_lugares.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 24),
              child: Text(
                tr(_tx, 'ninguno'),
                style: tt.bodyMedium,
                textAlign: TextAlign.center,
              ),
            ),

          for (final l in _lugares) _tarjeta(l),

          const SizedBox(height: 4),

          Text(
            tr(_tx, 'privacidad'),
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
            child: Text(tr(_tx, 'premium')),
          ),
        ],
      ),
    );
  }
}
