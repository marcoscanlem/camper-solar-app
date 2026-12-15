import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:sensors_plus/sensors_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'idiomas.dart';
import 'inclinometro.dart';
import 'premium.dart';

/// ORIENTACIÓN SOLAR CAMPERPRO
///
/// La autocaravana (la misma del inclinómetro) queda SIEMPRE fija en la
/// pantalla, con el frente hacia arriba. Lo que gira con la brújula es el
/// cielo: los puntos cardinales, el sol y la luna.
///  - Móvil plano: la parte superior del móvil apunta al frente.
///  - Móvil en el soporte del salpicadero: la parte trasera del móvil
///    mira al frente.
/// Alrededor aparecen los puntos cardinales, y el sol y la luna moviéndose
/// con la hora, con sus salidas y puestas.
///
/// GRATIS:  brújula, posición del sol y la luna, salida y puesta.
/// PREMIUM: recorrido del sol durante el día y consejo de sol y sombra.
///
/// El sol y la luna se calculan en el móvil con fórmulas astronómicas
/// (no necesita internet).

const double _rad = math.pi / 180;

/// Radio (cm) de la esfera donde se dibujan los puntos cardinales,
/// el sol y la luna.
const double _radioCielo = 380;

/// Ángulo (grados) desde el que se ve la autocaravana. Es FIJO: la
/// autocaravana nunca gira en la pantalla. Si la ves de lado o desde otro
/// ángulo, prueba con 90, 180 o 270 hasta que el frente quede hacia arriba.
const double _azimVista = 0;

const Color _kSol = Color(0xFFFBBF24);

// ======================================================
// TEXTOS EN CINCO IDIOMAS: español, English, Deutsch, Français, Italiano
// ======================================================

const Map<String, List<String>> _tx = {
  // 16 rumbos, en orden desde el norte, separados por espacios
  'rumbos': [
    'N NNE NE ENE E ESE SE SSE S SSO SO OSO O ONO NO NNO',
    'N NNE NE ENE E ESE SE SSE S SSW SW WSW W WNW NW NNW',
    'N NNO NO ONO O OSO SO SSO S SSW SW WSW W WNW NW NNW',
    'N NNE NE ENE E ESE SE SSE S SSO SO OSO O ONO NO NNO',
    'N NNE NE ENE E ESE SE SSE S SSO SO OSO O ONO NO NNO',
  ],
  // 8 lados desde los que llega la luz, separados por |
  'lados': [
    'por delante|por delante a la derecha|por el lado derecho|por detrás a la derecha|por detrás|por detrás a la izquierda|por el lado izquierdo|por delante a la izquierda',
    'from the front|from the front right|from the right side|from the rear right|from the rear|from the rear left|from the left side|from the front left',
    'von vorn|von vorn rechts|von der rechten Seite|von hinten rechts|von hinten|von hinten links|von der linken Seite|von vorn links',
    "par l'avant|par l'avant droit|par le côté droit|par l'arrière droit|par l'arrière|par l'arrière gauche|par le côté gauche|par l'avant gauche",
    'da davanti|da davanti a destra|dal lato destro|da dietro a destra|da dietro|da dietro a sinistra|dal lato sinistro|da davanti a sinistra',
  ],
  'f_nueva': ['Luna nueva', 'New moon', 'Neumond', 'Nouvelle lune', 'Luna nuova'],
  'f_creciente': ['Luna creciente', 'Waxing crescent', 'Zunehmende Sichel', 'Premier croissant', 'Luna crescente'],
  'f_cuarto_c': ['Cuarto creciente', 'First quarter', 'Erstes Viertel', 'Premier quartier', 'Primo quarto'],
  'f_gibosa_c': ['Luna gibosa creciente', 'Waxing gibbous', 'Zunehmender Mond', 'Lune gibbeuse croissante', 'Gibbosa crescente'],
  'f_llena': ['Luna llena', 'Full moon', 'Vollmond', 'Pleine lune', 'Luna piena'],
  'f_gibosa_m': ['Luna gibosa menguante', 'Waning gibbous', 'Abnehmender Mond', 'Lune gibbeuse décroissante', 'Gibbosa calante'],
  'f_cuarto_m': ['Cuarto menguante', 'Last quarter', 'Letztes Viertel', 'Dernier quartier', 'Ultimo quarto'],
  'f_menguante': ['Luna menguante', 'Waning crescent', 'Abnehmende Sichel', 'Dernier croissant', 'Luna calante'],
  'titulo': ['Orientación solar', 'Sun orientation', 'Sonnenausrichtung', 'Orientation solaire', 'Orientamento solare'],
  'fecha_hora': ['Fecha y hora', 'Date and time', 'Datum und Uhrzeit', 'Date et heure', 'Data e ora'],
  'ahora': ['Ahora', 'Now', 'Jetzt', 'Maintenant', 'Adesso'],
  'ver_dia': ['Ver el día completo', 'Play the whole day', 'Ganzen Tag abspielen', 'Voir la journée complète', 'Vedi tutto il giorno'],
  'pausar': ['Pausar', 'Pause', 'Pause', 'Pause', 'Pausa'],
  'ayuda_barra': [
    'Mueve la barra o pulsa el botón de reproducir para ver cómo se mueven el sol y la luna durante el día.',
    'Move the slider or tap play to see how the sun and the moon move during the day.',
    'Bewege den Regler oder tippe auf Abspielen, um Sonne und Mond im Tagesverlauf zu sehen.',
    "Déplacez le curseur ou appuyez sur lecture pour voir le soleil et la lune se déplacer pendant la journée.",
    'Sposta il cursore o tocca play per vedere come si muovono il sole e la luna durante il giorno.',
  ],
  'ubicacion': ['Ubicación', 'Location', 'Standort', 'Localisation', 'Posizione'],
  'ubic_pide': [
    'Para calcular el sol y la luna necesito saber dónde estás. La ubicación solo se usa en tu móvil.',
    'To calculate the sun and the moon I need to know where you are. The location is only used on your phone.',
    'Um Sonne und Mond zu berechnen, muss ich wissen, wo du bist. Der Standort wird nur auf deinem Handy verwendet.',
    "Pour calculer le soleil et la lune, je dois savoir où vous êtes. La position n'est utilisée que sur votre téléphone.",
    'Per calcolare il sole e la luna devo sapere dove sei. La posizione viene usata solo sul tuo telefono.',
  ],
  'buscando': ['Buscando…', 'Searching…', 'Suche…', 'Recherche…', 'Ricerca…'],
  'usar_ubic': ['Usar mi ubicación', 'Use my location', 'Meinen Standort verwenden', 'Utiliser ma position', 'Usa la mia posizione'],
  'actualizar': ['Actualizar', 'Refresh', 'Aktualisieren', 'Actualiser', 'Aggiorna'],
  'gps_off': [
    'Activa la ubicación (GPS) del móvil.',
    'Turn on your phone location (GPS).',
    'Aktiviere den Standort (GPS) deines Handys.',
    'Activez la localisation (GPS) du téléphone.',
    'Attiva la posizione (GPS) del telefono.',
  ],
  'permiso_bloq': [
    'El permiso de ubicación está bloqueado. Actívalo en los ajustes de la app.',
    'Location permission is blocked. Enable it in the app settings.',
    'Die Standortberechtigung ist gesperrt. Aktiviere sie in den App-Einstellungen.',
    "L'autorisation de localisation est bloquée. Activez-la dans les réglages de l'appli.",
    "Il permesso di posizione è bloccato. Attivalo nelle impostazioni dell'app.",
  ],
  'sin_permiso': [
    'Sin permiso de ubicación no se puede calcular el sol.',
    'The sun cannot be calculated without location permission.',
    'Ohne Standortberechtigung kann die Sonne nicht berechnet werden.',
    "Sans autorisation de localisation, le soleil ne peut pas être calculé.",
    'Senza il permesso di posizione non è possibile calcolare il sole.',
  ],
  'sin_posicion': [
    'No se ha podido obtener la posición. Prueba al aire libre.',
    'The position could not be obtained. Try outdoors.',
    'Die Position konnte nicht ermittelt werden. Versuche es im Freien.',
    'Impossible d’obtenir la position. Essayez en extérieur.',
    "Impossibile ottenere la posizione. Prova all'aperto.",
  ],
  'sin_ubic': [
    'No se ha podido obtener la ubicación.',
    'The location could not be obtained.',
    'Der Standort konnte nicht ermittelt werden.',
    'Impossible d’obtenir la localisation.',
    'Impossibile ottenere la posizione.',
  ],
  'brujula': ['Brújula', 'Compass', 'Kompass', 'Boussole', 'Bussola'],
  'rumbo_van': [
    'Rumbo de la autocaravana: {0}° {1}',
    'Motorhome heading: {0}° {1}',
    'Kurs des Wohnmobils: {0}° {1}',
    'Cap du camping-car : {0}° {1}',
    'Direzione del camper: {0}° {1}',
  ],
  'brujula_ayuda': [
    'Con el móvil en el soporte del salpicadero, la parte trasera del móvil mira al frente. Si lo dejas plano, la parte superior del móvil apunta al frente.',
    'With the phone in the dashboard holder, the back of the phone faces forward. If you lay it flat, the top of the phone points forward.',
    'Mit dem Handy in der Armaturenbrett-Halterung zeigt die Rückseite des Handys nach vorn. Liegt es flach, zeigt die Oberseite nach vorn.',
    "Avec le téléphone sur le support du tableau de bord, l'arrière du téléphone regarde vers l'avant. Posé à plat, le haut du téléphone pointe vers l'avant.",
    'Con il telefono nel supporto del cruscotto, il retro del telefono guarda in avanti. Se lo appoggi in piano, la parte superiore punta in avanti.',
  ],
  'sin_brujula': [
    'Este móvil no tiene brújula o no responde. Ajusta el rumbo a mano.',
    'This phone has no compass or it is not responding. Set the heading by hand.',
    'Dieses Handy hat keinen Kompass oder er reagiert nicht. Stelle den Kurs von Hand ein.',
    "Ce téléphone n'a pas de boussole ou elle ne répond pas. Réglez le cap à la main.",
    'Questo telefono non ha la bussola o non risponde. Imposta la direzione a mano.',
  ],
  'bloquear': ['Bloquear orientación', 'Lock heading', 'Ausrichtung sperren', "Verrouiller l'orientation", 'Blocca orientamento'],
  'bloquear_sub': [
    'Fija el rumbo para poder sacar el móvil del soporte.',
    'Fixes the heading so you can take the phone out of the holder.',
    'Fixiert den Kurs, damit du das Handy aus der Halterung nehmen kannst.',
    'Fixe le cap pour pouvoir retirer le téléphone du support.',
    'Fissa la direzione per poter togliere il telefono dal supporto.',
  ],
  'rumbo_n': ['Rumbo: {0}°', 'Heading: {0}°', 'Kurs: {0}°', 'Cap : {0}°', 'Direzione: {0}°'],
  'correccion': [
    'Corrección de brújula: {0}°',
    'Compass correction: {0}°',
    'Kompasskorrektur: {0}°',
    'Correction de la boussole : {0}°',
    'Correzione bussola: {0}°',
  ],
  'correccion_ayuda': [
    'Los metales del vehículo pueden alterar la brújula. Si no coincide con la realidad, corrígela aquí o mueve el móvil dibujando un ocho en el aire para calibrarla.',
    'The metal of the vehicle can affect the compass. If it does not match reality, correct it here or move the phone in a figure of eight in the air to calibrate it.',
    'Das Metall des Fahrzeugs kann den Kompass stören. Stimmt er nicht, korrigiere ihn hier oder bewege das Handy in einer Acht in der Luft, um ihn zu kalibrieren.',
    "Le métal du véhicule peut perturber la boussole. Si elle ne correspond pas à la réalité, corrigez-la ici ou dessinez un huit dans l'air avec le téléphone pour la calibrer.",
    "I metalli del veicolo possono alterare la bussola. Se non corrisponde alla realtà, correggila qui o muovi il telefono disegnando un otto nell'aria per calibrarla.",
  ],
  'sol': ['Sol', 'Sun', 'Sonne', 'Soleil', 'Sole'],
  'sol_pide': [
    'Indica tu ubicación para ver cuándo sale y se pone el sol.',
    'Set your location to see when the sun rises and sets.',
    'Gib deinen Standort an, um Sonnenaufgang und -untergang zu sehen.',
    'Indiquez votre position pour voir quand le soleil se lève et se couche.',
    'Indica la tua posizione per vedere quando sorge e tramonta il sole.',
  ],
  'sol_ahora': [
    'A esta hora está a {0}° de altura hacia el {1} ({2}°). Te da {3}.',
    'At this time it is {0}° high towards {1} ({2}°). It shines on you {3}.',
    'Um diese Uhrzeit steht sie {0}° hoch in Richtung {1} ({2}°). Sie scheint {3}.',
    "À cette heure, il est à {0}° de hauteur vers le {1} ({2}°). Il vous éclaire {3}.",
    "A quest'ora è a {0}° di altezza verso {1} ({2}°). Ti illumina {3}.",
  ],
  'sol_bajo': [
    'A esta hora el sol está bajo el horizonte.',
    'At this time the sun is below the horizon.',
    'Um diese Uhrzeit steht die Sonne unter dem Horizont.',
    "À cette heure, le soleil est sous l'horizon.",
    "A quest'ora il sole è sotto l'orizzonte.",
  ],
  'sol_sale': [
    'Sale a las {0} por el {1} ({2}°). Al amanecer te da {3}.',
    'Rises at {0} in the {1} ({2}°). At dawn it shines on you {3}.',
    'Geht um {0} im {1} auf ({2}°). Bei Sonnenaufgang scheint sie {3}.',
    "Se lève à {0} au {1} ({2}°). À l'aube, il vous éclaire {3}.",
    "Sorge alle {0} a {1} ({2}°). All'alba ti illumina {3}.",
  ],
  'sol_no_pone': [
    'Este día el sol no llega a ponerse.',
    'On this day the sun does not set.',
    'An diesem Tag geht die Sonne nicht unter.',
    'Ce jour-là, le soleil ne se couche pas.',
    'In questo giorno il sole non tramonta.',
  ],
  'sol_no_sale': [
    'Este día el sol no llega a salir.',
    'On this day the sun does not rise.',
    'An diesem Tag geht die Sonne nicht auf.',
    'Ce jour-là, le soleil ne se lève pas.',
    'In questo giorno il sole non sorge.',
  ],
  'sol_max': [
    'Punto más alto a las {0}: {1}° hacia el {2}. A mediodía te da {3}.',
    'Highest point at {0}: {1}° towards {2}. At midday it shines on you {3}.',
    'Höchster Punkt um {0}: {1}° in Richtung {2}. Mittags scheint sie {3}.',
    'Point le plus haut à {0} : {1}° vers le {2}. À midi, il vous éclaire {3}.',
    'Punto più alto alle {0}: {1}° verso {2}. A mezzogiorno ti illumina {3}.',
  ],
  'sol_pone': [
    'Se pone a las {0} por el {1} ({2}°). Al atardecer te da {3}.',
    'Sets at {0} in the {1} ({2}°). At sunset it shines on you {3}.',
    'Geht um {0} im {1} unter ({2}°). Bei Sonnenuntergang scheint sie {3}.',
    'Se couche à {0} au {1} ({2}°). Au coucher du soleil, il vous éclaire {3}.',
    'Tramonta alle {0} a {1} ({2}°). Al tramonto ti illumina {3}.',
  ],
  'sombra': [
    'El lado contrario al sol es el que tendrá sombra.',
    'The side opposite the sun is the one that will be in shade.',
    'Die der Sonne abgewandte Seite liegt im Schatten.',
    "Le côté opposé au soleil sera à l'ombre.",
    "Il lato opposto al sole sarà all'ombra.",
  ],
  'premium': ['Premium', 'Premium', 'Premium', 'Premium', 'Premium'],
  'banda_sol': [
    'Con Premium ves el recorrido del sol durante el día y recibes consejo de orientación para buscar sol o sombra.',
    'With Premium you see the sun path through the day and get orientation tips to find sun or shade.',
    'Mit Premium siehst du den Sonnenverlauf über den Tag und erhältst Tipps zur Ausrichtung für Sonne oder Schatten.',
    "Avec Premium, vous voyez la trajectoire du soleil dans la journée et recevez des conseils d'orientation pour chercher le soleil ou l'ombre.",
    'Con Premium vedi il percorso del sole durante il giorno e ricevi consigli di orientamento per cercare sole o ombra.',
  ],
  'consejo_t': [
    'Consejo de sol y sombra',
    'Sun and shade tips',
    'Tipps für Sonne und Schatten',
    'Conseils soleil et ombre',
    'Consigli per sole e ombra',
  ],
  'consejo_sol': [
    'Para tener sol en el lado derecho (puerta y toldo) al mediodía, aparca con el frente hacia el {0} ({1}°).',
    'To get sun on the right side (door and awning) at midday, park with the front facing {0} ({1}°).',
    'Für Sonne auf der rechten Seite (Tür und Markise) zur Mittagszeit parke mit der Front nach {0} ({1}°).',
    "Pour avoir du soleil du côté droit (porte et store) à midi, stationnez l'avant vers le {0} ({1}°).",
    'Per avere il sole sul lato destro (porta e veranda) a mezzogiorno, parcheggia con il frontale verso {0} ({1}°).',
  ],
  'consejo_sombra': [
    'Para tener a la sombra el lado derecho (puerta y toldo) al mediodía, aparca con el frente hacia el {0} ({1}°). El sol te dará por el lado izquierdo.',
    'To keep the right side (door and awning) in shade at midday, park with the front facing {0} ({1}°). The sun will hit the left side.',
    'Damit die rechte Seite (Tür und Markise) mittags im Schatten liegt, parke mit der Front nach {0} ({1}°). Die Sonne scheint dann von der linken Seite.',
    "Pour garder le côté droit (porte et store) à l'ombre à midi, stationnez l'avant vers le {0} ({1}°). Le soleil vous éclairera par le côté gauche.",
    "Per tenere all'ombra il lato destro (porta e veranda) a mezzogiorno, parcheggia con il frontale verso {0} ({1}°). Il sole ti illuminerà dal lato sinistro.",
  ],
  'consejo_actual': [
    'Con tu rumbo actual, el sol de mediodía te da {0}.',
    'With your current heading, the midday sun shines on you {0}.',
    'Mit deinem aktuellen Kurs scheint die Mittagssonne {0}.',
    'Avec votre cap actuel, le soleil de midi vous éclaire {0}.',
    'Con la tua direzione attuale, il sole di mezzogiorno ti illumina {0}.',
  ],
  'consejo_sin_sol': [
    'Este día el sol no llega a salir sobre el horizonte: no hay consejo de orientación.',
    'On this day the sun does not rise above the horizon: there are no orientation tips.',
    'An diesem Tag geht die Sonne nicht über den Horizont: es gibt keine Ausrichtungstipps.',
    "Ce jour-là, le soleil ne se lève pas au-dessus de l'horizon : pas de conseil d'orientation.",
    "In questo giorno il sole non sorge sopra l'orizzonte: nessun consiglio di orientamento.",
  ],
  'luna': ['Luna', 'Moon', 'Mond', 'Lune', 'Luna'],
  'luna_pide': [
    'Indica tu ubicación para ver la luna.',
    'Set your location to see the moon.',
    'Gib deinen Standort an, um den Mond zu sehen.',
    'Indiquez votre position pour voir la lune.',
    'Indica la tua posizione per vedere la luna.',
  ],
  'luna_ilum': [
    '{0} · {1} % iluminada.',
    '{0} · {1} % illuminated.',
    '{0} · {1} % beleuchtet.',
    '{0} · {1} % éclairée.',
    '{0} · {1} % illuminata.',
  ],
  'luna_ahora': [
    'A esta hora está a {0}° hacia el {1} ({2}°). La ves {3}.',
    'At this time it is {0}° up towards {1} ({2}°). You see it {3}.',
    'Um diese Uhrzeit steht er {0}° hoch in Richtung {1} ({2}°). Du siehst ihn {3}.',
    "À cette heure, elle est à {0}° vers le {1} ({2}°). Vous la voyez {3}.",
    "A quest'ora è a {0}° verso {1} ({2}°). La vedi {3}.",
  ],
  'luna_bajo': [
    'A esta hora está bajo el horizonte.',
    'At this time it is below the horizon.',
    'Um diese Uhrzeit steht er unter dem Horizont.',
    "À cette heure, elle est sous l'horizon.",
    "A quest'ora è sotto l'orizzonte.",
  ],
  'luna_sale': ['Sale a las {0}', 'Rises at {0}', 'Geht um {0} auf', 'Se lève à {0}', 'Sorge alle {0}'],
  'luna_no_sale': ['Este día no sale', 'Does not rise this day', 'Geht an diesem Tag nicht auf', 'Ne se lève pas ce jour-là', 'Non sorge in questo giorno'],
  'luna_pone': ['Se pone a las {0}', 'Sets at {0}', 'Geht um {0} unter', 'Se couche à {0}', 'Tramonta alle {0}'],
  'luna_no_pone': ['Este día no se pone', 'Does not set this day', 'Geht an diesem Tag nicht unter', 'Ne se couche pas ce jour-là', 'Non tramonta in questo giorno'],
};

// ======================================================
// ASTRONOMÍA
// ======================================================

class _Pos {
  const _Pos(this.rumbo, this.alt);

  /// Grados desde el norte, en sentido horario (0 = N, 90 = E).
  final double rumbo;

  /// Grados sobre el horizonte.
  final double alt;
}

class _CoordEcuatorial {
  const _CoordEcuatorial(this.ra, this.dec, [this.dist = 0]);

  final double ra;
  final double dec;
  final double dist;
}

class _FaseLuna {
  const _FaseLuna(this.fraccion, this.fase);

  /// Parte iluminada (0 a 1).
  final double fraccion;

  /// 0 = nueva, 0.25 = cuarto creciente, 0.5 = llena, 0.75 = cuarto menguante.
  final double fase;
}

class _Evento {
  const _Evento(this.hora, this.rumbo);

  final DateTime hora;
  final double rumbo;
}

class _Dia {
  const _Dia({
    required this.sale,
    required this.pone,
    required this.lunaSale,
    required this.lunaPone,
    required this.altMax,
    required this.horaMax,
    required this.rumboMax,
    required this.trayectoria,
  });

  final _Evento? sale;
  final _Evento? pone;
  final _Evento? lunaSale;
  final _Evento? lunaPone;
  final double altMax;
  final DateTime? horaMax;
  final double rumboMax;

  /// Puntos del recorrido del sol por encima del horizonte (cada 15 min).
  final List<_Pos> trayectoria;
}

class _Astro {
  static const double _oblicuidad = _rad * 23.4397;

  static double _dias(DateTime t) =>
      t.toUtc().millisecondsSinceEpoch / 86400000.0 -
      0.5 +
      2440588 -
      2451545;

  static double _ra(double l, double b) => math.atan2(
        math.sin(l) * math.cos(_oblicuidad) -
            math.tan(b) * math.sin(_oblicuidad),
        math.cos(l),
      );

  static double _dec(double l, double b) => math.asin(
        math.sin(b) * math.cos(_oblicuidad) +
            math.cos(b) * math.sin(_oblicuidad) * math.sin(l),
      );

  static double _sidereo(double d, double lw) =>
      _rad * (280.16 + 360.9856235 * d) - lw;

  static double _refraccion(double h) {
    final hh = h < 0 ? 0.0 : h;

    return 0.0002967 / math.tan(hh + 0.00312536 / (hh + 0.08901179));
  }

  static _CoordEcuatorial _coordSol(double d) {
    final m = _rad * (357.5291 + 0.98560028 * d);

    final c = _rad *
        (1.9148 * math.sin(m) +
            0.02 * math.sin(2 * m) +
            0.0003 * math.sin(3 * m));

    final l = m + c + _rad * 102.9372 + math.pi;

    return _CoordEcuatorial(_ra(l, 0), _dec(l, 0));
  }

  static _CoordEcuatorial _coordLuna(double d) {
    final l = _rad * (218.316 + 13.176396 * d);
    final m = _rad * (134.963 + 13.064993 * d);
    final f = _rad * (93.272 + 13.229350 * d);

    final lon = l + _rad * 6.289 * math.sin(m);
    final lat = _rad * 5.128 * math.sin(f);
    final dist = 385001 - 20905 * math.cos(m);

    return _CoordEcuatorial(_ra(lon, lat), _dec(lon, lat), dist);
  }

  static _Pos _horizontal(
    double d,
    double lat,
    double lon,
    _CoordEcuatorial c, {
    required bool refraccion,
  }) {
    final lw = -_rad * lon;
    final phi = _rad * lat;
    final h = _sidereo(d, lw) - c.ra;

    // Azimut medido desde el sur hacia el oeste.
    final az = math.atan2(
      math.sin(h),
      math.cos(h) * math.sin(phi) - math.tan(c.dec) * math.cos(phi),
    );

    var alt = math.asin(
      math.sin(phi) * math.sin(c.dec) +
          math.cos(phi) * math.cos(c.dec) * math.cos(h),
    );

    if (refraccion) alt += _refraccion(alt);

    return _Pos((az / _rad + 180) % 360, alt / _rad);
  }

  static _Pos sol(DateTime t, double lat, double lon) {
    final d = _dias(t);

    return _horizontal(d, lat, lon, _coordSol(d), refraccion: false);
  }

  static _Pos luna(DateTime t, double lat, double lon) {
    final d = _dias(t);

    return _horizontal(d, lat, lon, _coordLuna(d), refraccion: true);
  }

  static _FaseLuna faseLuna(DateTime t) {
    final d = _dias(t);
    final s = _coordSol(d);
    final m = _coordLuna(d);

    const distSol = 149598000.0;

    final cosPhi = (math.sin(s.dec) * math.sin(m.dec) +
            math.cos(s.dec) * math.cos(m.dec) * math.cos(s.ra - m.ra))
        .clamp(-1.0, 1.0)
        .toDouble();

    final phi = math.acos(cosPhi);

    final inc = math.atan2(
      distSol * math.sin(phi),
      m.dist - distSol * math.cos(phi),
    );

    final angulo = math.atan2(
      math.cos(s.dec) * math.sin(s.ra - m.ra),
      math.sin(s.dec) * math.cos(m.dec) -
          math.cos(s.dec) * math.sin(m.dec) * math.cos(s.ra - m.ra),
    );

    final fraccion = (1 + math.cos(inc)) / 2;
    final fase = 0.5 + 0.5 * inc * (angulo < 0 ? -1 : 1) / math.pi;

    return _FaseLuna(fraccion, fase);
  }

  /// Calcula salidas y puestas del sol y de la luna en un día local.
  static _Dia dia(DateTime inicio, DateTime fin, double lat, double lon) {
    const paso = 5; // minutos entre muestras

    final total = fin.difference(inicio).inMinutes;

    _Evento? sale;
    _Evento? pone;
    _Evento? lunaSale;
    _Evento? lunaPone;

    double? vsPrev;
    double? vlPrev;
    DateTime? tPrev;

    var altMax = -90.0;
    DateTime? horaMax;
    var rumboMax = 180.0;

    final trayectoria = <_Pos>[];

    _Evento cruce(
      DateTime desde,
      double vPrev,
      double vAhora,
      _Pos Function(DateTime) pos,
    ) {
      final f = (-vPrev) / (vAhora - vPrev);
      final seg = (f * paso * 60).round();
      final th = desde.add(Duration(seconds: seg));

      return _Evento(th, pos(th).rumbo);
    }

    for (var i = 0; i <= total; i += paso) {
      final t = inicio.add(Duration(minutes: i));
      final s = sol(t, lat, lon);
      final l = luna(t, lat, lon);

      // El sol sale o se pone cuando su centro está a -0,833°.
      // La luna, con la refracción ya incluida, a +0,133°.
      final vs = s.alt + 0.833;
      final vl = l.alt - 0.133;

      if (s.alt > altMax) {
        altMax = s.alt;
        horaMax = t;
        rumboMax = s.rumbo;
      }

      if (i % 15 == 0 && s.alt > 0) trayectoria.add(s);

      if (tPrev != null && vsPrev != null && vlPrev != null) {
        if (vsPrev < 0 && vs >= 0 && sale == null) {
          sale = cruce(tPrev, vsPrev, vs, (x) => sol(x, lat, lon));
        }

        if (vsPrev >= 0 && vs < 0 && pone == null) {
          pone = cruce(tPrev, vsPrev, vs, (x) => sol(x, lat, lon));
        }

        if (vlPrev < 0 && vl >= 0 && lunaSale == null) {
          lunaSale = cruce(tPrev, vlPrev, vl, (x) => luna(x, lat, lon));
        }

        if (vlPrev >= 0 && vl < 0 && lunaPone == null) {
          lunaPone = cruce(tPrev, vlPrev, vl, (x) => luna(x, lat, lon));
        }
      }

      vsPrev = vs;
      vlPrev = vl;
      tPrev = t;
    }

    return _Dia(
      sale: sale,
      pone: pone,
      lunaSale: lunaSale,
      lunaPone: lunaPone,
      altMax: altMax,
      horaMax: horaMax,
      rumboMax: rumboMax,
      trayectoria: trayectoria,
    );
  }
}

// ======================================================
// UTILIDADES DE TEXTO
// ======================================================

String _dos(int n) => n.toString().padLeft(2, '0');

String _hhmm(DateTime t) => '${_dos(t.hour)}:${_dos(t.minute)}';

String _fechaTxt(DateTime d) => '${_dos(d.day)}/${_dos(d.month)}/${d.year}';

/// Los 16 nombres de rumbo del idioma actual, desde el norte.
List<String> _rumbos() => tr(_tx, 'rumbos').split(' ');

String _nombreRumbo(double grados) {
  final n = _rumbos();

  final i = (((grados % 360) + 11.25) / 22.5).floor() % 16;

  return n[i];
}

/// Por qué parte de la autocaravana llega el sol (o la luna).
String _lado(double rumboCuerpo, double rumboVan) {
  final t = tr(_tx, 'lados').split('|');

  final d = (rumboCuerpo - rumboVan + 360) % 360;
  final i = ((d + 22.5) / 45).floor() % 8;

  return t[i];
}

String _nombreFase(double fase) {
  if (fase < 0.03 || fase > 0.97) return tr(_tx, 'f_nueva');
  if (fase < 0.22) return tr(_tx, 'f_creciente');
  if (fase < 0.28) return tr(_tx, 'f_cuarto_c');
  if (fase < 0.47) return tr(_tx, 'f_gibosa_c');
  if (fase < 0.53) return tr(_tx, 'f_llena');
  if (fase < 0.72) return tr(_tx, 'f_gibosa_m');
  if (fase < 0.78) return tr(_tx, 'f_cuarto_m');

  return tr(_tx, 'f_menguante');
}

/// Colores del cielo según la altura del sol.
List<Color> _cielo(double? alt) {
  const dia = <Color>[Color(0xFF0F172A), Color(0xFF1E293B)];

  if (alt == null) return dia;

  const paradas = <double>[-18, -6, 0, 8, 25];

  const arriba = <Color>[
    Color(0xFF0A0F1E),
    Color(0xFF1D2150),
    Color(0xFF2B3A70),
    Color(0xFF2A63A8),
    Color(0xFF1E5AA8),
  ];

  const abajo = <Color>[
    Color(0xFF141B30),
    Color(0xFF6B3F6B),
    Color(0xFFE58A47),
    Color(0xFF7FA9DC),
    Color(0xFF6FA3D8),
  ];

  if (alt <= paradas.first) return [arriba.first, abajo.first];
  if (alt >= paradas.last) return [arriba.last, abajo.last];

  for (var i = 0; i < paradas.length - 1; i++) {
    if (alt <= paradas[i + 1]) {
      final f = (alt - paradas[i]) / (paradas[i + 1] - paradas[i]);

      return [
        Color.lerp(arriba[i], arriba[i + 1], f)!,
        Color.lerp(abajo[i], abajo[i + 1], f)!,
      ];
    }
  }

  return [arriba.last, abajo.last];
}

// ======================================================
// DIBUJO SOBRE LA ESCENA 3D
// ======================================================

/// Punto de la esfera del cielo (rumbo y altura en grados) en pantalla.
/// El sistema de la autocaravana gira con el rumbo, así que se resta.
/// La autocaravana está fija en la pantalla: es el cielo el que gira.
Offset _enEsfera(
  Proy3 p,
  double rumboVan,
  double rumbo,
  double alt, [
  double r = _radioCielo,
]) {
  final dl = (rumbo - rumboVan) * _rad;
  final a = alt * _rad;

  return p(
    r * math.cos(a) * math.sin(dl),
    r * math.sin(a),
    r * math.cos(a) * math.cos(dl),
  );
}

void _texto(
  Canvas canvas,
  String s,
  Offset centro,
  double size,
  Color color,
) {
  final tp = TextPainter(
    text: TextSpan(
      text: s,
      style: TextStyle(
        color: color,
        fontSize: size,
        fontWeight: FontWeight.w700,
      ),
    ),
    textDirection: TextDirection.ltr,
  )..layout();

  tp.paint(canvas, centro - Offset(tp.width / 2, tp.height / 2));
}

void _lineaPunteada(Canvas canvas, Offset a, Offset b, Paint paint) {
  final d = b - a;
  final n = (d.distance / 7).floor();

  if (n < 1) {
    canvas.drawLine(a, b, paint);
    return;
  }

  for (var i = 0; i < n; i += 2) {
    canvas.drawLine(a + d * (i / n), a + d * ((i + 1) / n), paint);
  }
}

/// Anillo con los puntos cardinales, recorrido del sol (solo Premium) y
/// marcas de salida y puesta. Se dibuja detrás de la autocaravana.
void _pintarFondo(
  Canvas canvas,
  Proy3 p,
  double rumboVan,
  _Dia? dia,
  bool trayectoria,
) {
  // Anillo en el suelo
  final ruta = Path();

  for (var i = 0; i < 120; i++) {
    final o = _enEsfera(p, rumboVan, i * 3.0, 0);

    if (i == 0) {
      ruta.moveTo(o.dx, o.dy);
    } else {
      ruta.lineTo(o.dx, o.dy);
    }
  }

  ruta.close();

  canvas.drawPath(
    ruta,
    Paint()..color = Colors.white.withValues(alpha: 0.06),
  );

  canvas.drawPath(
    ruta,
    Paint()
      ..color = Colors.white.withValues(alpha: 0.45)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6,
  );

  // Marcas cada 10° (más largas cada 30°)
  final marca = Paint()
    ..color = Colors.white.withValues(alpha: 0.5)
    ..strokeWidth = 1;

  for (var b = 0; b < 360; b += 10) {
    final mayor = b % 30 == 0;

    canvas.drawLine(
      _enEsfera(p, rumboVan, b.toDouble(), 0),
      _enEsfera(
        p,
        rumboVan,
        b.toDouble(),
        0,
        _radioCielo + (mayor ? 22 : 11),
      ),
      marca,
    );
  }

  // Puntos cardinales (en el idioma actual)
  final nombres = _rumbos();

  final cardinales = <int, String>{
    0: nombres[0],
    90: nombres[4],
    180: nombres[8],
    270: nombres[12],
  };

  cardinales.forEach((b, s) {
    _texto(
      canvas,
      s,
      _enEsfera(p, rumboVan, b.toDouble(), 0, _radioCielo + 48),
      16,
      b == 0 ? const Color(0xFFF87171) : Colors.white,
    );
  });

  final intermedios = <int, String>{
    45: nombres[2],
    135: nombres[6],
    225: nombres[10],
    315: nombres[14],
  };

  intermedios.forEach((b, s) {
    _texto(
      canvas,
      s,
      _enEsfera(p, rumboVan, b.toDouble(), 0, _radioCielo + 40),
      10,
      Colors.white.withValues(alpha: 0.7),
    );
  });

  if (dia == null) return;

  // Recorrido del sol durante el día (Premium)
  if (trayectoria) {
    final punto = Paint()..color = _kSol.withValues(alpha: 0.7);

    for (final s in dia.trayectoria) {
      canvas.drawCircle(_enEsfera(p, rumboVan, s.rumbo, s.alt), 2, punto);
    }
  }

  // Salida y puesta del sol en el horizonte
  void marcador(_Evento? e, bool sube) {
    if (e == null) return;

    final o = _enEsfera(p, rumboVan, e.rumbo, 0);

    canvas.drawCircle(o, 8, Paint()..color = _kSol);

    canvas.drawCircle(
      o,
      8,
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5,
    );

    final tri = Path();

    if (sube) {
      tri
        ..moveTo(o.dx, o.dy - 4)
        ..lineTo(o.dx - 4, o.dy + 3)
        ..lineTo(o.dx + 4, o.dy + 3);
    } else {
      tri
        ..moveTo(o.dx, o.dy + 4)
        ..lineTo(o.dx - 4, o.dy - 3)
        ..lineTo(o.dx + 4, o.dy - 3);
    }

    tri.close();

    canvas.drawPath(tri, Paint()..color = const Color(0xFF0B1220));

    _texto(canvas, _hhmm(e.hora), o + const Offset(0, 17), 10, Colors.white);
  }

  marcador(dia.sale, true);
  marcador(dia.pone, false);
}

void _dibujarSol(Canvas canvas, Offset c) {
  canvas.drawCircle(
    c,
    34,
    Paint()
      ..shader = RadialGradient(
        colors: [_kSol.withValues(alpha: 0.6), _kSol.withValues(alpha: 0)],
      ).createShader(Rect.fromCircle(center: c, radius: 34)),
  );

  final rayo = Paint()
    ..color = _kSol
    ..strokeWidth = 2
    ..strokeCap = StrokeCap.round;

  for (var i = 0; i < 8; i++) {
    final a = i * math.pi / 4;
    final dir = Offset(math.cos(a), math.sin(a));

    canvas.drawLine(c + dir * 15, c + dir * 22, rayo);
  }

  canvas.drawCircle(c, 11, Paint()..color = const Color(0xFFFFD34D));
}

void _dibujarLuna(Canvas canvas, Offset c, double fase, bool norte) {
  const r = 10.0;

  canvas.save();
  canvas.translate(c.dx, c.dy);

  // Halo
  canvas.drawCircle(
    Offset.zero,
    r * 2,
    Paint()..color = const Color(0xFFBFD4FF).withValues(alpha: 0.15),
  );

  // Parte oscura
  canvas.drawCircle(
    Offset.zero,
    r,
    Paint()..color = const Color(0xFF39445F),
  );

  // Parte iluminada
  final creciente = fase < 0.5;
  final p = creciente ? fase : 1 - fase;
  final k = math.cos(2 * math.pi * p); // 1 = nueva, -1 = llena

  // En el hemisferio norte la luna creciente se ilumina por la derecha.
  if (creciente != norte) canvas.scale(-1, 1);

  final rx = (r * k.abs()).clamp(0.01, r).toDouble();

  final luz = Path()
    ..arcTo(
      Rect.fromCircle(center: Offset.zero, radius: r),
      -math.pi / 2,
      math.pi,
      false,
    )
    ..arcTo(
      Rect.fromCenter(center: Offset.zero, width: 2 * rx, height: 2 * r),
      math.pi / 2,
      k > 0 ? -math.pi : math.pi,
      false,
    )
    ..close();

  canvas.drawPath(luz, Paint()..color = const Color(0xFFF1F5F9));

  canvas.restore();
}

/// Sol y luna sobre la escena. Se dibuja encima de la autocaravana.
void _pintarFrente(
  Canvas canvas,
  Proy3 p,
  double rumboVan,
  _Pos? sol,
  _Pos? luna,
  _FaseLuna? fase,
  bool norte,
) {
  final guia = Paint()
    ..color = Colors.white.withValues(alpha: 0.35)
    ..strokeWidth = 1;

  Offset? posSol;
  Offset? posLuna;

  if (sol != null && sol.alt > -0.5) {
    final alt = math.max(sol.alt, 0.0);

    posSol = _enEsfera(p, rumboVan, sol.rumbo, alt);

    _lineaPunteada(
      canvas,
      posSol,
      _enEsfera(p, rumboVan, sol.rumbo, 0),
      guia,
    );
  }

  if (luna != null && luna.alt > -0.5 && fase != null) {
    final alt = math.max(luna.alt, 0.0);

    posLuna = _enEsfera(p, rumboVan, luna.rumbo, alt);

    _lineaPunteada(
      canvas,
      posLuna,
      _enEsfera(p, rumboVan, luna.rumbo, 0),
      guia,
    );
  }

  if (posLuna != null && fase != null) {
    _dibujarLuna(canvas, posLuna, fase.fase, norte);
  }

  if (posSol != null) _dibujarSol(canvas, posSol);
}

// ======================================================
// PANTALLA
// ======================================================

class OrientacionSolarPage extends StatefulWidget {
  const OrientacionSolarPage({super.key});

  @override
  State<OrientacionSolarPage> createState() => _OrientacionSolarPageState();
}

class _OrientacionSolarPageState extends State<OrientacionSolarPage>
    with SingleTickerProviderStateMixin {
  static const String _kLat = 'solar_lat';
  static const String _kLon = 'solar_lon';
  static const String _kCorr = 'solar_correccion';

  late final AnimationController _anim;

  StreamSubscription<AccelerometerEvent>? _subA;
  StreamSubscription<MagnetometerEvent>? _subM;
  Timer? _timerSensor;
  Timer? _timerReloj;
  Timer? _timerPlay;

  // Sensores suavizados: acelerómetro (con gravedad) y magnetómetro.
  List<double>? _acc;
  List<double>? _mag;

  // Rumbo suavizado como vector unitario (evita saltos en 0°/360°).
  double _sx = 0;
  double _sy = 0;
  bool _hayRumbo = false;

  bool _sinBrujula = false;
  bool _bloqueado = false;
  double _rumboManual = 0;
  double _correccion = 0;

  double? _lat;
  double? _lon;
  bool _buscandoGps = false;

  /// Clave del aviso de ubicación (se traduce al mostrarlo).
  String? _avisoGps;

  DateTime _dia = DateTime.now();
  double _minuto = 0;
  bool _ahora = true;
  bool _reproduciendo = false;

  _Dia? _datos;

  void _alCambiarPremium() {
    if (mounted) setState(() {});
  }

  @override
  void initState() {
    super.initState();

    PremiumService.instance.addListener(_alCambiarPremium);

    _anim = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 3),
    )..repeat();

    _minuto = _minutoAhora();

    _cargarGuardado();
    _iniciarSensores();

    // Mientras se sigue la hora real, se actualiza cada 20 segundos.
    _timerReloj = Timer.periodic(const Duration(seconds: 20), (_) {
      if (!mounted || !_ahora) return;

      final ahora = DateTime.now();
      final cambioDia = ahora.year != _dia.year ||
          ahora.month != _dia.month ||
          ahora.day != _dia.day;

      setState(() {
        _dia = ahora;
        _minuto = _minutoAhora();
        if (cambioDia) _recalcular();
      });
    });
  }

  @override
  void dispose() {
    PremiumService.instance.removeListener(_alCambiarPremium);
    _subA?.cancel();
    _subM?.cancel();
    _timerSensor?.cancel();
    _timerReloj?.cancel();
    _timerPlay?.cancel();
    _anim.dispose();
    super.dispose();
  }

  // ------------------------------------------------------
  // Tiempo
  // ------------------------------------------------------

  double _minutoAhora() {
    final n = DateTime.now();
    final ini = DateTime(n.year, n.month, n.day);

    return n.difference(ini).inSeconds / 60.0;
  }

  DateTime get _inicioDia => DateTime(_dia.year, _dia.month, _dia.day);

  double get _minutosDia => DateTime(_dia.year, _dia.month, _dia.day + 1)
      .difference(_inicioDia)
      .inMinutes
      .toDouble();

  DateTime get _tiempo =>
      _inicioDia.add(Duration(seconds: (_minuto * 60).round()));

  void _recalcular() {
    final la = _lat;
    final lo = _lon;

    if (la == null || lo == null) {
      _datos = null;
      return;
    }

    _datos = _Astro.dia(
      _inicioDia,
      DateTime(_dia.year, _dia.month, _dia.day + 1),
      la,
      lo,
    );
  }

  void _pararPlay() {
    _timerPlay?.cancel();
    _reproduciendo = false;
  }

  void _irAhora() {
    setState(() {
      _pararPlay();
      _ahora = true;
      _dia = DateTime.now();
      _minuto = _minutoAhora();
      _recalcular();
    });
  }

  void _alternarPlay() {
    if (_reproduciendo) {
      setState(_pararPlay);
      return;
    }

    setState(() {
      _reproduciendo = true;
      _ahora = false;
    });

    _timerPlay = Timer.periodic(const Duration(milliseconds: 80), (_) {
      if (!mounted) return;

      setState(() {
        _minuto += 6;
        if (_minuto > _minutosDia) _minuto = 0;
      });
    });
  }

  Future<void> _elegirFecha() async {
    final f = await showDatePicker(
      context: context,
      initialDate: _dia,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );

    if (f == null || !mounted) return;

    setState(() {
      _pararPlay();
      _ahora = false;
      _dia = f;
      _minuto = math.min(_minuto, _minutosDia);
      _recalcular();
    });
  }

  // ------------------------------------------------------
  // Brújula
  // ------------------------------------------------------

  void _iniciarSensores() {
    try {
      _subA = accelerometerEventStream(
        samplingPeriod: SensorInterval.uiInterval,
      ).listen(
        (e) {
          final a = _acc;

          _acc = a == null
              ? [e.x, e.y, e.z]
              : [
                  a[0] + (e.x - a[0]) * 0.2,
                  a[1] + (e.y - a[1]) * 0.2,
                  a[2] + (e.z - a[2]) * 0.2,
                ];
        },
        onError: (_) {},
      );

      _subM = magnetometerEventStream(
        samplingPeriod: SensorInterval.uiInterval,
      ).listen(
        (e) {
          final m = _mag;

          _mag = m == null
              ? [e.x, e.y, e.z]
              : [
                  m[0] + (e.x - m[0]) * 0.2,
                  m[1] + (e.y - m[1]) * 0.2,
                  m[2] + (e.z - m[2]) * 0.2,
                ];

          _calcularRumbo();
        },
        onError: (_) {
          if (mounted) setState(() => _sinBrujula = true);
        },
      );
    } catch (_) {
      _sinBrujula = true;
    }

    // Si en 3 segundos no llega ningún dato, el móvil no tiene brújula.
    _timerSensor = Timer(const Duration(seconds: 3), () {
      if (mounted && _mag == null) setState(() => _sinBrujula = true);
    });
  }

  void _calcularRumbo() {
    final a = _acc;
    final m = _mag;

    if (a == null || m == null || !mounted) return;

    // Este = campo magnético × gravedad
    var hx = m[1] * a[2] - m[2] * a[1];
    var hy = m[2] * a[0] - m[0] * a[2];
    var hz = m[0] * a[1] - m[1] * a[0];

    final hn = math.sqrt(hx * hx + hy * hy + hz * hz);
    final an = math.sqrt(a[0] * a[0] + a[1] * a[1] + a[2] * a[2]);

    if (hn < 1e-3 || an < 1e-3) return;

    hx /= hn;
    hy /= hn;
    hz /= hn;

    final ax = a[0] / an;
    final ay = a[1] / an;
    final az = a[2] / an;

    // Norte = gravedad × este
    final nx = ay * hz - az * hy;
    final ny = az * hx - ax * hz;
    final nz = ax * hy - ay * hx;

    // Hacia dónde mira la autocaravana, en ejes del móvil:
    // parte superior (Y) + parte trasera (-Z). Con el móvil plano cuenta la
    // parte superior y en el soporte, vertical, la parte trasera.
    const px = 0.0;
    const py = 1.0;
    const pz = -1.0;

    final este = hx * px + hy * py + hz * pz;
    final norte = nx * px + ny * py + nz * pz;

    if (este.abs() + norte.abs() < 0.05) return;

    final r = math.atan2(este, norte);

    if (!_hayRumbo) {
      _sx = math.sin(r);
      _sy = math.cos(r);
      _hayRumbo = true;
    } else {
      _sx += (math.sin(r) - _sx) * 0.12;
      _sy += (math.cos(r) - _sy) * 0.12;
    }

    setState(() {});
  }

  double? get _rumboSensor =>
      _hayRumbo ? (math.atan2(_sx, _sy) / _rad + 360) % 360 : null;

  /// Rumbo de la autocaravana en grados (0 = norte, 90 = este).
  double get _rumbo {
    if (_bloqueado || _sinBrujula) return _rumboManual;

    final r = _rumboSensor;

    if (r == null) return _rumboManual;

    return (r + _correccion + 360) % 360;
  }

  // ------------------------------------------------------
  // Guardado y ubicación
  // ------------------------------------------------------

  Future<void> _cargarGuardado() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final la = prefs.getDouble(_kLat);
      final lo = prefs.getDouble(_kLon);
      final c = prefs.getDouble(_kCorr);

      if (mounted) {
        setState(() {
          if (la != null && lo != null) {
            _lat = la;
            _lon = lo;
          }

          if (c != null) _correccion = c.clamp(-30.0, 30.0).toDouble();

          _recalcular();
        });
      }
    } catch (_) {}

    // Si ya hay permiso, actualiza la ubicación en silencio.
    _refrescarUbicacion(pedirPermiso: false);
  }

  Future<void> _guardarCorreccion() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setDouble(_kCorr, _correccion);
    } catch (_) {}
  }

  Future<void> _refrescarUbicacion({required bool pedirPermiso}) async {
    if (_buscandoGps || !mounted) return;

    setState(() {
      _buscandoGps = true;
      if (pedirPermiso) _avisoGps = null;
    });

    try {
      final servicio = await Geolocator.isLocationServiceEnabled();

      if (!servicio) {
        if (pedirPermiso) {
          _avisoGps = 'gps_off';
        }
        return;
      }

      var permiso = await Geolocator.checkPermission();

      if (permiso == LocationPermission.denied && pedirPermiso) {
        permiso = await Geolocator.requestPermission();
      }

      if (permiso == LocationPermission.denied ||
          permiso == LocationPermission.deniedForever) {
        if (pedirPermiso) {
          _avisoGps = permiso == LocationPermission.deniedForever
              ? 'permiso_bloq'
              : 'sin_permiso';
        }
        return;
      }

      final pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.low,
          timeLimit: Duration(seconds: 20),
        ),
      );

      if (!mounted) return;

      setState(() {
        _lat = pos.latitude;
        _lon = pos.longitude;
        _recalcular();
      });

      try {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setDouble(_kLat, pos.latitude);
        await prefs.setDouble(_kLon, pos.longitude);
      } catch (_) {}
    } on TimeoutException {
      if (pedirPermiso) {
        _avisoGps = 'sin_posicion';
      }
    } catch (_) {
      if (pedirPermiso) _avisoGps = 'sin_ubic';
    } finally {
      if (mounted) setState(() => _buscandoGps = false);
    }
  }

  // ------------------------------------------------------
  // Pantalla
  // ------------------------------------------------------

  Widget _chipVista(IconData icono, String texto) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.45),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icono, size: 16, color: Colors.white),
          const SizedBox(width: 6),
          Text(
            texto,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w700,
              fontSize: 13,
            ),
          ),
        ],
      ),
    );
  }

  Widget _vista({
    required double rumbo,
    required List<Color> cielo,
    required _Pos? sol,
    required _Pos? luna,
    required _FaseLuna? fase,
    required _Dia? dia,
    required bool norte,
    required bool premium,
  }) {
    return Container(
      height: 400,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: cielo,
        ),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.white12),
      ),
      child: Stack(
        children: [
          Positioned.fill(
            child: CustomPaint(
              painter: Vehiculo3DPainter(
                anim: _anim,
                roll: 0,
                pitch: 0,
                via: 200,
                batalla: 380,
                calzoDI: 0,
                calzoDD: 0,
                calzoTI: 0,
                calzoTD: 0,
                mostrarCalzos: false,
                // Vista FIJA: la autocaravana no gira nunca en la pantalla.
                // Lo que gira con el rumbo es el cielo (ver _enEsfera).
                azim: _azimVista * _rad,
                color: const Color(0xFF4ADE80),
                lineColor: Colors.white.withValues(alpha: 0.5),
                textColor: Colors.white.withValues(alpha: 0.85),
                modoSolar: true,
                alFondo: (canvas, p) =>
                    _pintarFondo(canvas, p, rumbo, dia, premium),
                alFrente: (canvas, p) => _pintarFrente(
                  canvas,
                  p,
                  rumbo,
                  sol,
                  luna,
                  fase,
                  norte,
                ),
              ),
            ),
          ),
          Positioned(
            top: 10,
            left: 10,
            child: _chipVista(
              Icons.explore,
              '${rumbo.round()}° ${_nombreRumbo(rumbo)}',
            ),
          ),
          Positioned(
            top: 10,
            right: 10,
            child: _chipVista(Icons.schedule, _hhmm(_tiempo)),
          ),
        ],
      ),
    );
  }

  Widget _tarjeta({
    required String titulo,
    required IconData icono,
    required List<Widget> hijos,
  }) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;

    return Container(
      margin: const EdgeInsets.only(top: 12),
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
          Row(
            children: [
              Icon(icono, color: _kSol, size: 20),
              const SizedBox(width: 8),
              Text(
                titulo,
                style: tt.titleSmall?.copyWith(fontWeight: FontWeight.w700),
              ),
            ],
          ),
          ...hijos,
        ],
      ),
    );
  }

  Widget _fila(IconData icono, Color color, String texto) {
    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icono, size: 20, color: color),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              texto,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ),
        ],
      ),
    );
  }

  Widget _tarjetaTiempo() {
    final tt = Theme.of(context).textTheme;
    final hoy = DateTime.now();
    final esHoy = _dia.year == hoy.year &&
        _dia.month == hoy.month &&
        _dia.day == hoy.day;

    return _tarjeta(
      titulo: tr(_tx, 'fecha_hora'),
      icono: Icons.schedule,
      hijos: [
        const SizedBox(height: 8),
        Row(
          children: [
            OutlinedButton.icon(
              onPressed: _elegirFecha,
              icon: const Icon(Icons.calendar_month),
              label: Text(_fechaTxt(_dia)),
            ),
            const Spacer(),
            FilledButton.tonalIcon(
              onPressed: _ahora && esHoy ? null : _irAhora,
              icon: const Icon(Icons.update),
              label: Text(tr(_tx, 'ahora')),
            ),
          ],
        ),
        Row(
          children: [
            IconButton.filledTonal(
              tooltip: _reproduciendo ? tr(_tx, 'pausar') : tr(_tx, 'ver_dia'),
              onPressed: _alternarPlay,
              icon: Icon(_reproduciendo ? Icons.pause : Icons.play_arrow),
            ),
            Expanded(
              child: Slider(
                value: _minuto.clamp(0.0, _minutosDia).toDouble(),
                min: 0,
                max: _minutosDia,
                onChanged: (v) {
                  setState(() {
                    _pararPlay();
                    _ahora = false;
                    _minuto = v;
                  });
                },
              ),
            ),
            SizedBox(
              width: 50,
              child: Text(
                _hhmm(_tiempo),
                textAlign: TextAlign.right,
                style: tt.titleSmall?.copyWith(fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ),
        Text(
          tr(_tx, 'ayuda_barra'),
          style: tt.bodySmall,
        ),
      ],
    );
  }

  Widget _tarjetaUbicacion() {
    final tt = Theme.of(context).textTheme;
    final la = _lat;
    final lo = _lon;

    if (la == null || lo == null) {
      return _tarjeta(
        titulo: tr(_tx, 'ubicacion'),
        icono: Icons.place,
        hijos: [
          const SizedBox(height: 8),
          Text(
            tr(_tx, 'ubic_pide'),
            style: tt.bodyMedium,
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: _buscandoGps
                  ? null
                  : () => _refrescarUbicacion(pedirPermiso: true),
              icon: _buscandoGps
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.my_location),
              label: Text(
                _buscandoGps ? tr(_tx, 'buscando') : tr(_tx, 'usar_ubic'),
              ),
            ),
          ),
          if (_avisoGps != null) ...[
            const SizedBox(height: 8),
            Text(tr(_tx, _avisoGps!), style: tt.bodySmall),
          ],
        ],
      );
    }

    return _tarjeta(
      titulo: tr(_tx, 'ubicacion'),
      icono: Icons.place,
      hijos: [
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: Text(
                '${la.toStringAsFixed(4)}, ${lo.toStringAsFixed(4)}',
                style: tt.bodyMedium,
              ),
            ),
            TextButton.icon(
              onPressed: _buscandoGps
                  ? null
                  : () => _refrescarUbicacion(pedirPermiso: true),
              icon: _buscandoGps
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.refresh),
              label: Text(tr(_tx, 'actualizar')),
            ),
          ],
        ),
        if (_avisoGps != null) Text(tr(_tx, _avisoGps!), style: tt.bodySmall),
      ],
    );
  }

  Widget _tarjetaBrujula(double rumbo) {
    final tt = Theme.of(context).textTheme;
    final manual = _bloqueado || _sinBrujula;

    return _tarjeta(
      titulo: tr(_tx, 'brujula'),
      icono: Icons.explore,
      hijos: [
        const SizedBox(height: 8),
        Text(
          tr(_tx, 'rumbo_van', [rumbo.round(), _nombreRumbo(rumbo)]),
          style: tt.titleSmall,
        ),
        const SizedBox(height: 4),
        Text(
          tr(_tx, 'brujula_ayuda'),
          style: tt.bodySmall,
        ),
        if (_sinBrujula) ...[
          const SizedBox(height: 8),
          Text(
            tr(_tx, 'sin_brujula'),
            style: tt.bodySmall?.copyWith(color: Colors.orange.shade400),
          ),
        ] else
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(tr(_tx, 'bloquear')),
            subtitle: Text(tr(_tx, 'bloquear_sub')),
            value: _bloqueado,
            onChanged: (v) {
              setState(() {
                if (v) _rumboManual = _rumbo;
                _bloqueado = v;
              });
            },
          ),
        if (manual) ...[
          Text(tr(_tx, 'rumbo_n', [_rumboManual.round()]), style: tt.bodySmall),
          Slider(
            value: _rumboManual.clamp(0.0, 359.0).toDouble(),
            min: 0,
            max: 359,
            onChanged: (v) => setState(() => _rumboManual = v),
          ),
        ] else ...[
          Text(
            tr(_tx, 'correccion', [
              '${_correccion >= 0 ? '+' : ''}${_correccion.round()}',
            ]),
            style: tt.bodySmall,
          ),
          Slider(
            value: _correccion,
            min: -30,
            max: 30,
            divisions: 60,
            onChanged: (v) => setState(() => _correccion = v),
            onChangeEnd: (_) => _guardarCorreccion(),
          ),
          Text(
            tr(_tx, 'correccion_ayuda'),
            style: tt.bodySmall,
          ),
        ],
      ],
    );
  }

  Widget _tarjetaSol(_Pos? sol, _Dia? dia, double rumbo, bool premium) {
    final tt = Theme.of(context).textTheme;

    final filas = <Widget>[];

    if (sol == null || dia == null) {
      filas.add(
        _fila(
          Icons.info_outline,
          Colors.white70,
          tr(_tx, 'sol_pide'),
        ),
      );
    } else {
      if (sol.alt > 0) {
        filas.add(
          _fila(
            Icons.wb_sunny,
            _kSol,
            tr(_tx, 'sol_ahora', [
              sol.alt.round(),
              _nombreRumbo(sol.rumbo),
              sol.rumbo.round(),
              _lado(sol.rumbo, rumbo),
            ]),
          ),
        );
      } else {
        filas.add(
          _fila(
            Icons.nights_stay,
            Colors.white70,
            tr(_tx, 'sol_bajo'),
          ),
        );
      }

      final sale = dia.sale;
      final pone = dia.pone;

      if (sale != null) {
        filas.add(
          _fila(
            Icons.north_east,
            _kSol,
            tr(_tx, 'sol_sale', [
              _hhmm(sale.hora),
              _nombreRumbo(sale.rumbo),
              sale.rumbo.round(),
              _lado(sale.rumbo, rumbo),
            ]),
          ),
        );
      } else {
        filas.add(
          _fila(
            Icons.north_east,
            Colors.white70,
            dia.altMax > 0 ? tr(_tx, 'sol_no_pone') : tr(_tx, 'sol_no_sale'),
          ),
        );
      }

      // Punto más alto del sol: función Premium
      if (premium && dia.horaMax != null && dia.altMax > 0) {
        filas.add(
          _fila(
            Icons.light_mode,
            _kSol,
            tr(_tx, 'sol_max', [
              _hhmm(dia.horaMax!),
              dia.altMax.round(),
              _nombreRumbo(dia.rumboMax),
              _lado(dia.rumboMax, rumbo),
            ]),
          ),
        );
      }

      if (pone != null) {
        filas.add(
          _fila(
            Icons.south_east,
            _kSol,
            tr(_tx, 'sol_pone', [
              _hhmm(pone.hora),
              _nombreRumbo(pone.rumbo),
              pone.rumbo.round(),
              _lado(pone.rumbo, rumbo),
            ]),
          ),
        );
      }
    }

    return _tarjeta(
      titulo: tr(_tx, 'sol'),
      icono: Icons.wb_sunny,
      hijos: [
        ...filas,
        const SizedBox(height: 8),
        Text(
          tr(_tx, 'sombra'),
          style: tt.bodySmall,
        ),
      ],
    );
  }

  /// Consejo de sol y sombra (Premium): hacia dónde orientar el frente.
  Widget _tarjetaConsejo(_Dia? dia, double rumbo, bool premium) {
    final hijos = <Widget>[];

    if (!premium) {
      hijos.add(_BandaPremium(texto: tr(_tx, 'banda_sol')));
    } else if (dia == null) {
      hijos.add(
        _fila(Icons.info_outline, Colors.white70, tr(_tx, 'sol_pide')),
      );
    } else if (dia.horaMax == null || dia.altMax <= 0) {
      hijos.add(
        _fila(Icons.info_outline, Colors.white70, tr(_tx, 'consejo_sin_sol')),
      );
    } else {
      final sol = dia.rumboMax;

      // Sol a la derecha: el sol queda 90° a la derecha del frente.
      final conSol = (sol - 90 + 360) % 360;

      // Sombra a la derecha: el sol queda 90° a la izquierda del frente.
      final conSombra = (sol + 90) % 360;

      hijos.add(
        _fila(
          Icons.wb_sunny,
          _kSol,
          tr(_tx, 'consejo_sol', [_nombreRumbo(conSol), conSol.round()]),
        ),
      );

      hijos.add(
        _fila(
          Icons.cloud_outlined,
          const Color(0xFFBFD4FF),
          tr(_tx, 'consejo_sombra',
              [_nombreRumbo(conSombra), conSombra.round()]),
        ),
      );

      hijos.add(
        _fila(
          Icons.explore,
          Colors.white70,
          tr(_tx, 'consejo_actual', [_lado(sol, rumbo)]),
        ),
      );
    }

    return _tarjeta(
      titulo: tr(_tx, 'consejo_t'),
      icono: premium ? Icons.tips_and_updates : Icons.lock_outline,
      hijos: hijos,
    );
  }

  Widget _tarjetaLuna(_Pos? luna, _FaseLuna? fase, _Dia? dia, double rumbo) {
    final filas = <Widget>[];

    if (luna == null || fase == null || dia == null) {
      filas.add(
        _fila(
          Icons.info_outline,
          Colors.white70,
          tr(_tx, 'luna_pide'),
        ),
      );
    } else {
      filas.add(
        _fila(
          Icons.brightness_2,
          const Color(0xFFBFD4FF),
          tr(_tx, 'luna_ilum', [
            _nombreFase(fase.fase),
            (fase.fraccion * 100).round(),
          ]),
        ),
      );

      filas.add(
        _fila(
          Icons.visibility,
          const Color(0xFFBFD4FF),
          luna.alt > 0
              ? tr(_tx, 'luna_ahora', [
                  luna.alt.round(),
                  _nombreRumbo(luna.rumbo),
                  luna.rumbo.round(),
                  _lado(luna.rumbo, rumbo),
                ])
              : tr(_tx, 'luna_bajo'),
        ),
      );

      final sale = dia.lunaSale;
      final pone = dia.lunaPone;

      final textoSale = sale != null
          ? tr(_tx, 'luna_sale', [_hhmm(sale.hora)])
          : tr(_tx, 'luna_no_sale');

      final textoPone = pone != null
          ? tr(_tx, 'luna_pone', [_hhmm(pone.hora)])
          : tr(_tx, 'luna_no_pone');

      filas.add(
        _fila(
          Icons.schedule,
          const Color(0xFFBFD4FF),
          '$textoSale · $textoPone.',
        ),
      );
    }

    return _tarjeta(
      titulo: tr(_tx, 'luna'),
      icono: Icons.brightness_2,
      hijos: filas,
    );
  }

  @override
  Widget build(BuildContext context) {
    final rumbo = _rumbo;
    final la = _lat;
    final lo = _lon;
    final t = _tiempo;
    final premium = PremiumService.instance.isPremium;

    _Pos? sol;
    _Pos? luna;
    _FaseLuna? fase;

    if (la != null && lo != null) {
      sol = _Astro.sol(t, la, lo);
      luna = _Astro.luna(t, la, lo);
      fase = _Astro.faseLuna(t);
    }

    final dia = _datos;
    final norte = (la ?? 1) >= 0;

    return Scaffold(
      appBar: AppBar(
        title: Text(tr(_tx, 'titulo')),
        actions: const [IdiomaButton(), PremiumButton()],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _vista(
            rumbo: rumbo,
            cielo: _cielo(sol?.alt),
            sol: sol,
            luna: luna,
            fase: fase,
            dia: dia,
            norte: norte,
            premium: premium,
          ),
          _tarjetaTiempo(),
          _tarjetaSol(sol, dia, rumbo, premium),
          _tarjetaConsejo(dia, rumbo, premium),
          _tarjetaLuna(luna, fase, dia, rumbo),
          _tarjetaBrujula(rumbo),
          _tarjetaUbicacion(),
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
      margin: const EdgeInsets.only(top: 10),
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
