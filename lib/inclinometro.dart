import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:sensors_plus/sensors_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// INCLINÓMETRO CAMPER SOLAR PRO
/// Móvil colocado plano, con la parte superior apuntando al frente.

/// Tolerancia para dar la autocaravana por nivelada (grados).
const double _kTol = 1.0;

/// Ángulo inicial de la cámara 3D (radianes): vista 3/4 delantera derecha.
const double _kAzimInicial = 2.5;

class InclinometroPage extends StatefulWidget {
  const InclinometroPage({super.key});

  @override
  State<InclinometroPage> createState() => _InclinometroPageState();
}

class _InclinometroPageState extends State<InclinometroPage>
    with SingleTickerProviderStateMixin {
  late final AnimationController _anim;
  StreamSubscription<AccelerometerEvent>? _sub;

  double _roll = 0;
  double _pitch = 0;
  double _rollOff = 0;
  double _pitchOff = 0;

  bool _primera = true;

  double _via = 200;
  double _batalla = 380;

  // Giro de la cámara 3D (se cambia arrastrando con el dedo).
  double _azim = _kAzimInicial;

  // Suavizado: cuanto más pequeño, más estable (y más lento) el nivel.
  static const double _suavizado = 0.07;

  @override
  void initState() {
    super.initState();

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

      setState(() {
        if (_primera) {
          _roll = r;
          _pitch = p;
          _primera = false;
        } else {
          _roll += (r - _roll) * _suavizado;
          _pitch += (p - _pitch) * _suavizado;
        }
      });
    });
  }

  @override
  void dispose() {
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

  String _consejo() {
    final lateral = _rollC.abs() > _kTol;
    final frontal = _pitchC.abs() > _kTol;

    if (!lateral && !frontal) {
      return 'Autocaravana nivelada. Lista para aparcar.';
    }

    final partes = <String>[];

    if (lateral) {
      final lado = _rollC > 0 ? 'derechas' : 'izquierdas';

      partes.add(
        'Calza las ruedas $lado: '
        '${_calzo(_rollC, _via).round()} cm',
      );
    }

    if (frontal) {
      final eje = _pitchC > 0 ? 'traseras' : 'delanteras';

      partes.add(
        'Calza las ruedas $eje: '
        '${_calzo(_pitchC, _batalla).round()} cm',
      );
    }

    return partes.join('\n');
  }

  // ------------------------------------------------------
  // Calibración guardada en el móvil
  // ------------------------------------------------------

  Future<void> _cargarCalibracion() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final r = prefs.getDouble('incl_roll_off');
      final p = prefs.getDouble('incl_pitch_off');

      if (!mounted) return;

      if (r != null && p != null) {
        setState(() {
          _rollOff = r;
          _pitchOff = p;
        });
      }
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
      _rollOff = _roll;
      _pitchOff = _pitch;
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

    final nivelado =
        _rollC.abs() <= _kTol &&
        _pitchC.abs() <= _kTol;

    final peor = math.max(
      _rollC.abs(),
      _pitchC.abs(),
    );

    final colorEstado = _colorPara(peor);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Inclinómetro'),
        actions: [
          if (_estaCalibrado)
            Padding(
              padding: const EdgeInsets.only(right: 12),
              child: Chip(
                visualDensity: VisualDensity.compact,
                avatar: Icon(
                  Icons.tune,
                  size: 16,
                  color: cs.primary,
                ),
                label: const Text('Calibrado'),
              ),
            ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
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
                SizedBox(
                  width: 260,
                  height: 260,
                  child: CustomPaint(
                    painter: _NivelPainter(
                      anim: _anim,
                      roll: _rollC,
                      pitch: _pitchC,
                      color: colorEstado,
                      lineColor:
                          cs.onSurface.withValues(alpha: 0.45),
                      textColor:
                          cs.onSurface.withValues(alpha: 0.65),
                      nivelado: nivelado,
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  'Desnivel máximo: '
                  '${peor.toStringAsFixed(1)}°',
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
                  'Vista 3D y calzos',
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
                      painter: _Vehiculo3DPainter(
                        anim: _anim,
                        roll: _rollC,
                        pitch: _pitchC,
                        via: _via,
                        batalla: _batalla,
                        calzoDI: _calzoDel + _calzoIzq,
                        calzoDD: _calzoDel + _calzoDer,
                        calzoTI: _calzoTras + _calzoIzq,
                        calzoTD: _calzoTras + _calzoDer,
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
                  'Arrastra para girar la vista · doble toque para '
                  'restablecerla.',
                  style: Theme.of(context).textTheme.bodySmall,
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),

          const SizedBox(height: 6),

          Text(
            'El dibujo exagera la inclinación y el tamaño del calzo; '
            'los centímetros de cada etiqueta son los reales. '
            'La línea discontinua es la horizontal.',
            style: Theme.of(context).textTheme.bodySmall,
          ),

          const SizedBox(height: 12),

          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: _TarjetaAngulo(
                  titulo: 'Frontal (Pitch)',
                  grados: _pitchC,
                  detalle: _pitchC.abs() <= _kTol
                      ? 'Recto'
                      : (_pitchC > 0
                          ? 'Morro alto'
                          : 'Morro bajo'),
                  color: _colorPara(_pitchC),
                  calzo: _calzoTras + _calzoDel,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _TarjetaAngulo(
                  titulo: 'Lateral (Roll)',
                  grados: _rollC,
                  detalle: _rollC.abs() <= _kTol
                      ? 'Recto'
                      : (_rollC > 0
                          ? 'Lado derecho bajo'
                          : 'Lado izquierdo bajo'),
                  color: _colorPara(_rollC),
                  calzo: _calzoDer + _calzoIzq,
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
                    _consejo(),
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 16),

          Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  onPressed: _calibrar,
                  icon: const Icon(Icons.adjust),
                  label: const Text('Calibrar'),
                ),
              ),
              const SizedBox(width: 12),
              OutlinedButton(
                onPressed: _quitarCalibracion,
                child: const Text('Quitar calibración'),
              ),
            ],
          ),

          const SizedBox(height: 6),

          Text(
            'Calibra con el móvil en su soporte y la autocaravana '
            'perfectamente nivelada. La calibración se guarda aunque '
            'cierres la app. Se considera nivelada con una '
            'tolerancia de ±${_kTol.toStringAsFixed(0)}°.',
            style: Theme.of(context).textTheme.bodySmall,
          ),

          const Divider(height: 32),

          Text(
            'Medidas de tu autocaravana',
            style: Theme.of(context).textTheme.titleSmall,
          ),

          const SizedBox(height: 4),

          _Deslizador(
            etiqueta: 'Ancho de vía',
            valor: _via,
            min: 140,
            max: 260,
            onChanged: (v) => setState(() => _via = v),
          ),

          _Deslizador(
            etiqueta: 'Distancia entre ejes',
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
              nivelado ? 'Nivelada' : 'Desnivelada',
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
// TARJETA DE ÁNGULO (solo datos; el dibujo es la vista 3D)
// ======================================================

class _TarjetaAngulo extends StatelessWidget {
  const _TarjetaAngulo({
    required this.titulo,
    required this.grados,
    required this.detalle,
    required this.color,
    required this.calzo,
  });

  final String titulo;
  final double grados;
  final String detalle;
  final Color color;
  final double calzo;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    final pct =
        math.tan(grados.abs() * math.pi / 180) * 100;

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
            calzo > 0
                ? 'Calzo: ${calzo.round()} cm'
                : 'Sin calzo',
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
// NIVEL CIRCULAR
// ======================================================

class _NivelPainter extends CustomPainter {
  _NivelPainter({
    required this.anim,
    required this.roll,
    required this.pitch,
    required this.color,
    required this.lineColor,
    required this.textColor,
    required this.nivelado,
  }) : super(repaint: anim);

  final Animation<double> anim;
  final double roll;
  final double pitch;
  final Color color;
  final Color lineColor;
  final Color textColor;
  final bool nivelado;

  // Grados que representa el borde del círculo.
  // Más grande = la burbuja se mueve menos por cada grado.
  static const double maxDeg = 12;

  void _texto(Canvas canvas, String s, Offset o) {
    final tp = TextPainter(
      text: TextSpan(
        text: s,
        style: TextStyle(
          color: textColor,
          fontSize: 11,
          fontWeight: FontWeight.w500,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();

    tp.paint(
      canvas,
      o - Offset(tp.width / 2, tp.height / 2),
    );
  }

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.shortestSide / 2 - 4;
    final br = r * 0.14;
    final lim = r - br;
    final t = anim.value;

    canvas.drawCircle(
      c,
      r,
      Paint()..color = lineColor.withValues(alpha: 0.06),
    );

    final borde = Paint()
      ..color = lineColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;

    final fino = Paint()
      ..color = lineColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;

    canvas.drawCircle(c, r, borde);

    for (final d in const [3.0, 6.0]) {
      final rr = d / maxDeg * lim;

      canvas.drawCircle(c, rr, fino);

      _texto(
        canvas,
        '${d.toInt()}°',
        Offset(c.dx + rr + 12, c.dy - 9),
      );
    }

    canvas.drawLine(
      Offset(c.dx - r, c.dy),
      Offset(c.dx + r, c.dy),
      fino,
    );

    canvas.drawLine(
      Offset(c.dx, c.dy - r),
      Offset(c.dx, c.dy + r),
      fino,
    );

    final tri = Path()
      ..moveTo(c.dx, c.dy - r + 4)
      ..lineTo(c.dx - 6, c.dy - r + 14)
      ..lineTo(c.dx + 6, c.dy - r + 14)
      ..close();

    canvas.drawPath(
      tri,
      Paint()..color = lineColor,
    );

    _texto(
      canvas,
      'Frente',
      Offset(c.dx, c.dy - r + 26),
    );

    canvas.drawCircle(
      c,
      br + 3,
      Paint()
        ..color = nivelado ? color : lineColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );

    if (nivelado) {
      for (var i = 0; i < 2; i++) {
        final fase = (t + i * 0.5) % 1.0;

        canvas.drawCircle(
          c,
          br + 3 + fase * r * 0.55,
          Paint()
            ..color = color.withValues(
              alpha: (1 - fase) * 0.45,
            )
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2,
        );
      }
    }

    var dx = -roll / maxDeg * lim;
    var dy = -pitch / maxDeg * lim;

    final d = math.sqrt(dx * dx + dy * dy);

    if (d > lim) {
      dx *= lim / d;
      dy *= lim / d;
    }

    final pos = c + Offset(dx, dy);

    if (!nivelado) {
      final pulso =
          0.5 + 0.5 * math.sin(4 * math.pi * t);

      canvas.drawCircle(
        pos,
        br * 1.5,
        Paint()
          ..color = color.withValues(alpha: 0.45)
          ..maskFilter = MaskFilter.blur(
            BlurStyle.normal,
            8 + 8 * pulso,
          ),
      );
    }

    canvas.drawCircle(
      pos,
      br,
      Paint()..color = color.withValues(alpha: 0.92),
    );

    canvas.drawCircle(
      pos,
      br,
      Paint()
        ..color = Colors.white.withValues(alpha: 0.6)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5,
    );
  }

  @override
  bool shouldRepaint(covariant _NivelPainter old) {
    return old.roll != roll ||
        old.pitch != pitch ||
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

class _Vehiculo3DPainter extends CustomPainter {
  _Vehiculo3DPainter({
    required this.anim,
    required this.roll,
    required this.pitch,
    required this.via,
    required this.batalla,
    required this.calzoDI,
    required this.calzoDD,
    required this.calzoTI,
    required this.calzoTD,
    required this.azim,
    required this.color,
    required this.lineColor,
    required this.textColor,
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

  final double azim;
  final Color color;
  final Color lineColor;
  final Color textColor;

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

    _sol(canvas, size);
    _dibujarSuelo(canvas);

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

    // Calzos y etiquetas
    final conCalzo = ruedas.where((r) => r.calzo > 0).toList()
      ..sort(lejosACerca);

    for (final r in conCalzo) {
      _dibujarCalzo(canvas, r);
    }

    for (final r in ruedas) {
      _etiqueta(canvas, r);
    }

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

    _texto(canvas, 'Frente', _pv(_V3(0, 0, _zf + 115)));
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
  bool shouldRepaint(covariant _Vehiculo3DPainter old) {
    return old.roll != roll ||
        old.pitch != pitch ||
        old.via != via ||
        old.batalla != batalla ||
        old.calzoDI != calzoDI ||
        old.calzoDD != calzoDD ||
        old.calzoTI != calzoTI ||
        old.calzoTD != calzoTD ||
        old.azim != azim ||
        old.color != color;
  }
}
