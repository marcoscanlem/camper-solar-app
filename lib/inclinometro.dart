import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:sensors_plus/sensors_plus.dart';

/// INCLINÓMETRO CAMPER SOLAR PRO
/// Móvil colocado plano, con la parte superior apuntando al frente.

/// Tolerancia para dar la autocaravana por nivelada (grados).
const double _kTol = 1.0;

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

  // Suavizado: cuanto más pequeño, más estable (y más lento) el nivel.
  static const double _suavizado = 0.07;

  @override
  void initState() {
    super.initState();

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

  void _calibrar() {
    setState(() {
      _rollOff = _roll;
      _pitchOff = _pitch;
    });
  }

  void _quitarCalibracion() {
    setState(() {
      _rollOff = 0;
      _pitchOff = 0;
    });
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

          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: _TarjetaVehiculo(
                  titulo: 'Frontal (Pitch)',
                  grados: _pitchC,
                  detalle: _pitchC.abs() <= _kTol
                      ? 'Recto'
                      : (_pitchC > 0
                          ? 'Morro alto'
                          : 'Morro bajo'),
                  color: _colorPara(_pitchC),
                  lateral: false,
                  anim: _anim,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _TarjetaVehiculo(
                  titulo: 'Lateral (Roll)',
                  grados: _rollC,
                  detalle: _rollC.abs() <= _kTol
                      ? 'Recto'
                      : (_rollC > 0
                          ? 'Lado derecho bajo'
                          : 'Lado izquierdo bajo'),
                  color: _colorPara(_rollC),
                  lateral: true,
                  anim: _anim,
                ),
              ),
            ],
          ),

          const SizedBox(height: 6),

          Text(
            'El dibujo exagera la inclinación para facilitar '
            'la lectura visual.',
            style: Theme.of(context).textTheme.bodySmall,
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
            'Calibra con el móvil apoyado en una superficie '
            'plana conocida. Se considera nivelada con una '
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
// TARJETA DE VEHÍCULO
// ======================================================

class _TarjetaVehiculo extends StatelessWidget {
  const _TarjetaVehiculo({
    required this.titulo,
    required this.grados,
    required this.detalle,
    required this.color,
    required this.lateral,
    required this.anim,
  });

  final String titulo;
  final double grados;
  final String detalle;
  final Color color;
  final bool lateral;
  final Animation<double> anim;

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
          SizedBox(
            height: 150,
            width: double.infinity,
            child: TweenAnimationBuilder<double>(
              tween: Tween<double>(
                begin: 0,
                end: grados,
              ),
              duration: const Duration(milliseconds: 300),
              curve: Curves.easeOut,
              builder: (context, valor, _) {
                return CustomPaint(
                  painter: _VehiculoPainter(
                    anim: anim,
                    angulo: valor,
                    objetivo: grados,
                    lateral: lateral,
                    color: color,
                  ),
                );
              },
            ),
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
// AUTOCARAVANA (MISMO DISEÑO QUE EL LOGO)
// ======================================================
//
// Vista de perfil (frontal): morro a la izquierda, como en el logo.
// Vista trasera (lateral): se ve la parte de atrás.
// Se inclina todo el conjunto (autocaravana + suelo) respecto a la
// línea horizontal de puntos, que se queda fija.

class _VehiculoPainter extends CustomPainter {
  _VehiculoPainter({
    required this.anim,
    required this.angulo,
    required this.objetivo,
    required this.lateral,
    required this.color,
  }) : super(repaint: anim);

  final Animation<double> anim;
  final double angulo;
  final double objetivo;
  final bool lateral;
  final Color color;

  static const double _exag = 2.5;

  static const Color _tinta = Color(0xFF0B1220);
  static const Color _blanco = Color(0xFFF8FAFC);
  static const Color _gris = Color(0xFFC9D1DA);
  static const Color _solColor = Color(0xFFFBBF24);

  // Coordenadas del dibujo de perfil, tomadas del logo (1024 px).
  // El origen del lienzo es el punto central del suelo.
  Offset _o(double u, double x, double y) =>
      Offset((x - 485) / 100 * u, (y - 742) / 100 * u);

  Paint _trazo(double u) => Paint()
    ..color = _tinta
    ..style = PaintingStyle.stroke
    ..strokeWidth = 0.05 * u
    ..strokeJoin = StrokeJoin.round
    ..strokeCap = StrokeCap.round;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.clipRect(Offset.zero & size);

    final suelo = size.height * 0.74;

    final u = lateral
        ? math.min(size.width / 6.2, suelo / 5.6)
        : math.min(size.width / 9.6, suelo / 6.0);

    final cx = size.width / 2;
    final t = anim.value;

    // Línea horizontal de referencia (fija)

    final ref = Paint()
      ..color = Colors.white.withValues(alpha: 0.25)
      ..strokeWidth = 1;

    for (double x = 0; x < size.width; x += 10) {
      canvas.drawLine(
        Offset(x, suelo),
        Offset(x + 5, suelo),
        ref,
      );
    }

    if (!lateral) _dibujarSol(canvas, size, u, t);

    // Conjunto inclinado: suelo + autocaravana

    canvas.save();
    canvas.translate(cx, suelo);

    final grados = (angulo * _exag)
        .clamp(-12.0, 12.0)
        .toDouble();

    canvas.rotate(grados * math.pi / 180);

    canvas.drawLine(
      Offset(-size.width, 0),
      Offset(size.width, 0),
      Paint()
        ..color = color
        ..strokeWidth = 2.5
        ..strokeCap = StrokeCap.round,
    );

    if (lateral) {
      _dibujarTrasera(canvas, u, t);
    } else {
      _dibujarPerfil(canvas, u, t);
    }

    if (objetivo.abs() > _kTol) {
      _dibujarFlecha(canvas, u, t);
    }

    canvas.restore();
    canvas.restore();
  }

  // SOL ANIMADO (no se inclina: es el cielo)

  void _dibujarSol(Canvas canvas, Size size, double u, double t) {
    final c = Offset(size.width * 0.14, size.height * 0.14);
    final r = 0.5 * u;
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

      canvas.drawLine(
        c + dir * (r + 3),
        c + dir * (r + 3 + 0.4 * u),
        rayo,
      );
    }

    canvas.drawCircle(
      c,
      r,
      Paint()..color = const Color(0xFFFFD34D),
    );
  }

  // PANEL SOLAR (degradado verde-azul, rejilla blanca y destello)

  void _panel(
    Canvas canvas,
    Offset tl,
    Offset tr,
    Offset br,
    Offset bl,
    double u,
    double t,
  ) {
    final ruta = Path()
      ..moveTo(tl.dx, tl.dy)
      ..lineTo(tr.dx, tr.dy)
      ..lineTo(br.dx, br.dy)
      ..lineTo(bl.dx, bl.dy)
      ..close();

    canvas.drawPath(
      ruta,
      Paint()
        ..shader = const LinearGradient(
          colors: [Color(0xFF4CAF50), Color(0xFF1E3A8A)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ).createShader(Rect.fromPoints(tl, br)),
    );

    final rejilla = Paint()
      ..color = Colors.white.withValues(alpha: 0.85)
      ..strokeWidth = 0.03 * u;

    for (var i = 1; i < 6; i++) {
      final k = i / 6;

      canvas.drawLine(
        Offset.lerp(tl, tr, k)!,
        Offset.lerp(bl, br, k)!,
        rejilla,
      );
    }

    canvas.drawLine(
      Offset.lerp(tl, bl, 0.5)!,
      Offset.lerp(tr, br, 0.5)!,
      rejilla,
    );

    final s = t / 0.6;

    if (s <= 1) {
      canvas.save();
      canvas.clipPath(ruta);

      final x0 = tl.dx - u + s * ((tr.dx - tl.dx) + 2 * u);
      final y0 = math.min(tl.dy, tr.dy);
      final y1 = math.max(bl.dy, br.dy);

      final brillo = Path()
        ..moveTo(x0, y0)
        ..lineTo(x0 + 0.35 * u, y0)
        ..lineTo(x0 - 0.1 * u, y1)
        ..lineTo(x0 - 0.45 * u, y1)
        ..close();

      canvas.drawPath(
        brillo,
        Paint()..color = Colors.white.withValues(alpha: 0.55),
      );

      canvas.restore();
    }

    canvas.drawPath(
      ruta,
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.06 * u
        ..strokeJoin = StrokeJoin.round,
    );
  }

  // RUEDA DEL LOGO: aro blanco, anillo negro, llanta blanca y buje negro

  void _rueda(Canvas canvas, Offset c, double u) {
    canvas.drawCircle(c, 0.52 * u, Paint()..color = _tinta);
    canvas.drawCircle(c, 0.42 * u, Paint()..color = _blanco);
    canvas.drawCircle(c, 0.34 * u, Paint()..color = _tinta);
    canvas.drawCircle(c, 0.25 * u, Paint()..color = _blanco);
    canvas.drawCircle(c, 0.09 * u, Paint()..color = _tinta);
  }

  // AUTOCARAVANA DE PERFIL (morro a la izquierda)

  void _dibujarPerfil(Canvas canvas, double u, double t) {
    Offset p(double x, double y) => _o(u, x, y);

    RRect rr(
      double x1,
      double y1,
      double x2,
      double y2,
      double rad,
    ) {
      return RRect.fromRectAndRadius(
        Rect.fromPoints(p(x1, y1), p(x2, y2)),
        Radius.circular(rad * u),
      );
    }

    final relleno = Paint()..color = _blanco;
    final negro = Paint()..color = _tinta;
    final trazo = _trazo(u);

    // Cofre trasero

    final cofre = rr(912, 480, 966, 615, 0.15);
    canvas.drawRRect(cofre, relleno);
    canvas.drawRRect(cofre, trazo);

    // Carrocería con capuchina

    final cuerpo = Path();

    void m(double x, double y) {
      final o = p(x, y);
      cuerpo.moveTo(o.dx, o.dy);
    }

    void l(double x, double y) {
      final o = p(x, y);
      cuerpo.lineTo(o.dx, o.dy);
    }

    void q(double x1, double y1, double x2, double y2) {
      final a = p(x1, y1);
      final b = p(x2, y2);
      cuerpo.quadraticBezierTo(a.dx, a.dy, b.dx, b.dy);
    }

    m(52, 655);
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
    cuerpo.close();

    canvas.drawPath(cuerpo, relleno);
    canvas.drawPath(cuerpo, trazo);

    // Franja gris del techo

    canvas.drawLine(
      p(400, 358),
      p(885, 358),
      Paint()
        ..color = _gris
        ..strokeWidth = 0.1 * u
        ..strokeCap = StrokeCap.round,
    );

    // Ventana de la capuchina

    canvas.drawRRect(rr(238, 332, 372, 388, 0.22), negro);

    // Cabina: ventana, puerta y tirador

    final ventanaCabina = Path();
    final v1 = p(215, 572);
    final v2 = p(298, 468);
    final v3 = p(352, 462);
    final v4 = p(352, 572);

    ventanaCabina
      ..moveTo(v1.dx, v1.dy)
      ..lineTo(v2.dx, v2.dy)
      ..lineTo(v3.dx, v3.dy)
      ..lineTo(v4.dx, v4.dy)
      ..close();

    canvas.drawPath(ventanaCabina, negro);

    final puerta = Path();
    final d1 = p(372, 452);
    final d2 = p(372, 648);
    final d3 = p(222, 648);
    final d4 = p(222, 583);

    puerta
      ..moveTo(d1.dx, d1.dy)
      ..lineTo(d2.dx, d2.dy)
      ..lineTo(d3.dx, d3.dy)
      ..lineTo(d4.dx, d4.dy);

    canvas.drawPath(puerta, trazo);
    canvas.drawRRect(rr(318, 578, 355, 588, 0.05), negro);

    // Faro delantero

    canvas.drawRRect(rr(58, 600, 108, 613, 0.06), negro);

    // Ventanas de la habitación

    canvas.drawRRect(rr(430, 408, 620, 500, 0.2), negro);
    canvas.drawRRect(rr(733, 408, 872, 478, 0.2), negro);

    // Puerta trasera

    canvas.drawRRect(rr(815, 560, 895, 650, 0.2), trazo);

    // Caja naranja (booster)

    final caja = rr(620, 520, 735, 600, 0.15);

    canvas.drawRRect(
      caja,
      Paint()
        ..shader = const LinearGradient(
          colors: [Color(0xFFFFA63D), Color(0xFFE8590C)],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ).createShader(caja.outerRect),
    );

    canvas.drawRRect(caja, trazo);
    canvas.drawRRect(rr(645, 600, 662, 612, 0.04), negro);
    canvas.drawRRect(rr(695, 600, 712, 612, 0.04), negro);

    // Ruedas

    _rueda(canvas, p(185, 700), u);
    _rueda(canvas, p(738, 700), u);

    // Panel solar sobre soportes

    final pata = Paint()
      ..color = _gris
      ..strokeWidth = 0.09 * u
      ..strokeCap = StrokeCap.round;

    canvas.drawLine(p(440, 268), p(440, 288), pata);
    canvas.drawLine(p(690, 268), p(690, 290), pata);

    _panel(
      canvas,
      p(425, 182),
      p(757, 182),
      p(700, 268),
      p(360, 268),
      u,
      t,
    );
  }

  // AUTOCARAVANA VISTA POR DETRÁS (mismo estilo)

  void _dibujarTrasera(Canvas canvas, double u, double t) {
    RRect rr(
      double l,
      double top,
      double r,
      double b,
      double rad,
    ) {
      return RRect.fromLTRBR(
        l * u,
        top * u,
        r * u,
        b * u,
        Radius.circular(rad * u),
      );
    }

    final trazo = _trazo(u);
    final negro = Paint()..color = _tinta;

    // Ruedas (por detrás de la carrocería)

    for (final x in const [-1.62, 1.62]) {
      final rueda = rr(x - 0.32, -1.15, x + 0.32, 0, 0.1);

      canvas.drawRRect(rueda, Paint()..color = _tinta);
      canvas.drawRRect(
        rueda,
        Paint()
          ..color = _blanco
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.06 * u,
      );
    }

    // Carrocería

    final cuerpo = rr(-2.15, -4.5, 2.15, -0.85, 0.5);

    canvas.drawRRect(cuerpo, Paint()..color = _blanco);
    canvas.drawRRect(cuerpo, trazo);

    // Franja gris del techo

    canvas.drawLine(
      Offset(-1.7 * u, -4.05 * u),
      Offset(1.7 * u, -4.05 * u),
      Paint()
        ..color = _gris
        ..strokeWidth = 0.1 * u
        ..strokeCap = StrokeCap.round,
    );

    // Ventana trasera

    canvas.drawRRect(rr(-1.4, -3.55, 1.4, -2.4, 0.25), negro);

    canvas.drawLine(
      Offset(0, -3.5 * u),
      Offset(0, -2.45 * u),
      Paint()
        ..color = Colors.white.withValues(alpha: 0.35)
        ..strokeWidth = 0.03 * u,
    );

    // Pilotos, matrícula y paragolpes

    final piloto = Paint()..color = const Color(0xFFE44E57);

    canvas.drawRRect(rr(-2.0, -2.2, -1.7, -1.2, 0.1), piloto);
    canvas.drawRRect(rr(1.7, -2.2, 2.0, -1.2, 0.1), piloto);

    canvas.drawRRect(
      rr(-0.6, -1.75, 0.6, -1.3, 0.08),
      Paint()..color = _gris,
    );

    canvas.drawRRect(
      rr(-2.05, -1.05, 2.05, -0.85, 0.08),
      Paint()..color = const Color(0xFF8995A5),
    );

    // Panel solar sobre soportes

    final pata = Paint()
      ..color = _gris
      ..strokeWidth = 0.09 * u
      ..strokeCap = StrokeCap.round;

    canvas.drawLine(
      Offset(-1.2 * u, -4.75 * u),
      Offset(-1.2 * u, -4.5 * u),
      pata,
    );

    canvas.drawLine(
      Offset(1.2 * u, -4.75 * u),
      Offset(1.2 * u, -4.5 * u),
      pata,
    );

    _panel(
      canvas,
      Offset(-1.7 * u, -5.05 * u),
      Offset(1.7 * u, -5.05 * u),
      Offset(1.7 * u, -4.75 * u),
      Offset(-1.7 * u, -4.75 * u),
      u,
      t,
    );
  }

  // FLECHA ÁMBAR BAJO LAS RUEDAS QUE HAY QUE CALZAR

  void _dibujarFlecha(Canvas canvas, double u, double t) {
    final x = lateral
        ? (objetivo > 0 ? 1.62 : -1.62) * u
        : (objetivo > 0 ? 2.53 : -3.0) * u;

    final b =
        (0.5 + 0.5 * math.sin(t * 4 * math.pi)) * 0.18 * u;

    final flecha = Path()
      ..moveTo(x, 0.35 * u - b)
      ..lineTo(x + 0.42 * u, 0.85 * u - b)
      ..lineTo(x + 0.16 * u, 0.85 * u - b)
      ..lineTo(x + 0.16 * u, 1.35 * u - b)
      ..lineTo(x - 0.16 * u, 1.35 * u - b)
      ..lineTo(x - 0.16 * u, 0.85 * u - b)
      ..lineTo(x - 0.42 * u, 0.85 * u - b)
      ..close();

    canvas.drawPath(
      flecha,
      Paint()..color = Colors.amber.shade600,
    );
  }

  @override
  bool shouldRepaint(covariant _VehiculoPainter old) {
    return old.angulo != angulo ||
        old.objetivo != objetivo ||
        old.color != color ||
        old.lateral != lateral;
  }
}
