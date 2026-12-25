import 'dart:async';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:sensors_plus/sensors_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'cabecera.dart';
import 'idiomas.dart';
import 'premium.dart';

/// INCLINÓMETRO CAMPERPRO
/// Móvil colocado plano, con la parte superior apuntando al frente.
///
/// GRATIS:  dos relojes (lateral y frontal) + vista 3D inclinada.
/// PREMIUM: calzos dibujados, centímetros exactos y aviso sonoro al nivelar.

/// Tolerancia para dar la autocaravana por nivelada (grados).
const double _kTol = 1.0;

/// Ángulo inicial de la cámara 3D (radianes): vista 3/4 delantera derecha.
const double _kAzimInicial = 2.5;

// ======================================================
// TEXTOS EN CINCO IDIOMAS: español, English, Deutsch, Français, Italiano
// ======================================================

const Map<String, List<String>> _tx = {
  'nivelar_t': [
    'Nivelar al aparcar',
    'Level when parking',
    'Beim Parken ausrichten',
    'Se mettre à niveau en se garant',
    'Livellare al parcheggio',
  ],
  'nivelar_s': [
    'Mide la inclinación con el móvil y te dice cuántos cm calzar cada rueda.',
    'Measures the tilt with your phone and tells you how many cm to raise each wheel.',
    'Misst die Neigung mit dem Handy und zeigt, wie viele cm jedes Rad unterlegt werden muss.',
    "Mesure l'inclinaison avec votre téléphone et indique de combien de cm caler chaque roue.",
    "Misura l'inclinazione con il telefono e indica di quanti cm rialzare ogni ruota.",
  ],
  'titulo': ['Inclinómetro', 'Inclinometer', 'Neigungsmesser', 'Inclinomètre', 'Inclinometro'],
  'calibrado': ['Calibrado', 'Calibrated', 'Kalibriert', 'Calibré', 'Calibrato'],
  'recto': ['Recto', 'Level', 'Gerade', 'Droit', 'Dritto'],
  'lado_der_bajo': ['Lado derecho bajo', 'Right side low', 'Rechte Seite tief', 'Côté droit bas', 'Lato destro basso'],
  'lado_izq_bajo': ['Lado izquierdo bajo', 'Left side low', 'Linke Seite tief', 'Côté gauche bas', 'Lato sinistro basso'],
  'morro_alto': ['Morro alto', 'Nose high', 'Front hoch', 'Avant haut', 'Muso alto'],
  'morro_bajo': ['Morro bajo', 'Nose low', 'Front tief', 'Avant bas', 'Muso basso'],
  'nivelada_ok': [
    'Autocaravana nivelada. Lista para aparcar.',
    'Motorhome level. Ready to park.',
    'Wohnmobil ausgerichtet. Bereit zum Parken.',
    'Camping-car à niveau. Prêt à stationner.',
    'Camper in piano. Pronto per parcheggiare.',
  ],
  'calza_der_cm': [
    'Calza las ruedas derechas: {0} cm',
    'Raise the right wheels: {0} cm',
    'Rechte Räder unterlegen: {0} cm',
    'Calez les roues de droite : {0} cm',
    'Rialza le ruote destre: {0} cm',
  ],
  'calza_izq_cm': [
    'Calza las ruedas izquierdas: {0} cm',
    'Raise the left wheels: {0} cm',
    'Linke Räder unterlegen: {0} cm',
    'Calez les roues de gauche : {0} cm',
    'Rialza le ruote sinistre: {0} cm',
  ],
  'calza_tras_cm': [
    'Calza las ruedas traseras: {0} cm',
    'Raise the rear wheels: {0} cm',
    'Hintere Räder unterlegen: {0} cm',
    'Calez les roues arrière : {0} cm',
    'Rialza le ruote posteriori: {0} cm',
  ],
  'calza_del_cm': [
    'Calza las ruedas delanteras: {0} cm',
    'Raise the front wheels: {0} cm',
    'Vordere Räder unterlegen: {0} cm',
    'Calez les roues avant : {0} cm',
    'Rialza le ruote anteriori: {0} cm',
  ],
  'calza_der': [
    'Calza las ruedas derechas',
    'Raise the right wheels',
    'Rechte Räder unterlegen',
    'Calez les roues de droite',
    'Rialza le ruote destre',
  ],
  'calza_izq': [
    'Calza las ruedas izquierdas',
    'Raise the left wheels',
    'Linke Räder unterlegen',
    'Calez les roues de gauche',
    'Rialza le ruote sinistre',
  ],
  'calza_tras': [
    'Calza las ruedas traseras',
    'Raise the rear wheels',
    'Hintere Räder unterlegen',
    'Calez les roues arrière',
    'Rialza le ruote posteriori',
  ],
  'calza_del': [
    'Calza las ruedas delanteras',
    'Raise the front wheels',
    'Vordere Räder unterlegen',
    'Calez les roues avant',
    'Rialza le ruote anteriori',
  ],
  'cm_premium': [
    'Los centímetros exactos son Premium.',
    'The exact centimetres are Premium.',
    'Die genauen Zentimeter sind Premium.',
    'Les centimètres exacts sont Premium.',
    'I centimetri esatti sono Premium.',
  ],
  'nivelada': ['Nivelada', 'Level', 'Ausgerichtet', 'À niveau', 'In piano'],
  'desnivelada': ['Desnivelada', 'Not level', 'Nicht ausgerichtet', 'Pas à niveau', 'Non in piano'],
  'lateral': ['Lateral (Roll)', 'Side (Roll)', 'Seitlich (Roll)', 'Latéral (Roll)', 'Laterale (Roll)'],
  'frontal': ['Frontal (Pitch)', 'Front (Pitch)', 'Vorn (Pitch)', 'Frontal (Pitch)', 'Frontale (Pitch)'],
  'vista_trasera': ['Vista trasera', 'Rear view', 'Ansicht von hinten', 'Vue arrière', 'Vista posteriore'],
  'frente_flecha': ['← Frente', '← Front', '← Vorne', '← Avant', '← Fronte'],
  'frente': ['Frente', 'Front', 'Vorne', 'Avant', 'Fronte'],
  'desnivel_max': [
    'Desnivel máximo: {0}°',
    'Maximum tilt: {0}°',
    'Maximale Neigung: {0}°',
    'Dénivelé maximal : {0}°',
    'Dislivello massimo: {0}°',
  ],
  'vista3d_calzos': ['Vista 3D y calzos', '3D view and wedges', '3D-Ansicht und Keile', 'Vue 3D et cales', 'Vista 3D e cunei'],
  'vista3d': ['Vista 3D', '3D view', '3D-Ansicht', 'Vue 3D', 'Vista 3D'],
  'arrastra': [
    'Arrastra para girar la vista · doble toque para restablecerla.',
    'Drag to rotate the view · double tap to reset it.',
    'Ziehen zum Drehen der Ansicht · Doppeltippen zum Zurücksetzen.',
    'Faites glisser pour tourner la vue · double appui pour la réinitialiser.',
    'Trascina per ruotare la vista · doppio tocco per ripristinarla.',
  ],
  'banda': [
    'Calzos dibujados y centímetros exactos para nivelar cada rueda',
    'Drawn wedges and exact centimetres to level each wheel',
    'Eingezeichnete Keile und genaue Zentimeter zum Ausgleichen jedes Rades',
    'Cales dessinées et centimètres exacts pour mettre chaque roue à niveau',
    'Cunei disegnati e centimetri esatti per livellare ogni ruota',
  ],
  'premium': ['Premium', 'Premium', 'Premium', 'Premium', 'Premium'],
  'nota_prem': [
    'El dibujo exagera la inclinación y el tamaño del calzo; los centímetros de cada etiqueta son los reales. La línea discontinua es la horizontal.',
    'The drawing exaggerates the tilt and the size of the wedge; the centimetres on each label are the real ones. The dashed line is the horizontal.',
    'Die Zeichnung übertreibt Neigung und Keilgröße; die Zentimeter auf jedem Etikett sind die echten Werte. Die gestrichelte Linie ist die Horizontale.',
    "Le dessin exagère l'inclinaison et la taille de la cale ; les centimètres de chaque étiquette sont les valeurs réelles. La ligne pointillée est l'horizontale.",
    "Il disegno esagera l'inclinazione e le dimensioni del cuneo; i centimetri di ogni etichetta sono quelli reali. La linea tratteggiata è l'orizzontale.",
  ],
  'nota_free': [
    'El dibujo exagera la inclinación. La línea discontinua es la horizontal.',
    'The drawing exaggerates the tilt. The dashed line is the horizontal.',
    'Die Zeichnung übertreibt die Neigung. Die gestrichelte Linie ist die Horizontale.',
    "Le dessin exagère l'inclinaison. La ligne pointillée est l'horizontale.",
    "Il disegno esagera l'inclinazione. La linea tratteggiata è l'orizzontale.",
  ],
  'calzo_cm': ['Calzo: {0} cm', 'Wedge: {0} cm', 'Keil: {0} cm', 'Cale : {0} cm', 'Cuneo: {0} cm'],
  'necesita': ['Necesita calzo', 'Needs a wedge', 'Braucht einen Keil', 'Nécessite une cale', 'Serve un cuneo'],
  'sin_calzo': ['Sin calzo', 'No wedge', 'Kein Keil', 'Sans cale', 'Senza cuneo'],
  'calibrar': ['Calibrar', 'Calibrate', 'Kalibrieren', 'Calibrer', 'Calibra'],
  'quitar_calib': [
    'Quitar calibración',
    'Remove calibration',
    'Kalibrierung entfernen',
    'Supprimer le calibrage',
    'Rimuovi calibrazione',
  ],
  'calib_ayuda': [
    'Calibra con el móvil en su soporte y la autocaravana perfectamente nivelada. La calibración se guarda aunque cierres la app. Se considera nivelada con una tolerancia de ±{0}°.',
    'Calibrate with the phone in its holder and the motorhome perfectly level. The calibration is saved even if you close the app. It is considered level within a tolerance of ±{0}°.',
    'Kalibriere mit dem Handy in seiner Halterung und dem Wohnmobil perfekt ausgerichtet. Die Kalibrierung bleibt auch nach dem Schließen der App erhalten. Als ausgerichtet gilt es mit einer Toleranz von ±{0}°.',
    "Calibrez avec le téléphone sur son support et le camping-car parfaitement à niveau. Le calibrage est conservé même si vous fermez l'appli. Il est considéré à niveau avec une tolérance de ±{0}°.",
    "Calibra con il telefono nel suo supporto e il camper perfettamente in piano. La calibrazione viene salvata anche se chiudi l'app. Si considera in piano con una tolleranza di ±{0}°.",
  ],
  'estab': [
    'Estabilidad de la medida',
    'Measurement stability',
    'Messstabilität',
    'Stabilité de la mesure',
    'Stabilità della misura',
  ],
  'rapido': ['Rápido', 'Fast', 'Schnell', 'Rapide', 'Veloce'],
  'normal': ['Normal', 'Normal', 'Normal', 'Normal', 'Normale'],
  'estable': ['Estable', 'Stable', 'Stabil', 'Stable', 'Stabile'],
  'estab_ayuda': [
    'Con «Estable» el nivel se mueve más despacio e ignora las vibraciones y los pequeños movimientos. Si lo notas lento, usa «Normal» o «Rápido».',
    'With "Stable" the level moves more slowly and ignores vibrations and small movements. If it feels slow, use "Normal" or "Fast".',
    'Mit „Stabil“ bewegt sich die Anzeige langsamer und ignoriert Vibrationen und kleine Bewegungen. Wirkt sie zu träge, nutze „Normal“ oder „Schnell“.',
    "Avec « Stable », le niveau bouge plus lentement et ignore les vibrations et les petits mouvements. S'il vous semble lent, utilisez « Normal » ou « Rapide ».",
    'Con "Stabile" il livello si muove più lentamente e ignora vibrazioni e piccoli movimenti. Se lo trovi lento, usa "Normale" o "Veloce".',
  ],
  'sonido': [
    'Aviso sonoro al nivelar',
    'Sound alert when level',
    'Signalton beim Ausrichten',
    'Alerte sonore à la mise à niveau',
    'Avviso sonoro in piano',
  ],
  'sonido_ayuda': [
    'Pitidos cada vez más rápidos al acercarte al nivel y un doble tono cuando estás nivelado. Así ajustas los calzos sin mirar el móvil. Función Premium.',
    'Beeps get faster as you get closer to level, and a double tone sounds when you are level. Adjust the wedges without looking at your phone. Premium feature.',
    'Die Pieptöne werden schneller, je näher du dem Ausgleich kommst, und ein Doppelton ertönt, sobald du eben stehst. So stellst du die Keile ein, ohne aufs Handy zu schauen. Premium-Funktion.',
    "Les bips s'accélèrent à mesure que vous approchez du niveau, et une double tonalité retentit quand vous êtes à niveau. Réglez les cales sans regarder le téléphone. Fonction Premium.",
    'I bip diventano più rapidi man mano che ti avvicini al piano e un doppio tono suona quando sei in piano. Regola i cunei senza guardare il telefono. Funzione Premium.',
  ],
  'medidas': [
    'Medidas de tu autocaravana',
    'Your motorhome dimensions',
    'Maße deines Wohnmobils',
    'Dimensions de votre camping-car',
    'Misure del tuo camper',
  ],
  'via': ['Ancho de vía', 'Track width', 'Spurweite', 'Largeur de voie', 'Larghezza carreggiata'],
  'ejes': ['Distancia entre ejes', 'Wheelbase', 'Radstand', 'Empattement', 'Passo'],
};

// ======================================================
// GENERADOR DE SONIDOS (WAV creado en memoria, sin archivos)
// ======================================================

/// Crea un WAV mono de 16 bits a partir de una lista de notas.
/// Cada nota es [frecuencia en Hz, duración en ms]; frecuencia 0 = silencio.
Uint8List _generarWav(List<List<num>> notas) {
  const sr = 22050;
  final muestras = <int>[];

  for (final n in notas) {
    final f = n[0].toDouble();
    final cuenta = (sr * n[1] / 1000).round();

    for (var i = 0; i < cuenta; i++) {
      var v = 0.0;

      if (f > 0) {
        // Entrada y salida suaves (10 ms) para evitar "clics".
        final env = math.min(1.0, math.min(i, cuenta - 1 - i) / (sr * 0.01));
        v = math.sin(2 * math.pi * f * i / sr) * 0.6 * env;
      }

      muestras.add((v * 32767).round());
    }
  }

  final datos = muestras.length * 2;
  final b = ByteData(44 + datos);

  void texto(int pos, String s) {
    for (var i = 0; i < s.length; i++) {
      b.setUint8(pos + i, s.codeUnitAt(i));
    }
  }

  texto(0, 'RIFF');
  b.setUint32(4, 36 + datos, Endian.little);
  texto(8, 'WAVE');
  texto(12, 'fmt ');
  b.setUint32(16, 16, Endian.little);
  b.setUint16(20, 1, Endian.little);
  b.setUint16(22, 1, Endian.little);
  b.setUint32(24, sr, Endian.little);
  b.setUint32(28, sr * 2, Endian.little);
  b.setUint16(32, 2, Endian.little);
  b.setUint16(34, 16, Endian.little);
  texto(36, 'data');
  b.setUint32(40, datos, Endian.little);

  for (var i = 0; i < muestras.length; i++) {
    b.setInt16(44 + i * 2, muestras[i], Endian.little);
  }

  return b.buffer.asUint8List();
}

class InclinometroPage extends StatefulWidget {
  const InclinometroPage({super.key});

  @override
  State<InclinometroPage> createState() => _InclinometroPageState();
}

class _InclinometroPageState extends State<InclinometroPage>
    with SingleTickerProviderStateMixin {
  late final AnimationController _anim;
  StreamSubscription<AccelerometerEvent>? _sub;

  // Valor mostrado (se actualiza solo cuando el cambio es apreciable).
  double _roll = 0;
  double _pitch = 0;

  // Valor filtrado de forma continua.
  double _rollF = 0;
  double _pitchF = 0;

  double _rollOff = 0;
  double _pitchOff = 0;

  bool _primera = true;

  // Estabilidad de la medida: 0 = rápido, 1 = normal, 2 = estable.
  int _estabilidad = 2;

  double _via = 200;
  double _batalla = 380;

  // Giro de la cámara 3D (se cambia arrastrando con el dedo).
  double _azim = _kAzimInicial;

  // ---------- Aviso sonoro (Premium) ----------
  final AudioPlayer _player = AudioPlayer();
  Timer? _timerSonido;
  bool _sonido = false;
  bool _avisadoNivel = false;
  int _msDesdeBip = 0;
  late final Uint8List _bipCorto;
  late final Uint8List _bipNivel;

  // Suavizado por nivel de estabilidad: cuanto más pequeño, más estable
  // (y más lento) se mueve el nivel.
  static const List<double> _pesos = [0.07, 0.03, 0.012];

  // Cambio mínimo (en grados) para actualizar lo que se ve en pantalla.
  static const List<double> _umbrales = [0.05, 0.10, 0.15];

  void _alCambiarPremium() {
    if (!mounted) return;
    setState(() {});
    _actualizarTimerSonido();
  }

  @override
  void initState() {
    super.initState();

    _bipCorto = _generarWav([
      [1000, 70],
    ]);

    _bipNivel = _generarWav([
      [880, 120],
      [0, 60],
      [1318, 260],
    ]);

    PremiumService.instance.addListener(_alCambiarPremium);

    _cargarCalibracion();

    _anim = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 3),
    )..repeat();

    SystemChrome.setPreferredOrientations([
      DeviceOrientation.portraitUp,
    ]);

    _sub = accelerometerEventStream(
      samplingPeriod: SensorInterval.uiInterval,
    ).listen((e) {
      final r = math.atan2(-e.x, e.z) * 180 / math.pi;
      final p = math.atan2(-e.y, e.z) * 180 / math.pi;

      if (!mounted) return;

      if (_primera) {
        _rollF = r;
        _pitchF = p;
        _roll = r;
        _pitch = p;
        _primera = false;
        setState(() {});
        return;
      }

      // Si el móvil recibe golpes o vibra, la gravedad medida se aleja de
      // 9,81 m/s²: esas lecturas pesan cuatro veces menos.
      final g = math.sqrt(e.x * e.x + e.y * e.y + e.z * e.z);
      final quieto = (g - 9.81).abs() < 0.8;
      final w = _pesos[_estabilidad] * (quieto ? 1.0 : 0.25);

      _rollF += (r - _rollF) * w;
      _pitchF += (p - _pitchF) * w;

      // Solo se actualiza lo que se ve si el cambio es apreciable.
      final u = _umbrales[_estabilidad];
      var cambio = false;

      if ((_rollF - _roll).abs() > u) {
        _roll = _rollF;
        cambio = true;
      }

      if ((_pitchF - _pitch).abs() > u) {
        _pitch = _pitchF;
        cambio = true;
      }

      if (cambio) setState(() {});
    });
  }

  @override
  void dispose() {
    PremiumService.instance.removeListener(_alCambiarPremium);
    _timerSonido?.cancel();
    _player.dispose();
    _sub?.cancel();
    _anim.dispose();

    SystemChrome.setPreferredOrientations(
      DeviceOrientation.values,
    );

    super.dispose();
  }

  double get _rollC => _roll - _rollOff;
  double get _pitchC => _pitch - _pitchOff;

  bool get _estaCalibrado =>
      _rollOff != 0 || _pitchOff != 0;

  double _calzo(double grados, double distancia) {
    return math.tan(
      grados.abs() * math.pi / 180,
    ) * distancia;
  }

  // Altura (cm) que hay que levantar cada lado / extremo.
  double get _calzoDer => _rollC > _kTol ? _calzo(_rollC, _via) : 0;
  double get _calzoIzq => _rollC < -_kTol ? _calzo(_rollC, _via) : 0;
  double get _calzoTras =>
      _pitchC > _kTol ? _calzo(_pitchC, _batalla) : 0;
  double get _calzoDel =>
      _pitchC < -_kTol ? _calzo(_pitchC, _batalla) : 0;

  Color _colorPara(double grados) {
    final a = grados.abs();

    if (a <= _kTol) return Colors.green.shade600;
    if (a <= 3) return Colors.amber.shade700;

    return Colors.red.shade600;
  }

  String _detalleRoll() {
    if (_rollC.abs() <= _kTol) return tr(_tx, 'recto');
    return _rollC > 0 ? tr(_tx, 'lado_der_bajo') : tr(_tx, 'lado_izq_bajo');
  }

  String _detallePitch() {
    if (_pitchC.abs() <= _kTol) return tr(_tx, 'recto');
    return _pitchC > 0 ? tr(_tx, 'morro_alto') : tr(_tx, 'morro_bajo');
  }

  String _consejo(bool conCm) {
    final lateral = _rollC.abs() > _kTol;
    final frontal = _pitchC.abs() > _kTol;

    if (!lateral && !frontal) {
      return tr(_tx, 'nivelada_ok');
    }

    final partes = <String>[];

    if (lateral) {
      final der = _rollC > 0;
      final cm = _calzo(_rollC, _via).round();

      if (conCm) {
        partes.add(tr(_tx, der ? 'calza_der_cm' : 'calza_izq_cm', [cm]));
      } else {
        partes.add(tr(_tx, der ? 'calza_der' : 'calza_izq'));
      }
    }

    if (frontal) {
      final tras = _pitchC > 0;
      final cm = _calzo(_pitchC, _batalla).round();

      if (conCm) {
        partes.add(tr(_tx, tras ? 'calza_tras_cm' : 'calza_del_cm', [cm]));
      } else {
        partes.add(tr(_tx, tras ? 'calza_tras' : 'calza_del'));
      }
    }

    if (!conCm) {
      partes.add(tr(_tx, 'cm_premium'));
    }

    return partes.join('\n');
  }

  // ------------------------------------------------------
  // Aviso sonoro (Premium)
  // ------------------------------------------------------

  void _actualizarTimerSonido() {
    final activo = _sonido && PremiumService.instance.isPremium;

    if (activo && _timerSonido == null) {
      _msDesdeBip = 0;
      _timerSonido = Timer.periodic(
        const Duration(milliseconds: 100),
        _tickSonido,
      );
    } else if (!activo && _timerSonido != null) {
      _timerSonido?.cancel();
      _timerSonido = null;
      _avisadoNivel = false;
    }
  }

  Future<void> _reproducir(Uint8List datos) async {
    try {
      await _player.play(BytesSource(datos, mimeType: 'audio/wav'));
    } catch (_) {}
  }

  void _tickSonido(Timer t) {
    if (!mounted || _primera) return;

    final peor = math.max(_rollC.abs(), _pitchC.abs());

    // Nivelada: doble tono una sola vez.
    if (peor <= _kTol) {
      if (!_avisadoNivel) {
        _avisadoNivel = true;
        _reproducir(_bipNivel);
      }
      _msDesdeBip = 0;
      return;
    }

    // Se vuelve a armar el aviso solo si te desniveles de verdad.
    if (peor > _kTol + 0.6) {
      _avisadoNivel = false;
    } else if (_avisadoNivel) {
      return;
    }

    // Muy lejos del nivel: silencio.
    if (peor > 8) {
      _msDesdeBip = 0;
      return;
    }

    // Cuanto más cerca del nivel, más rápidos los pitidos
    // (de 1200 ms a 8° hasta 250 ms cerca de la tolerancia).
    final f = ((peor - _kTol) / (8 - _kTol)).clamp(0.0, 1.0).toDouble();
    final intervalo = 250 + 950 * f;

    _msDesdeBip += 100;

    if (_msDesdeBip >= intervalo) {
      _msDesdeBip = 0;
      _reproducir(_bipCorto);
    }
  }

  Future<void> _cambiarSonido(bool v) async {
    if (v && !await requirePremium(context)) return;
    if (!mounted) return;

    setState(() => _sonido = v);
    _actualizarTimerSonido();

    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('incl_sonido', v);
    } catch (_) {}
  }

  // ------------------------------------------------------
  // Calibración guardada en el móvil
  // ------------------------------------------------------

  Future<void> _cargarCalibracion() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final r = prefs.getDouble('incl_roll_off');
      final p = prefs.getDouble('incl_pitch_off');
      final est = prefs.getInt('incl_estabilidad');
      final son = prefs.getBool('incl_sonido');

      if (!mounted) return;

      setState(() {
        if (r != null && p != null) {
          _rollOff = r;
          _pitchOff = p;
        }

        if (est != null && est >= 0 && est <= 2) _estabilidad = est;

        _sonido = son ?? false;
      });

      _actualizarTimerSonido();
    } catch (_) {}
  }

  Future<void> _cambiarEstabilidad(int v) async {
    setState(() => _estabilidad = v);

    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt('incl_estabilidad', v);
    } catch (_) {}
  }

  Future<void> _guardarCalibracion() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setDouble('incl_roll_off', _rollOff);
      await prefs.setDouble('incl_pitch_off', _pitchOff);
    } catch (_) {}
  }

  void _calibrar() {
    setState(() {
      _roll = _rollF;
      _pitch = _pitchF;
      _rollOff = _rollF;
      _pitchOff = _pitchF;
    });
    _guardarCalibracion();
  }

  void _quitarCalibracion() {
    setState(() {
      _rollOff = 0;
      _pitchOff = 0;
    });
    _guardarCalibracion();
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final premium = PremiumService.instance.isPremium;

    final nivelado =
        _rollC.abs() <= _kTol &&
        _pitchC.abs() <= _kTol;

    final peor = math.max(
      _rollC.abs(),
      _pitchC.abs(),
    );

    final colorEstado = _colorPara(peor);

    return Scaffold(
      appBar: CamperAppBar(
        icono: Icons.straighten,
        titulo: tr(_tx, 'titulo'),
        color: const Color(0xFF4ADE80),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFFFBBF24).withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: const Color(0xFFFBBF24).withValues(alpha: 0.5),
              ),
            ),
            child: Row(
              children: [
                const Icon(Icons.local_parking, color: Color(0xFFFBBF24)),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        tr(_tx, 'nivelar_t'),
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      Text(
                        tr(_tx, 'nivelar_s'),
                        style: const TextStyle(fontSize: 12),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          if (_estaCalibrado)
            Align(
              alignment: Alignment.centerRight,
              child: Chip(
                visualDensity: VisualDensity.compact,
                avatar: Icon(Icons.tune, size: 16, color: cs.primary),
                label: Text(tr(_tx, 'calibrado')),
              ),
            ),

          // ---------- DOS RELOJES: LATERAL Y FRONTAL ----------
          Container(
            padding: const EdgeInsets.symmetric(
              vertical: 18,
              horizontal: 14,
            ),
            decoration: BoxDecoration(
              color: cs.surfaceContainerLow,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: cs.outlineVariant.withValues(alpha: 0.5),
              ),
            ),
            child: Column(
              children: [
                _EstadoChip(
                  nivelado: nivelado,
                  color: colorEstado,
                ),
                const SizedBox(height: 14),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: _Reloj(
                        titulo: tr(_tx, 'lateral'),
                        pie: _detalleRoll(),
                        grados: _rollC,
                        lateral: true,
                        anim: _anim,
                        color: _colorPara(_rollC),
                        lineColor:
                            cs.onSurface.withValues(alpha: 0.45),
                        textColor:
                            cs.onSurface.withValues(alpha: 0.65),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _Reloj(
                        titulo: tr(_tx, 'frontal'),
                        pie: _detallePitch(),
                        grados: _pitchC,
                        lateral: false,
                        anim: _anim,
                        color: _colorPara(_pitchC),
                        lineColor:
                            cs.onSurface.withValues(alpha: 0.45),
                        textColor:
                            cs.onSurface.withValues(alpha: 0.65),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  tr(_tx, 'desnivel_max', [peor.toStringAsFixed(1)]),
                  style: Theme.of(context)
                      .textTheme
                      .bodyMedium
                      ?.copyWith(
                        fontWeight: FontWeight.w600,
                        color: colorEstado,
                      ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 16),

          // ---------- VISTA 3D CON CALZOS ----------
          Container(
            padding: const EdgeInsets.fromLTRB(8, 14, 8, 10),
            decoration: BoxDecoration(
              color: cs.surfaceContainerLow,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: cs.outlineVariant.withValues(alpha: 0.5),
              ),
            ),
            child: Column(
              children: [
                Text(
                  premium ? tr(_tx, 'vista3d_calzos') : tr(_tx, 'vista3d'),
                  style: Theme.of(context).textTheme.titleSmall,
                ),
                GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onHorizontalDragUpdate: (d) {
                    setState(() => _azim += d.delta.dx * 0.012);
                  },
                  onDoubleTap: () {
                    setState(() => _azim = _kAzimInicial);
                  },
                  child: SizedBox(
                    height: 340,
                    width: double.infinity,
                    child: CustomPaint(
                      painter: Vehiculo3DPainter(
                        anim: _anim,
                        roll: _rollC,
                        pitch: _pitchC,
                        via: _via,
                        batalla: _batalla,
                        calzoDI: _calzoDel + _calzoIzq,
                        calzoDD: _calzoDel + _calzoDer,
                        calzoTI: _calzoTras + _calzoIzq,
                        calzoTD: _calzoTras + _calzoDer,
                        mostrarCalzos: premium,
                        azim: _azim,
                        color: colorEstado,
                        lineColor:
                            cs.onSurface.withValues(alpha: 0.45),
                        textColor:
                            cs.onSurface.withValues(alpha: 0.65),
                      ),
                    ),
                  ),
                ),
                Text(
                  tr(_tx, 'arrastra'),
                  style: Theme.of(context).textTheme.bodySmall,
                  textAlign: TextAlign.center,
                ),
                if (!premium)
                  _BandaPremium(
                    texto: tr(_tx, 'banda'),
                  ),
              ],
            ),
          ),

          const SizedBox(height: 6),

          Text(
            premium ? tr(_tx, 'nota_prem') : tr(_tx, 'nota_free'),
            style: Theme.of(context).textTheme.bodySmall,
          ),

          const SizedBox(height: 12),

          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: _TarjetaAngulo(
                  titulo: tr(_tx, 'frontal'),
                  grados: _pitchC,
                  detalle: _detallePitch(),
                  color: _colorPara(_pitchC),
                  calzo: _calzoTras + _calzoDel,
                  conCm: premium,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _TarjetaAngulo(
                  titulo: tr(_tx, 'lateral'),
                  grados: _rollC,
                  detalle: _detalleRoll(),
                  color: _colorPara(_rollC),
                  calzo: _calzoDer + _calzoIzq,
                  conCm: premium,
                ),
              ),
            ],
          ),

          const SizedBox(height: 12),

          AnimatedContainer(
            duration: const Duration(milliseconds: 300),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: (nivelado ? Colors.green : cs.primary)
                  .withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: (nivelado ? Colors.green : cs.primary)
                    .withValues(alpha: 0.35),
              ),
            ),
            child: Row(
              children: [
                Icon(
                  nivelado
                      ? Icons.check_circle
                      : Icons.build_circle_outlined,
                  color: nivelado
                      ? Colors.green.shade600
                      : cs.primary,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    _consejo(premium),
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 12),

          // ---------- AVISO SONORO (PREMIUM) ----------
          Container(
            decoration: BoxDecoration(
              color: cs.surfaceContainerLow,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: cs.outlineVariant.withValues(alpha: 0.5),
              ),
            ),
            child: SwitchListTile(
              secondary: Icon(
                premium ? Icons.volume_up : Icons.lock_outline,
                color: const Color(0xFFFBBF24),
              ),
              title: Text(
                tr(_tx, 'sonido'),
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              subtitle: Text(tr(_tx, 'sonido_ayuda')),
              value: premium && _sonido,
              onChanged: _cambiarSonido,
            ),
          ),

          const SizedBox(height: 16),

          Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  onPressed: _calibrar,
                  icon: const Icon(Icons.adjust),
                  label: Text(tr(_tx, 'calibrar')),
                ),
              ),
              const SizedBox(width: 12),
              OutlinedButton(
                onPressed: _quitarCalibracion,
                child: Text(tr(_tx, 'quitar_calib')),
              ),
            ],
          ),

          const SizedBox(height: 6),

          Text(
            tr(_tx, 'calib_ayuda', [_kTol.toStringAsFixed(0)]),
            style: Theme.of(context).textTheme.bodySmall,
          ),

          const SizedBox(height: 16),

          Text(
            tr(_tx, 'estab'),
            style: Theme.of(context).textTheme.titleSmall,
          ),

          const SizedBox(height: 8),

          SegmentedButton<int>(
            segments: [
              ButtonSegment(value: 0, label: Text(tr(_tx, 'rapido'))),
              ButtonSegment(value: 1, label: Text(tr(_tx, 'normal'))),
              ButtonSegment(value: 2, label: Text(tr(_tx, 'estable'))),
            ],
            selected: {_estabilidad},
            onSelectionChanged: (s) => _cambiarEstabilidad(s.first),
          ),

          const SizedBox(height: 6),

          Text(
            tr(_tx, 'estab_ayuda'),
            style: Theme.of(context).textTheme.bodySmall,
          ),

          const Divider(height: 32),

          Text(
            tr(_tx, 'medidas'),
            style: Theme.of(context).textTheme.titleSmall,
          ),

          const SizedBox(height: 4),

          _Deslizador(
            etiqueta: tr(_tx, 'via'),
            valor: _via,
            min: 140,
            max: 260,
            onChanged: (v) => setState(() => _via = v),
          ),

          _Deslizador(
            etiqueta: tr(_tx, 'ejes'),
            valor: _batalla,
            min: 250,
            max: 500,
            onChanged: (v) => setState(() => _batalla = v),
          ),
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

// ======================================================
// ESTADO DE NIVELACIÓN
// ======================================================

class _EstadoChip extends StatelessWidget {
  const _EstadoChip({
    required this.nivelado,
    required this.color,
  });

  final bool nivelado;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      padding: const EdgeInsets.symmetric(
        horizontal: 16,
        vertical: 8,
      ),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: color.withValues(alpha: 0.35),
        ),
      ),
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 250),
        transitionBuilder: (child, anim) {
          return FadeTransition(
            opacity: anim,
            child: ScaleTransition(
              scale: anim,
              child: child,
            ),
          );
        },
        child: Row(
          key: ValueKey(nivelado),
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              nivelado
                  ? Icons.check_circle
                  : Icons.warning_amber_rounded,
              color: color,
            ),
            const SizedBox(width: 8),
            Text(
              nivelado ? tr(_tx, 'nivelada') : tr(_tx, 'desnivelada'),
              style: Theme.of(context)
                  .textTheme
                  .titleMedium
                  ?.copyWith(
                    color: color,
                    fontWeight: FontWeight.w700,
                  ),
            ),
          ],
        ),
      ),
    );
  }
}

// ======================================================
// TARJETA DE ÁNGULO (datos; el dibujo es el reloj y la vista 3D)
// ======================================================

class _TarjetaAngulo extends StatelessWidget {
  const _TarjetaAngulo({
    required this.titulo,
    required this.grados,
    required this.detalle,
    required this.color,
    required this.calzo,
    required this.conCm,
  });

  final String titulo;
  final double grados;
  final String detalle;
  final Color color;
  final double calzo;
  final bool conCm;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    final pct =
        math.tan(grados.abs() * math.pi / 180) * 100;

    final textoCalzo = calzo > 0
        ? (conCm
            ? tr(_tx, 'calzo_cm', [calzo.round()])
            : tr(_tx, 'necesita'))
        : tr(_tx, 'sin_calzo');

    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: cs.surfaceContainerLow,
        border: Border.all(color: color, width: 2),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            titulo,
            style: Theme.of(context).textTheme.labelLarge,
          ),
          const SizedBox(height: 4),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(
                '${grados.abs().toStringAsFixed(1)}°',
                style: Theme.of(context)
                    .textTheme
                    .headlineMedium
                    ?.copyWith(
                      color: color,
                      fontWeight: FontWeight.w700,
                    ),
              ),
              const SizedBox(width: 6),
              Text(
                '${pct.toStringAsFixed(1)}%',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ),
          const SizedBox(height: 2),
          Text(
            detalle,
            style: Theme.of(context).textTheme.bodyMedium,
          ),
          const SizedBox(height: 8),
          Text(
            textoCalzo,
            style: Theme.of(context)
                .textTheme
                .titleSmall
                ?.copyWith(color: color),
          ),
        ],
      ),
    );
  }
}

// ======================================================
// DESLIZADORES
// ======================================================

class _Deslizador extends StatelessWidget {
  const _Deslizador({
    required this.etiqueta,
    required this.valor,
    required this.min,
    required this.max,
    required this.onChanged,
  });

  final String etiqueta;
  final double valor;
  final double min;
  final double max;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        SizedBox(
          width: 135,
          child: Text(
            '$etiqueta\n${valor.round()} cm',
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ),
        Expanded(
          child: Slider(
            value: valor,
            min: min,
            max: max,
            divisions: (max - min).round() ~/ 5,
            onChanged: onChanged,
          ),
        ),
      ],
    );
  }
}

// ======================================================
// RELOJ DE INCLINACIÓN (lateral = vista trasera, frontal = vista lateral)
// ======================================================

class _Reloj extends StatelessWidget {
  const _Reloj({
    required this.titulo,
    required this.pie,
    required this.grados,
    required this.lateral,
    required this.anim,
    required this.color,
    required this.lineColor,
    required this.textColor,
  });

  final String titulo;
  final String pie;
  final double grados;
  final bool lateral;
  final Animation<double> anim;
  final Color color;
  final Color lineColor;
  final Color textColor;

  @override
  Widget build(BuildContext context) {
    final nivelado = grados.abs() <= _kTol;

    return Column(
      children: [
        Text(
          titulo,
          style: Theme.of(context).textTheme.labelLarge,
        ),
        const SizedBox(height: 6),
        AspectRatio(
          aspectRatio: 1,
          child: CustomPaint(
            painter: _RelojPainter(
              anim: anim,
              grados: grados,
              lateral: lateral,
              color: color,
              lineColor: lineColor,
              textColor: textColor,
              nivelado: nivelado,
            ),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          '${grados.abs().toStringAsFixed(1)}°',
          style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                color: color,
                fontWeight: FontWeight.w700,
              ),
        ),
        Text(
          pie,
          style: Theme.of(context).textTheme.bodySmall,
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 2),
        Text(
          lateral ? tr(_tx, 'vista_trasera') : tr(_tx, 'frente_flecha'),
          style: Theme.of(context)
              .textTheme
              .labelSmall
              ?.copyWith(color: textColor),
        ),
      ],
    );
  }
}

class _RelojPainter extends CustomPainter {
  _RelojPainter({
    required this.anim,
    required this.grados,
    required this.lateral,
    required this.color,
    required this.lineColor,
    required this.textColor,
    required this.nivelado,
  }) : super(repaint: anim);

  final Animation<double> anim;
  final double grados;
  final bool lateral;
  final Color color;
  final Color lineColor;
  final Color textColor;
  final bool nivelado;

  // La escala cubre ±10°
  static const double maxDeg = 10;

  // Grados de dibujo por cada grado real (±10° real = ±45° en el reloj)
  static const double vis = 4.5;

  static const double _rad = math.pi / 180;

  void _texto(Canvas canvas, String s, Offset o, double size) {
    final tp = TextPainter(
      text: TextSpan(
        text: s,
        style: TextStyle(
          color: textColor,
          fontSize: size,
          fontWeight: FontWeight.w600,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();

    tp.paint(canvas, o - Offset(tp.width / 2, tp.height / 2));
  }

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.shortestSide / 2 - 3;
    final u = r / 76; // unidad de dibujo
    final rs = r - 9 * u; // radio del arco de escala
    final t = anim.value;

    // Fondo y borde
    canvas.drawCircle(
      c,
      r,
      Paint()..color = lineColor.withValues(alpha: 0.06),
    );

    canvas.drawCircle(
      c,
      r,
      Paint()
        ..color = nivelado ? color : lineColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );

    // Ondas cuando está nivelado
    if (nivelado) {
      for (var i = 0; i < 2; i++) {
        final fase = (t + i * 0.5) % 1.0;

        canvas.drawCircle(
          c,
          r * (0.55 + 0.45 * fase),
          Paint()
            ..color = color.withValues(alpha: (1 - fase) * 0.25)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2,
        );
      }
    }

    // Franjas de color de la escala: verde, amarillo y rojo
    final arco = Rect.fromCircle(center: c, radius: rs);

    void banda(double hastaDeg, Color col) {
      final a = hastaDeg * vis * _rad;

      canvas.drawArc(
        arco,
        -math.pi / 2 - a,
        2 * a,
        false,
        Paint()
          ..color = col
          ..style = PaintingStyle.stroke
          ..strokeWidth = 6 * u,
      );
    }

    banda(maxDeg, Colors.red.shade600.withValues(alpha: 0.85));
    banda(3, Colors.amber.shade700);
    banda(_kTol, Colors.green.shade600);

    // Marcas y números
    final marca = Paint()
      ..color = lineColor
      ..strokeWidth = 1.2;

    for (var d = -10; d <= 10; d++) {
      final mayor = d % 5 == 0;
      final a = d * vis * _rad;
      final dir = Offset(math.sin(a), -math.cos(a));

      canvas.drawLine(
        c + dir * (rs - 4 * u),
        c + dir * (rs - (mayor ? 12 : 8) * u),
        marca,
      );
    }

    for (final d in const [-10, -5, 0, 5, 10]) {
      final a = d * vis * _rad;
      final dir = Offset(math.sin(a), -math.cos(a));

      _texto(
        canvas,
        '${d.abs()}',
        c + dir * (rs - 22 * u),
        math.max(8.0, 9 * u),
      );
    }

    // Horizontal real (fija), al nivel del suelo del dibujo
    final suelo = lateral ? 31.0 : 21.0;
    final ref = Paint()
      ..color = textColor
      ..strokeWidth = 1.2;
    final mitad = 58 * u;

    for (var x = -mitad; x < mitad; x += 8 * u) {
      canvas.drawLine(
        Offset(c.dx + x, c.dy + suelo * u),
        Offset(c.dx + math.min(x + 4 * u, mitad), c.dy + suelo * u),
        ref,
      );
    }

    // Ángulo de giro del dibujo (positivo = sentido horario)
    final g = grados.clamp(-maxDeg, maxDeg).toDouble();
    final ap = g * vis * _rad;

    // Silueta de la autocaravana, girada
    canvas.save();
    canvas.translate(c.dx, c.dy);
    canvas.rotate(ap);
    canvas.scale(u);

    if (lateral) {
      _vistaTrasera(canvas);
    } else {
      _vistaLateral(canvas);
    }

    canvas.restore();

    // Puntero sobre la escala
    canvas.save();
    canvas.translate(c.dx, c.dy);
    canvas.rotate(ap);

    final tri = Path()
      ..moveTo(0, -(rs - 5 * u))
      ..lineTo(-5 * u, -(rs + 7 * u))
      ..lineTo(5 * u, -(rs + 7 * u))
      ..close();

    canvas.drawPath(tri, Paint()..color = color);
    canvas.drawPath(
      tri,
      Paint()
        ..color = Colors.white.withValues(alpha: 0.85)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2,
    );

    canvas.restore();
  }

  // Autocaravana vista por detrás (unidades de dibujo, centro en 0,0)
  void _vistaTrasera(Canvas canvas) {
    final blanco = Paint()..color = const Color(0xFFF8FAFC);
    final borde = Paint()
      ..color = const Color(0xFFCBD5E1)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6;

    // Placa solar en el techo
    final panel = RRect.fromRectAndRadius(
      const Rect.fromLTRB(-19, -37, 19, -31),
      const Radius.circular(1.5),
    );
    canvas.drawRRect(panel, Paint()..color = const Color(0xFF2A5C8F));
    canvas.drawRRect(
      panel,
      Paint()
        ..color = const Color(0xFFE2E8F0)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1,
    );

    // Ruedas (detrás de la carrocería)
    for (final x in const [-31.0, 22.0]) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTRB(x, 13, x + 9, 31),
          const Radius.circular(3),
        ),
        Paint()..color = const Color(0xFF0B1220),
      );
    }

    // Carrocería
    final cuerpo = RRect.fromRectAndRadius(
      const Rect.fromLTRB(-26, -31, 26, 16),
      const Radius.circular(8),
    );
    canvas.drawRRect(cuerpo, blanco);
    canvas.drawRRect(cuerpo, borde);

    // Ventana trasera
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTRB(-17, -23, 17, -5),
        const Radius.circular(4),
      ),
      Paint()..color = const Color(0xFF1E293B),
    );

    // Pilotos
    for (final x in const [-24.0, 19.0]) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTRB(x, 3, x + 5, 12),
          const Radius.circular(1.5),
        ),
        Paint()..color = const Color(0xFFE44E57),
      );
    }

    // Matrícula
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTRB(-9, 5, 9, 11),
        const Radius.circular(1.5),
      ),
      Paint()..color = const Color(0xFFC9D1DA),
    );

    // Parachoques
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTRB(-27, 13, 27, 20),
        const Radius.circular(3),
      ),
      Paint()..color = const Color(0xFF94A3B8),
    );
  }

  // Autocaravana vista de lado, con el frente a la izquierda
  void _vistaLateral(Canvas canvas) {
    final blanco = Paint()..color = const Color(0xFFF8FAFC);
    final borde = Paint()
      ..color = const Color(0xFFCBD5E1)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..strokeJoin = StrokeJoin.round;
    final cristal = Paint()..color = const Color(0xFF1E293B);

    // Placa solar en el techo
    final panel = RRect.fromRectAndRadius(
      const Rect.fromLTRB(-4, -27, 36, -22),
      const Radius.circular(1.5),
    );
    canvas.drawRRect(panel, Paint()..color = const Color(0xFF2A5C8F));
    canvas.drawRRect(
      panel,
      Paint()
        ..color = const Color(0xFFE2E8F0)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1,
    );

    // Carrocería
    final cuerpo = Path()
      ..moveTo(-44, 13)
      ..lineTo(-44, 3)
      ..quadraticBezierTo(-44, -4, -37, -5)
      ..lineTo(-28, -5)
      ..lineTo(-18, -22)
      ..lineTo(40, -22)
      ..quadraticBezierTo(44, -22, 44, -18)
      ..lineTo(44, 13)
      ..close();

    canvas.drawPath(cuerpo, blanco);
    canvas.drawPath(cuerpo, borde);

    // Ventanas
    final cabina = Path()
      ..moveTo(-26, -6)
      ..lineTo(-18, -19.5)
      ..lineTo(-9, -19.5)
      ..lineTo(-9, -6)
      ..close();
    canvas.drawPath(cabina, cristal);

    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTRB(1, -18, 17, -7),
        const Radius.circular(3),
      ),
      cristal,
    );

    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTRB(26, -18, 38, -9),
        const Radius.circular(3),
      ),
      cristal,
    );

    // Faro delantero
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTRB(-45, 0, -41, 5),
        const Radius.circular(1.5),
      ),
      Paint()..color = const Color(0xFFFDE68A),
    );

    // Ruedas
    for (final x in const [-27.0, 28.0]) {
      canvas.drawCircle(
        Offset(x, 14),
        7,
        Paint()..color = const Color(0xFF0B1220),
      );
      canvas.drawCircle(
        Offset(x, 14),
        3.5,
        Paint()..color = const Color(0xFFC9D1DA),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _RelojPainter old) {
    return old.grados != grados ||
        old.lateral != lateral ||
        old.color != color ||
        old.nivelado != nivelado;
  }
}

// ======================================================
// MOTOR 3D MÍNIMO
// ======================================================
//
// Sistema del vehículo (cm): X = derecha, Y = arriba, Z = delante.
// El origen es el centro del suelo bajo la autocaravana.
// La autocaravana y el suelo se inclinan juntos respecto a la
// horizontal real (línea discontinua), que se queda fija.

class _V3 {
  const _V3(this.x, this.y, this.z);

  final double x;
  final double y;
  final double z;

  _V3 operator -(_V3 o) => _V3(x - o.x, y - o.y, z - o.z);

  double dot(_V3 o) => x * o.x + y * o.y + z * o.z;
}

/// Cara plana con su normal exterior (en el sistema del vehículo).
class _Cara {
  const _Cara(this.pts, this.n, this.color, {this.borde});

  final List<_V3> pts;
  final _V3 n;
  final Color color;
  final Color? borde;
}

class _Rueda {
  const _Rueda(this.x, this.z, this.calzo);

  final double x;
  final double z;

  /// Centímetros que hay que levantar esta rueda.
  final double calzo;
}

/// Convierte un punto del mundo (x derecha, y arriba, z delante, en cm,
/// con la autocaravana en el origen y sin inclinar) en un punto de pantalla.
typedef Proy3 = Offset Function(double x, double y, double z);

/// Permite dibujar algo propio sobre la escena 3D.
typedef DecoracionEscena = void Function(Canvas canvas, Proy3 proyectar);

class Vehiculo3DPainter extends CustomPainter {
  Vehiculo3DPainter({
    required this.anim,
    required this.roll,
    required this.pitch,
    required this.via,
    required this.batalla,
    required this.calzoDI,
    required this.calzoDD,
    required this.calzoTI,
    required this.calzoTD,
    required this.mostrarCalzos,
    required this.azim,
    required this.color,
    required this.lineColor,
    required this.textColor,
    this.modoSolar = false,
    this.alFondo,
    this.alFrente,
  }) : super(repaint: anim);

  final Animation<double> anim;
  final double roll;
  final double pitch;
  final double via;
  final double batalla;

  // Calzo (cm) de cada rueda: Delantera/Trasera + Izquierda/Derecha.
  final double calzoDI;
  final double calzoDD;
  final double calzoTI;
  final double calzoTD;

  /// Premium: dibuja los calzos y sus centímetros.
  final bool mostrarCalzos;

  final double azim;
  final Color color;
  final Color lineColor;
  final Color textColor;

  /// Modo "orientación solar": sin suelo cuadriculado, sin sol decorativo
  /// y sin calzos. La autocaravana se ve girar según el rumbo (azim).
  final bool modoSolar;

  /// Se dibuja después del suelo y antes de la autocaravana.
  final DecoracionEscena? alFondo;

  /// Se dibuja encima de todo.
  final DecoracionEscena? alFrente;

  Offset _pw3(double x, double y, double z) => _pw(_V3(x, y, z));

  static const double _exag = 2.5;

  // Cámara
  static const double _elev = 0.44; // ≈ 25°
  static const double _dist = 2200;
  static const double _objY = 130;

  // Medidas fijas (cm)
  static const double _radio = 38;
  static const double _ancho = 20;
  static const double _suelo = 45;

  static const Color _tinta = Color(0xFF0B1220);
  static const Color _blanco = Color(0xFFF8FAFC);
  static const Color _gris = Color(0xFFC9D1DA);
  static const Color _cristal = Color(0xFF1B2638);
  static const Color _solColor = Color(0xFFFBBF24);

  // Valores calculados en cada pintado
  late double _cr, _sr, _cp, _sp;
  late double _ca, _sa, _ce, _se;
  late double _k, _cx, _cy;

  double get _zf => batalla / 2 + 90;
  double get _zr => -(batalla / 2 + 140);
  double get _hw => via / 2 - 10;

  void _preparar(Size size) {
    double ang(double deg) =>
        (deg * _exag).clamp(-14.0, 14.0).toDouble() *
        math.pi /
        180;

    // Roll > 0: lado derecho bajo. Pitch > 0: morro alto.
    final tr = -ang(roll);
    final tp = -ang(pitch);

    _cr = math.cos(tr);
    _sr = math.sin(tr);
    _cp = math.cos(tp);
    _sp = math.sin(tp);

    _ca = math.cos(azim);
    _sa = math.sin(azim);
    _ce = math.cos(_elev);
    _se = math.sin(_elev);

    final largo = batalla + 230;
    final ext = math.sqrt(
      math.pow(largo + 110, 2) + math.pow(via + 40, 2),
    );

    _k = size.width * 0.82 / ext;
    _cx = size.width / 2;
    _cy = size.height * 0.56;
  }

  // Inclinación del vehículo (roll alrededor de Z, pitch alrededor de X).
  _V3 _tilt(_V3 v) {
    final x1 = v.x * _cr - v.y * _sr;
    final y1 = v.x * _sr + v.y * _cr;
    final y2 = y1 * _cp - v.z * _sp;
    final z2 = y1 * _sp + v.z * _cp;

    return _V3(x1, y2, z2);
  }

  // Giro de cámara (azimut y elevación), sin traslación.
  _V3 _rotCam(_V3 q) {
    final x1 = q.x * _ca + q.z * _sa;
    final z1 = -q.x * _sa + q.z * _ca;
    final y2 = q.y * _ce + z1 * _se;
    final z2 = -q.y * _se + z1 * _ce;

    return _V3(x1, y2, z2);
  }

  _V3 _cam(_V3 w) => _rotCam(_V3(w.x, w.y - _objY, w.z));

  Offset _proy(_V3 c) {
    final s = _dist / (_dist + c.z);

    return Offset(_cx + c.x * _k * s, _cy - c.y * _k * s);
  }

  /// Punto del vehículo → pantalla.
  Offset _pv(_V3 v) => _proy(_cam(_tilt(v)));

  /// Punto del mundo (sin inclinar) → pantalla.
  Offset _pw(_V3 w) => _proy(_cam(w));

  double _prof(List<_V3> pts) {
    var s = 0.0;

    for (final p in pts) {
      s += _cam(_tilt(p)).z;
    }

    return s / pts.length;
  }

  void _pintar(Canvas canvas, _Cara cara) {
    final c0 = _cam(_tilt(cara.pts[0]));
    final nc = _rotCam(_tilt(cara.n));

    // Solo se dibujan las caras que miran a la cámara.
    if (nc.dot(_V3(0, 0, -_dist) - c0) <= 0) return;

    final ruta = Path();

    for (var i = 0; i < cara.pts.length; i++) {
      final o = _pv(cara.pts[i]);

      if (i == 0) {
        ruta.moveTo(o.dx, o.dy);
      } else {
        ruta.lineTo(o.dx, o.dy);
      }
    }

    ruta.close();

    final luz = nc.x * -0.4 + nc.y * 0.65 + nc.z * -0.65;
    final sombra = 0.68 + 0.32 * math.max(0.0, luz);
    final relleno = Color.lerp(Colors.black, cara.color, sombra)!;

    canvas.drawPath(ruta, Paint()..color = relleno);

    canvas.drawPath(
      ruta,
      Paint()
        ..color = cara.borde ?? relleno
        ..style = PaintingStyle.stroke
        ..strokeWidth = cara.borde != null ? 1.4 : 0.8
        ..strokeJoin = StrokeJoin.round,
    );
  }

  void _texto(
    Canvas canvas,
    String s,
    Offset o, {
    double size = 11,
  }) {
    final tp = TextPainter(
      text: TextSpan(
        text: s,
        style: TextStyle(
          color: textColor,
          fontSize: size,
          fontWeight: FontWeight.w600,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();

    tp.paint(canvas, o - Offset(tp.width / 2, tp.height / 2));
  }

  void _chip(
    Canvas canvas,
    Offset centro,
    String texto,
    Color fondo,
    Color letra,
  ) {
    final tp = TextPainter(
      text: TextSpan(
        text: texto,
        style: TextStyle(
          color: letra,
          fontSize: 12.5,
          fontWeight: FontWeight.w800,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();

    final r = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: centro,
        width: tp.width + 16,
        height: tp.height + 8,
      ),
      const Radius.circular(10),
    );

    canvas.drawRRect(
      r.shift(const Offset(0, 1.5)),
      Paint()..color = Colors.black.withValues(alpha: 0.28),
    );

    canvas.drawRRect(r, Paint()..color = fondo);

    canvas.drawRRect(
      r,
      Paint()
        ..color = Colors.white.withValues(alpha: 0.9)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5,
    );

    tp.paint(canvas, centro - Offset(tp.width / 2, tp.height / 2));
  }

  void _raya(Canvas canvas, Offset a, Offset b, Paint p) {
    final d = b - a;
    final n = (d.distance / 8).floor();

    if (n < 1) {
      canvas.drawLine(a, b, p);
      return;
    }

    for (var i = 0; i < n; i += 2) {
      canvas.drawLine(a + d * (i / n), a + d * ((i + 1) / n), p);
    }
  }

  // ------------------------------------------------------
  // PINTADO
  // ------------------------------------------------------

  @override
  void paint(Canvas canvas, Size size) {
    _preparar(size);

    canvas.save();
    canvas.clipRect(Offset.zero & size);

    if (!modoSolar) _sol(canvas, size);
    _dibujarSuelo(canvas);
    alFondo?.call(canvas, _pw3);

    final ruedas = <_Rueda>[
      _Rueda(-via / 2, batalla / 2, calzoDI),
      _Rueda(via / 2, batalla / 2, calzoDD),
      _Rueda(-via / 2, -batalla / 2, calzoTI),
      _Rueda(via / 2, -batalla / 2, calzoTD),
    ];

    double profRueda(_Rueda r) =>
        _cam(_tilt(_V3(r.x, 0, r.z))).z;

    // De lejos a cerca.
    int lejosACerca(_Rueda a, _Rueda b) =>
        profRueda(b).compareTo(profRueda(a));

    // Ruedas del lado que no ve la cámara: van detrás de la carrocería.
    final lejanas = ruedas.where((r) => r.x * _sa <= 0).toList()
      ..sort(lejosACerca);
    final cercanas = ruedas.where((r) => r.x * _sa > 0).toList()
      ..sort(lejosACerca);

    for (final r in lejanas) {
      for (final c in _carasRueda(r.x, r.z)) {
        _pintar(canvas, c);
      }
    }

    final cuerpo = _carroceria()
      ..sort((a, b) => _prof(b.pts).compareTo(_prof(a.pts)));

    for (final c in cuerpo) {
      _pintar(canvas, c);
    }

    for (final c in _detalles()) {
      _pintar(canvas, c);
    }

    _panel(canvas);

    for (final r in cercanas) {
      for (final c in _carasRueda(r.x, r.z)) {
        _pintar(canvas, c);
      }
    }

    // Calzos y etiquetas (solo Premium)
    if (mostrarCalzos) {
      final conCalzo = ruedas.where((r) => r.calzo > 0).toList()
        ..sort(lejosACerca);

      for (final r in conCalzo) {
        _dibujarCalzo(canvas, r);
      }

      for (final r in ruedas) {
        _etiqueta(canvas, r);
      }
    }

    alFrente?.call(canvas, _pw3);

    canvas.restore();
  }

  // SOL (fijo en el cielo)

  void _sol(Canvas canvas, Size size) {
    final t = anim.value;
    final c = Offset(size.width * 0.12, size.height * 0.11);
    const r = 13.0;
    final pulso = 0.5 + 0.5 * math.sin(t * 2 * math.pi);

    canvas.drawCircle(
      c,
      r * (1.8 + 0.25 * pulso),
      Paint()..color = _solColor.withValues(alpha: 0.18),
    );

    final rayo = Paint()
      ..color = _solColor
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round;

    for (var i = 0; i < 8; i++) {
      final a = (i / 8 + t * 0.25) * 2 * math.pi;
      final dir = Offset(math.cos(a), math.sin(a));

      canvas.drawLine(c + dir * (r + 3), c + dir * (r + 12), rayo);
    }

    canvas.drawCircle(c, r, Paint()..color = const Color(0xFFFFD34D));
  }

  // SUELO, SOMBRA, HORIZONTAL Y FLECHA "FRENTE"

  void _dibujarSuelo(Canvas canvas) {
    final xm = via / 2 + 95;
    final z0 = _zr - 60;
    final z1 = _zf + 130;

    Path poligono(List<_V3> pts, Offset Function(_V3) f) {
      final p = Path();

      for (var i = 0; i < pts.length; i++) {
        final o = f(pts[i]);

        if (i == 0) {
          p.moveTo(o.dx, o.dy);
        } else {
          p.lineTo(o.dx, o.dy);
        }
      }

      return p..close();
    }

    final esquinas = [
      _V3(-xm, 0, z0),
      _V3(xm, 0, z0),
      _V3(xm, 0, z1),
      _V3(-xm, 0, z1),
    ];

    final ruta = poligono(esquinas, _pv);

    if (!modoSolar) {

    canvas.drawPath(
      ruta,
      Paint()..color = lineColor.withValues(alpha: 0.10),
    );

    final rejilla = Paint()
      ..color = lineColor.withValues(alpha: 0.14)
      ..strokeWidth = 1;

    for (var x = (-xm / 100).ceil() * 100.0; x < xm; x += 100) {
      canvas.drawLine(
        _pv(_V3(x, 0, z0)),
        _pv(_V3(x, 0, z1)),
        rejilla,
      );
    }

    for (var z = (z0 / 100).ceil() * 100.0; z < z1; z += 100) {
      canvas.drawLine(
        _pv(_V3(-xm, 0, z)),
        _pv(_V3(xm, 0, z)),
        rejilla,
      );
    }

    // Borde del suelo: color según el estado
    canvas.drawPath(
      ruta,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5
        ..strokeJoin = StrokeJoin.round,
    );

    }

    // Sombra bajo la autocaravana
    final sombra = poligono([
      _V3(-_hw - 6, 0, _zr + 15),
      _V3(_hw + 6, 0, _zr + 15),
      _V3(_hw + 6, 0, _zf - 5),
      _V3(-_hw - 6, 0, _zf - 5),
    ], _pv);

    canvas.drawPath(
      sombra,
      Paint()..color = Colors.black.withValues(alpha: 0.22),
    );

    if (!modoSolar) {
    // Horizontal real (fija)
    final ref = Paint()
      ..color = textColor
      ..strokeWidth = 1.3;

    final mundo = [
      _V3(-xm, 0, z0),
      _V3(xm, 0, z0),
      _V3(xm, 0, z1),
      _V3(-xm, 0, z1),
    ];

    for (var i = 0; i < 4; i++) {
      _raya(canvas, _pw(mundo[i]), _pw(mundo[(i + 1) % 4]), ref);
    }

    }

    // Flecha "Frente" sobre el suelo
    final flecha = poligono([
      _V3(-18, 0, _zf + 50),
      _V3(18, 0, _zf + 50),
      _V3(0, 0, _zf + 95),
    ], _pv);

    canvas.drawPath(
      flecha,
      Paint()..color = lineColor.withValues(alpha: 0.7),
    );

    _texto(canvas, tr(_tx, 'frente'), _pv(_V3(0, 0, _zf + 115)));
  }

  // ------------------------------------------------------
  // CARROCERÍA (perfil del logo extruido a lo ancho)
  // ------------------------------------------------------

  // Coordenadas del logo (1024 px) → (z, y) en cm.
  // Devuelve Offset(z, y).
  Offset _lg(double x, double y) {
    final sc = (_zf - _zr) / 866;

    return Offset(
      _zf - (x - 52) * sc,
      _suelo + (655 - y) * sc,
    );
  }

  List<Offset> _perfil() {
    final pts = <Offset>[_lg(52, 655)];

    void l(double x, double y) => pts.add(_lg(x, y));

    void q(double cx, double cy, double x, double y) {
      final p0 = pts.last;
      final c = _lg(cx, cy);
      final p1 = _lg(x, y);

      for (var i = 1; i <= 4; i++) {
        final t = i / 4;
        final a = (1 - t) * (1 - t);
        final b = 2 * (1 - t) * t;
        final d = t * t;

        pts.add(
          Offset(
            a * p0.dx + b * c.dx + d * p1.dx,
            a * p0.dy + b * c.dy + d * p1.dy,
          ),
        );
      }
    }

    l(52, 625);
    q(52, 598, 100, 586);
    l(190, 546);
    l(262, 462);
    l(262, 440);
    l(165, 440);
    q(140, 436, 140, 405);
    l(140, 382);
    q(140, 300, 235, 284);
    l(470, 284);
    l(860, 292);
    q(918, 295, 918, 350);
    l(918, 655);

    return pts;
  }

  List<_Cara> _carroceria() {
    final p = _perfil();
    final n = p.length;
    final hw = _hw;
    const r = 12.0;
    final caras = <_Cara>[];

    var area = 0.0;

    for (var i = 0; i < n; i++) {
      final a = p[i];
      final b = p[(i + 1) % n];

      area += a.dx * b.dy - b.dx * a.dy;
    }

    final ccw = area > 0;

    // Normal exterior de cada arista: Offset(nz, ny)
    final en = <Offset>[];

    for (var i = 0; i < n; i++) {
      final a = p[i];
      final b = p[(i + 1) % n];
      final dz = b.dx - a.dx;
      final dy = b.dy - a.dy;
      final len = math.sqrt(dz * dz + dy * dy);

      if (len < 1e-6) {
        en.add(const Offset(0, 1));
        continue;
      }

      var nz = dy / len;
      var ny = -dz / len;

      if (!ccw) {
        nz = -nz;
        ny = -ny;
      }

      en.add(Offset(nz, ny));
    }

    // Normal y radio de redondeo en cada vértice
    // (sin redondeo en los bajos).
    final vn = <Offset>[];
    final rad = <double>[];

    for (var i = 0; i < n; i++) {
      final a = en[(i - 1 + n) % n];
      final b = en[i];
      final sum = a + b;
      final len = sum.distance;
      final v = len < 1e-6 ? b : sum / len;

      vn.add(v);
      rad.add(r * (v.dy + 0.7).clamp(0.0, 1.0).toDouble());
    }

    const ang = [0.0, 0.5236, 1.0472, 1.5708];

    _V3 pt(int i, double th, double s) {
      final k = i % n;
      final inw = rad[k] * (1 - math.cos(th));

      return _V3(
        s * (hw - rad[k] + rad[k] * math.sin(th)),
        p[k].dy - vn[k].dy * inw,
        p[k].dx - vn[k].dx * inw,
      );
    }

    // Laterales planos (perfil recogido por el redondeo)
    for (final s in const [-1.0, 1.0]) {
      caras.add(
        _Cara(
          [for (var i = 0; i < n; i++) pt(i, ang[3], s)],
          _V3(s, 0, 0),
          _blanco,
          borde: const Color(0xFF9AA5B1),
        ),
      );
    }

    for (var i = 0; i < n; i++) {
      final e = en[i];

      // Franja central (techo, frente, trasera, bajos)
      caras.add(
        _Cara(
          [
            pt(i, 0, -1),
            pt(i, 0, 1),
            pt(i + 1, 0, 1),
            pt(i + 1, 0, -1),
          ],
          _V3(0, e.dy, e.dx),
          _blanco,
        ),
      );

      // Aristas redondeadas
      for (final s in const [-1.0, 1.0]) {
        for (var k = 0; k < 3; k++) {
          final m = (ang[k] + ang[k + 1]) / 2;

          caras.add(
            _Cara(
              [
                pt(i, ang[k], s),
                pt(i, ang[k + 1], s),
                pt(i + 1, ang[k + 1], s),
                pt(i + 1, ang[k], s),
              ],
              _V3(
                s * math.sin(m),
                e.dy * math.cos(m),
                e.dx * math.cos(m),
              ),
              _blanco,
            ),
          );
        }
      }
    }

    return caras;
  }

  List<_Cara> _caja(
    double x0,
    double x1,
    double y0,
    double y1,
    double z0,
    double z1,
    Color c,
  ) {
    return [
      _Cara(
        [_V3(x1, y0, z0), _V3(x1, y0, z1), _V3(x1, y1, z1), _V3(x1, y1, z0)],
        const _V3(1, 0, 0),
        c,
      ),
      _Cara(
        [_V3(x0, y0, z0), _V3(x0, y0, z1), _V3(x0, y1, z1), _V3(x0, y1, z0)],
        const _V3(-1, 0, 0),
        c,
      ),
      _Cara(
        [_V3(x0, y1, z0), _V3(x1, y1, z0), _V3(x1, y1, z1), _V3(x0, y1, z1)],
        const _V3(0, 1, 0),
        c,
      ),
      _Cara(
        [_V3(x0, y0, z1), _V3(x1, y0, z1), _V3(x1, y1, z1), _V3(x0, y1, z1)],
        const _V3(0, 0, 1),
        c,
      ),
      _Cara(
        [_V3(x0, y0, z0), _V3(x1, y0, z0), _V3(x1, y1, z0), _V3(x0, y1, z0)],
        const _V3(0, 0, -1),
        c,
      ),
    ];
  }

  // Ventanas, parabrisas, luces y caja naranja

  List<_Cara> _detalles() {
    final hw = _hw;
    final out = <_Cara>[];

    double zl(double xl) => _lg(xl, 0).dx;
    double yl(double ylg) => _lg(0, ylg).dy;

    List<Offset> rect(double x1, double y1, double x2, double y2) =>
        [Offset(x1, y1), Offset(x2, y1), Offset(x2, y2), Offset(x1, y2)];

    void lateral(List<Offset> pl, Color c) {
      for (final s in const [-1.0, 1.0]) {
        out.add(
          _Cara(
            [
              for (final o in pl)
                _V3(s * (hw + 0.5), yl(o.dy), zl(o.dx)),
            ],
            _V3(s, 0, 0),
            c,
          ),
        );
      }
    }

    // Zócalo gris inferior
    lateral(rect(110, 612, 900, 655), const Color(0xFFB4BCC7));

    // Pasos de rueda oscuros en los laterales
    for (final zc in [batalla / 2, -batalla / 2]) {
      for (final s in const [-1.0, 1.0]) {
        out.add(
          _Cara(
            [
              for (var i = 0; i <= 12; i++)
                _V3(
                  s * (hw + 0.4),
                  math.max(_suelo, _radio + 46 * math.sin(i / 12 * math.pi)),
                  zc + 46 * math.cos(i / 12 * math.pi),
                ),
            ],
            _V3(s, 0, 0),
            const Color(0xFF1F2937),
          ),
        );
      }
    }

    // Franja gris del techo y caja naranja (booster)
    lateral(rect(400, 352, 885, 364), _gris);
    lateral(rect(620, 520, 735, 600), const Color(0xFFF08A24));

    // Ventanas
    lateral(
      const [
        Offset(215, 572),
        Offset(298, 468),
        Offset(352, 462),
        Offset(352, 572),
      ],
      const Color(0xFF0F1B2D),
    );
    const marco = Color(0xFFB4BCC6);
    const vidrio = Color(0xFF0F1B2D);

    void ventana(double x1, double y1, double x2, double y2) {
      lateral(rect(x1 - 6, y1 - 7, x2 + 6, y2 + 7), marco);
      lateral(rect(x1, y1, x2, y2), vidrio);
    }

    ventana(238, 332, 372, 388);
    ventana(430, 408, 620, 500);
    ventana(733, 408, 872, 478);

    // Puerta de cabina: junta y tirador
    lateral(rect(370, 455, 374, 648), _tinta);
    lateral(rect(318, 578, 355, 588), _tinta);

    // Franjas grises inferiores (entre ruedas y tras la trasera)
    lateral(rect(390, 628, 672, 636), const Color(0xFF8995A5));
    lateral(rect(805, 628, 918, 636), const Color(0xFF8995A5));

    // Faros y parrilla delanteros
    final zfr = _zf + 0.5;

    out.add(
      _Cara(
        [
          _V3(-(hw - 10), yl(655), zfr),
          _V3(hw - 10, yl(655), zfr),
          _V3(hw - 10, yl(641), zfr),
          _V3(-(hw - 10), yl(641), zfr),
        ],
        const _V3(0, 0, 1),
        const Color(0xFF374151),
      ),
    );

    for (final s in const [-1.0, 1.0]) {
      out.add(
        _Cara(
          [
            _V3(s * (hw - 8), yl(638), zfr),
            _V3(s * (hw - 36), yl(638), zfr),
            _V3(s * (hw - 36), yl(626), zfr),
            _V3(s * (hw - 8), yl(626), zfr),
          ],
          const _V3(0, 0, 1),
          const Color(0xFFFDE68A),
        ),
      );
    }

    out.add(
      _Cara(
        [
          _V3(-(hw - 42), yl(638), zfr),
          _V3(hw - 42, yl(638), zfr),
          _V3(hw - 42, yl(626), zfr),
          _V3(-(hw - 42), yl(626), zfr),
        ],
        const _V3(0, 0, 1),
        _tinta,
      ),
    );

    // Parabrisas (sobre el tramo inclinado)
    final a = const Offset(190, 546);
    final b = const Offset(262, 462);

    Offset em(double t) =>
        Offset(a.dx + (b.dx - a.dx) * t, a.dy + (b.dy - a.dy) * t);

    final p0 = em(0.1);
    final p1 = em(0.92);

    final dz = zl(b.dx) - zl(a.dx);
    final dy = yl(b.dy) - yl(a.dy);
    final len = math.sqrt(dz * dz + dy * dy);
    final nz = dy / len;
    final ny = -dz / len;

    final w = hw - 14;

    _V3 pp(double x, Offset o) => _V3(
          x,
          yl(o.dy) + ny * 0.6,
          zl(o.dx) + nz * 0.6,
        );

    out.add(
      _Cara(
        [pp(-w, p0), pp(w, p0), pp(w, p1), pp(-w, p1)],
        _V3(0, ny, nz),
        _cristal,
      ),
    );

    // Trasera: ventana, pilotos y matrícula
    final zt = _zr - 0.5;
    final wt = hw - 28;

    out.add(
      _Cara(
        [
          _V3(-wt, yl(480), zt),
          _V3(wt, yl(480), zt),
          _V3(wt, yl(400), zt),
          _V3(-wt, yl(400), zt),
        ],
        const _V3(0, 0, -1),
        _tinta,
      ),
    );

    for (final s in const [-1.0, 1.0]) {
      out.add(
        _Cara(
          [
            _V3(s * (hw - 22), yl(620), zt),
            _V3(s * (hw - 12), yl(620), zt),
            _V3(s * (hw - 12), yl(540), zt),
            _V3(s * (hw - 22), yl(540), zt),
          ],
          const _V3(0, 0, -1),
          const Color(0xFFE44E57),
        ),
      );
    }

    out.add(
      _Cara(
        [
          _V3(-22, yl(640), zt),
          _V3(22, yl(640), zt),
          _V3(22, yl(612), zt),
          _V3(-22, yl(612), zt),
        ],
        const _V3(0, 0, -1),
        _gris,
      ),
    );

    out.add(
      _Cara(
        [
          _V3(-(hw - 10), yl(655), zt),
          _V3(hw - 10, yl(655), zt),
          _V3(hw - 10, yl(641), zt),
          _V3(-(hw - 10), yl(641), zt),
        ],
        const _V3(0, 0, -1),
        const Color(0xFF374151),
      ),
    );

    // Espejo retrovisor del lado más cercano a la cámara
    if (_sa.abs() > 0.05) {
      final s = _sa > 0 ? 1.0 : -1.0;
      final zm = zl(215);

      out.addAll(
        _caja(
          math.min(s * (hw + 4), s * (hw + 14)),
          math.max(s * (hw + 4), s * (hw + 14)),
          yl(560),
          yl(515),
          zm - 7,
          zm + 5,
          const Color(0xFF1F2937),
        ),
      );
      out.addAll(
        _caja(
          math.min(s * hw, s * (hw + 4)),
          math.max(s * hw, s * (hw + 4)),
          yl(540),
          yl(534),
          zm - 4,
          zm + 2,
          const Color(0xFF1F2937),
        ),
      );
    }

    return out;
  }

  // PANEL SOLAR INCLINADO SOBRE EL TECHO (como el del logo)

  void _panel(Canvas canvas) {
    final yRoof = _lg(0, 284).dy;
    final yBf = yRoof + 9; // borde delantero
    final yBr = yBf; // panel plano: mismo alto delante y detrás
    const g = 4.0;

    final zA = _lg(340, 0).dx; // delante
    final zB = _lg(800, 0).dx; // detrás
    final xw = _hw - 28;

    double yAt(double z) => yBf + (yBr - yBf) * (zA - z) / (zA - zB);

    // Patas
    final pata = Paint()
      ..color = _gris
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;

    for (final x in [-xw + 12, xw - 12]) {
      for (final z in [zA - 25, zB + 25]) {
        canvas.drawLine(
          _pv(_V3(x, yRoof - 2, z)),
          _pv(_V3(x, yAt(z), z)),
          pata,
        );
      }
    }

    const borde = Color(0xFF8995A5);

    final lados = [
      _Cara(
        [
          _V3(xw, yBf, zA),
          _V3(xw, yBr, zB),
          _V3(xw, yBr + g, zB),
          _V3(xw, yBf + g, zA),
        ],
        const _V3(1, 0, 0),
        _gris,
        borde: borde,
      ),
      _Cara(
        [
          _V3(-xw, yBf, zA),
          _V3(-xw, yBr, zB),
          _V3(-xw, yBr + g, zB),
          _V3(-xw, yBf + g, zA),
        ],
        const _V3(-1, 0, 0),
        _gris,
        borde: borde,
      ),
      _Cara(
        [
          _V3(-xw, yBf, zA),
          _V3(xw, yBf, zA),
          _V3(xw, yBf + g, zA),
          _V3(-xw, yBf + g, zA),
        ],
        const _V3(0, 0, 1),
        _gris,
        borde: borde,
      ),
      _Cara(
        [
          _V3(-xw, yBr, zB),
          _V3(xw, yBr, zB),
          _V3(xw, yBr + g, zB),
          _V3(-xw, yBr + g, zB),
        ],
        const _V3(0, 0, -1),
        _gris,
        borde: borde,
      ),
    ];

    for (final c in lados) {
      _pintar(canvas, c);
    }

    // Cara superior: azul oscuro con rejilla clara
    final c1 = _pv(_V3(-xw, yBf + g, zA));
    final c2 = _pv(_V3(xw, yBf + g, zA));
    final c3 = _pv(_V3(xw, yBr + g, zB));
    final c4 = _pv(_V3(-xw, yBr + g, zB));

    final ruta = Path()
      ..moveTo(c1.dx, c1.dy)
      ..lineTo(c2.dx, c2.dy)
      ..lineTo(c3.dx, c3.dy)
      ..lineTo(c4.dx, c4.dy)
      ..close();

    final caja = ruta.getBounds();

    canvas.drawPath(
      ruta,
      Paint()
        ..shader = const LinearGradient(
          colors: [Color(0xFF3A4D73), Color(0xFF111B33)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ).createShader(caja),
    );

    final rejilla = Paint()
      ..color = const Color(0xFFCBD5E1).withValues(alpha: 0.75)
      ..strokeWidth = 1;

    for (var i = 1; i < 4; i++) {
      final x = -xw + 2 * xw * i / 4;

      canvas.drawLine(
        _pv(_V3(x, yBf + g, zA)),
        _pv(_V3(x, yBr + g, zB)),
        rejilla,
      );
    }

    for (var j = 1; j < 6; j++) {
      final t = j / 6;
      final z = zA + (zB - zA) * t;
      final y = yBf + g + (yBr - yBf) * t;

      canvas.drawLine(
        _pv(_V3(-xw, y, z)),
        _pv(_V3(xw, y, z)),
        rejilla,
      );
    }

    final sg = anim.value / 0.6;

    if (sg <= 1) {
      canvas.save();
      canvas.clipPath(ruta);

      final x0 = caja.left - 20 + sg * (caja.width + 40);

      final brillo = Path()
        ..moveTo(x0, caja.top)
        ..lineTo(x0 + 14, caja.top)
        ..lineTo(x0 - 4, caja.bottom)
        ..lineTo(x0 - 18, caja.bottom)
        ..close();

      canvas.drawPath(
        brillo,
        Paint()..color = Colors.white.withValues(alpha: 0.4),
      );

      canvas.restore();
    }

    canvas.drawPath(
      ruta,
      Paint()
        ..color = const Color(0xFFE2E8F0)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5
        ..strokeJoin = StrokeJoin.round,
    );
  }

  // ------------------------------------------------------
  // RUEDAS
  // ------------------------------------------------------

  List<_Cara> _carasRueda(double xc, double zc) {
    const n = 18;
    final caras = <_Cara>[];

    _V3 pt(double x, double ang, double r) => _V3(
          x,
          _radio + r * math.cos(ang),
          zc + r * math.sin(ang),
        );

    // Banda de rodadura
    for (var i = 0; i < n; i++) {
      final a0 = i / n * 2 * math.pi;
      final a1 = (i + 1) / n * 2 * math.pi;
      final am = (a0 + a1) / 2;

      caras.add(
        _Cara(
          [
            pt(xc - _ancho / 2, a0, _radio),
            pt(xc + _ancho / 2, a0, _radio),
            pt(xc + _ancho / 2, a1, _radio),
            pt(xc - _ancho / 2, a1, _radio),
          ],
          _V3(0, math.cos(am), math.sin(am)),
          _tinta,
        ),
      );
    }

    // Laterales: neumático, llanta blanca y buje negro (como el logo)
    for (final s in const [-1.0, 1.0]) {
      final x = xc + s * _ancho / 2;
      final nrm = _V3(s, 0, 0);

      List<_V3> disco(double r, double dx) => [
            for (var i = 0; i < n; i++)
              pt(x + s * dx, i / n * 2 * math.pi, r),
          ];

      caras.add(_Cara(disco(_radio, 0), nrm, _tinta));
      caras.add(_Cara(disco(_radio * 0.64, 0.3), nrm, _gris));
      caras.add(_Cara(disco(_radio * 0.22, 0.6), nrm, const Color(0xFF4B5563)));
    }

    return caras;
  }

  // ------------------------------------------------------
  // CALZOS
  // ------------------------------------------------------

  // Altura visual (exagerada) del calzo dibujado.
  static double _hVis(double cm) =>
      (cm * 1.8).clamp(10.0, 34.0).toDouble();

  // Distancia desde el eje de la rueda hasta el lado alto del calzo.
  static double _dzAlto(double hv) =>
      math.min(_radio - 2, math.sqrt(2 * _radio * hv - hv * hv));

  void _dibujarCalzo(Canvas canvas, _Rueda r) {
    final hv = _hVis(r.calzo);
    final zA = r.z + _dzAlto(hv);
    final largo = hv * 3.6;
    final zB = zA + largo;
    final x0 = r.x - 15;
    final x1 = r.x + 15;
    final nl = math.sqrt(largo * largo + hv * hv);

    const ambar = Color(0xFFFBBF24);
    const oscuro = Color(0xFFB45309);

    final caras = [
      // Rampa
      _Cara(
        [
          _V3(x0, 0, zB),
          _V3(x1, 0, zB),
          _V3(x1, hv, zA),
          _V3(x0, hv, zA),
        ],
        _V3(0, largo / nl, hv / nl),
        ambar,
        borde: oscuro,
      ),
      // Costados
      _Cara(
        [_V3(x0, 0, zB), _V3(x0, 0, zA), _V3(x0, hv, zA)],
        const _V3(-1, 0, 0),
        ambar,
        borde: oscuro,
      ),
      _Cara(
        [_V3(x1, 0, zB), _V3(x1, 0, zA), _V3(x1, hv, zA)],
        const _V3(1, 0, 0),
        ambar,
        borde: oscuro,
      ),
      // Pared alta, junto a la rueda
      _Cara(
        [
          _V3(x0, 0, zA),
          _V3(x1, 0, zA),
          _V3(x1, hv, zA),
          _V3(x0, hv, zA),
        ],
        const _V3(0, 0, -1),
        ambar,
        borde: oscuro,
      ),
    ];

    for (final c in caras) {
      _pintar(canvas, c);
    }

    // Estrías antideslizantes
    final raya = Paint()
      ..color = oscuro
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round;

    for (final t in const [0.2, 0.4, 0.6, 0.8]) {
      final z = zA + largo * t;
      final y = hv * (1 - t);

      canvas.drawLine(
        _pv(_V3(x0 + 3, y, z)),
        _pv(_V3(x1 - 3, y, z)),
        raya,
      );
    }
  }

  void _etiqueta(Canvas canvas, _Rueda r) {
    final lado = r.x >= 0 ? 1.0 : -1.0;

    if (r.calzo > 0) {
      final hv = _hVis(r.calzo);
      final zA = r.z + _dzAlto(hv);
      final zc = zA + hv * 1.8;

      final p = _pv(_V3(r.x + lado * 50, hv + 66, zc));

      canvas.drawLine(
        p,
        _pv(_V3(r.x + lado * 8, hv * 0.5, zc)),
        Paint()
          ..color = _tinta
          ..strokeWidth = 1.3,
      );

      _chip(
        canvas,
        p,
        '${math.max(1, r.calzo.round())} cm',
        Colors.amber.shade600,
        _tinta,
      );
    } else {
      final p = _pv(_V3(r.x + lado * 62, 20, r.z));

      _chip(canvas, p, '0 cm', Colors.green.shade600, Colors.white);
    }
  }

  @override
  bool shouldRepaint(covariant Vehiculo3DPainter old) {
    return old.roll != roll ||
        old.pitch != pitch ||
        old.via != via ||
        old.batalla != batalla ||
        old.calzoDI != calzoDI ||
        old.calzoDD != calzoDD ||
        old.calzoTI != calzoTI ||
        old.calzoTD != calzoTD ||
        old.mostrarCalzos != mostrarCalzos ||
        old.modoSolar != modoSolar ||
        old.alFondo != alFondo ||
        old.alFrente != alFrente ||
        old.azim != azim ||
        old.color != color;
  }
}
