import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:sensors_plus/sensors_plus.dart';

/// INCLINÓMETRO CAMPER SOLAR PRO
/// Móvil colocado plano, con la parte superior apuntando al frente.

class InclinometroPage extends StatefulWidget {
  const InclinometroPage({super.key});

  @override
  State<InclinometroPage> createState() => _InclinometroPageState();
}

class _InclinometroPageState extends State<InclinometroPage>
    with SingleTickerProviderStateMixin {
  static const double _tol = 0.5;

  late final AnimationController _anim;
  StreamSubscription<AccelerometerEvent>? _sub;

  double _roll = 0;
  double _pitch = 0;
  double _rollOff = 0;
  double _pitchOff = 0;

  bool _primera = true;

  double _via = 200;
  double _batalla = 380;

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
          _roll += (r - _roll) * 0.12;
          _pitch += (p - _pitch) * 0.12;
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

  double _cuna(double grados, double distancia) {
    return math.tan(
      grados.abs() * math.pi / 180,
    ) * distancia;
  }

  Color _colorPara(double grados) {
    final a = grados.abs();

    if (a <= _tol) return Colors.green.shade600;
    if (a <= 3) return Colors.amber.shade700;

    return Colors.red.shade600;
  }

  String _consejo() {
    final lateral = _rollC.abs() > _tol;
    final frontal = _pitchC.abs() > _tol;

    if (!lateral && !frontal) {
      return 'Autocaravana nivelada. Lista para aparcar.';
    }

    final partes = <String>[];

    if (lateral) {
      final lado = _rollC > 0 ? 'derechas' : 'izquierdas';

      partes.add(
        'Calza las ruedas $lado: '
        '${_cuna(_rollC, _via).toStringAsFixed(1)} cm',
      );
    }

    if (frontal) {
      final eje = _pitchC > 0 ? 'traseras' : 'delanteras';

      partes.add(
        'Calza las ruedas $eje: '
        '${_cuna(_pitchC, _batalla).toStringAsFixed(1)} cm',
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
        _rollC.abs() <= _tol &&
        _pitchC.abs() <= _tol;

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
                  detalle: _pitchC.abs() <= _tol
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
                  detalle: _rollC.abs() <= _tol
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
            'plana conocida.',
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
            height: 142,
            width: double.infinity,
            child: TweenAnimationBuilder<double>(
              tween: Tween<double>(
                begin: 0,
                end: grados,
              ),
              duration: const Duration(milliseconds: 250),
              curve: Curves.easeOut,
              builder: (context, valor, _) {
                return CustomPaint(
                  painter: _VehiculoPainter(
                    anim: anim,
                    angulo: valor,
                    objetivo: grados,
                    lateral: lateral,
                    color: color,
                    tinta: cs.onSurface,
                    fondo: cs.surfaceContainerLowest,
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

  static const double maxDeg = 10;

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

    for (final d in const [2.0, 5.0]) {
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
// AUTOCARAVANA ANIMADA MEJORADA
// ======================================================

class _VehiculoPainter extends CustomPainter {
  _VehiculoPainter({
    required this.anim,
    required this.angulo,
    required this.objetivo,
    required this.lateral,
    required this.color,
    required this.tinta,
    required this.fondo,
  }) : super(repaint: anim);

  final Animation<double> anim;
  final double angulo;
  final double objetivo;
  final bool lateral;
  final Color color;
  final Color tinta;
  final Color fondo;

  static const double _exag = 2.5;
  static const double _tol = 0.5;

  static const Color _blanco = Color(0xFFF4F6FA);
  static const Color _cristal = Color(0xFF172638);

  Paint get _carroceria => Paint()..color = _blanco;
  Paint get _ventana => Paint()..color = _cristal;

  Paint get _borde => Paint()
    ..color = const Color(0xFFB7C5D5)
    ..style = PaintingStyle.stroke
    ..strokeWidth = 1.3;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.clipRect(Offset.zero & size);

    final suelo = size.height * 0.72;

    final u = math.min(
      size.width / (lateral ? 6.8 : 10.6),
      suelo / 5.2,
    );

    final cx = size.width / 2 + (lateral ? 0 : 0.15 * u);
    final t = anim.value;

    // SOMBRA Y SUELO FIJO

    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(cx, suelo + 3),
        width: size.width * 0.75,
        height: 7,
      ),
      Paint()
        ..color = Colors.black.withValues(alpha: 0.13)
        ..maskFilter = const MaskFilter.blur(
          BlurStyle.normal,
          5,
        ),
    );

    canvas.drawLine(
      Offset(0, suelo),
      Offset(size.width, suelo),
      Paint()
        ..color = color.withValues(alpha: 0.8)
        ..strokeWidth = 2.5,
    );

    // CALZO Y FLECHA ANIMADA

    if (objetivo.abs() > _tol) {
      final x = lateral
          ? (objetivo > 0 ? 1.75 : -1.75) * u
          : (objetivo > 0 ? -2.6 : 2.6) * u;

      final pulso =
          0.5 + 0.5 * math.sin(t * math.pi * 2);

      final altura = 0.22 * u;

      final calzo = Path()
        ..moveTo(cx + x - 0.55 * u, suelo)
        ..lineTo(cx + x + 0.55 * u, suelo)
        ..lineTo(cx + x + 0.55 * u, suelo - altura)
        ..close();

      canvas.drawPath(
        calzo,
        Paint()..color = Colors.amber.shade700,
      );

      canvas.drawPath(
        calzo,
        Paint()
          ..color = Colors.white.withValues(alpha: 0.35)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1,
      );

      final flecha = Path()
        ..moveTo(
          cx + x,
          suelo - altura - 5 - pulso * 5,
        )
        ..lineTo(
          cx + x + 0.30 * u,
          suelo - altura - 0.35 * u - pulso * 5,
        )
        ..lineTo(
          cx + x + 0.12 * u,
          suelo - altura - 0.35 * u - pulso * 5,
        )
        ..lineTo(
          cx + x + 0.12 * u,
          suelo - altura - 0.75 * u - pulso * 5,
        )
        ..lineTo(
          cx + x - 0.12 * u,
          suelo - altura - 0.75 * u - pulso * 5,
        )
        ..lineTo(
          cx + x - 0.12 * u,
          suelo - altura - 0.35 * u - pulso * 5,
        )
        ..lineTo(
          cx + x - 0.30 * u,
          suelo - altura - 0.35 * u - pulso * 5,
        )
        ..close();

      canvas.drawPath(
        flecha,
        Paint()
          ..color = Colors.amber.shade600
          ..maskFilter = const MaskFilter.blur(
            BlurStyle.normal,
            1,
          ),
      );
    }

    // RUEDAS

    if (lateral) {
      _rueda(canvas, cx - 1.75 * u, suelo, u, 0.45);
      _rueda(canvas, cx + 1.75 * u, suelo, u, 0.45);
    } else {
      _rueda(canvas, cx - 2.6 * u, suelo, u, 0.58);
      _rueda(canvas, cx + 2.6 * u, suelo, u, 0.58);
    }

    // CARROCERÍA INCLINADA

    final pivot = Offset(cx, suelo - 2.0 * u);

    canvas.save();

    canvas.translate(pivot.dx, pivot.dy);

    final grados = (angulo * _exag)
        .clamp(-15.0, 15.0)
        .toDouble();

    canvas.rotate(
      grados * math.pi / 180 * (lateral ? 1 : -1),
    );

    canvas.translate(-pivot.dx, -pivot.dy);

    if (lateral) {
      _dibujarTrasera(canvas, cx, suelo, u, t);
    } else {
      _dibujarLateral(canvas, cx, suelo, u, t);
    }

    canvas.restore();
    canvas.restore();
  }

  // RUEDAS DETALLADAS

  void _rueda(
    Canvas canvas,
    double x,
    double suelo,
    double u,
    double escala,
  ) {
    final r = escala * u;
    final centro = Offset(x, suelo - r);

    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(x, suelo + 1),
        width: r * 2.3,
        height: 4,
      ),
      Paint()
        ..color = Colors.black.withValues(alpha: 0.18),
    );

    canvas.drawCircle(
      centro,
      r,
      Paint()..color = const Color(0xFF151B25),
    );

    canvas.drawCircle(
      centro,
      r * 0.82,
      Paint()
        ..color = const Color(0xFF333D4C)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );

    canvas.drawCircle(
      centro,
      r * 0.63,
      Paint()..color = const Color(0xFFDCE3EB),
    );

    canvas.drawCircle(
      centro,
      r * 0.43,
      Paint()..color = const Color(0xFF8995A5),
    );

    canvas.drawCircle(
      centro,
      r * 0.20,
      Paint()..color = const Color(0xFF263448),
    );
  }

  // PANEL SOLAR ANIMADO

  void _panelSolar(
    Canvas canvas,
    Rect rect,
    double u,
    double t,
  ) {
    final rr = RRect.fromRectAndRadius(
      rect,
      Radius.circular(0.06 * u),
    );

    canvas.drawRRect(
      rr,
      Paint()..color = const Color(0xFF173B65),
    );

    canvas.drawRRect(
      rr,
      Paint()
        ..color = const Color(0xFF68B8F5)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2,
    );

    final lineas = Paint()
      ..color = const Color(0xFF80BDF1)
      ..strokeWidth = 0.8;

    for (var i = 1; i < 7; i++) {
      final xl = rect.left + rect.width * i / 7;

      canvas.drawLine(
        Offset(xl, rect.top),
        Offset(xl, rect.bottom),
        lineas,
      );
    }

    canvas.drawLine(
      Offset(rect.left, rect.center.dy),
      Offset(rect.right, rect.center.dy),
      lineas,
    );

    final fase = t % 1;

    final x = rect.left - u +
        fase * (rect.width + 2 * u);

    canvas.save();
    canvas.clipRRect(rr);

    final brillo = Path()
      ..moveTo(x, rect.top)
      ..lineTo(x + 0.35 * u, rect.top)
      ..lineTo(x + 0.1 * u, rect.bottom)
      ..lineTo(x - 0.25 * u, rect.bottom)
      ..close();

    canvas.drawPath(
      brillo,
      Paint()
        ..color = Colors.white.withValues(alpha: 0.5),
    );

    canvas.restore();
  }

  // VISTA LATERAL DE LA AUTOCARAVANA

  void _dibujarLateral(
    Canvas canvas,
    double cx,
    double suelo,
    double u,
    double t,
  ) {
    final cuerpo = Path()
      ..moveTo(cx - 4.25 * u, suelo - 0.85 * u)
      ..lineTo(cx - 4.25 * u, suelo - 3.65 * u)
      ..quadraticBezierTo(
        cx - 4.25 * u,
        suelo - 3.9 * u,
        cx - 3.95 * u,
        suelo - 3.9 * u,
      )
      ..lineTo(cx + 2.05 * u, suelo - 3.9 * u)
      ..quadraticBezierTo(
        cx + 3.0 * u,
        suelo - 3.9 * u,
        cx + 3.15 * u,
        suelo - 2.9 * u,
      )
      ..lineTo(cx + 1.75 * u, suelo - 2.9 * u)
      ..lineTo(cx + 1.75 * u, suelo - 2.1 * u)
      ..lineTo(cx + 3.55 * u, suelo - 2.1 * u)
      ..lineTo(cx + 3.95 * u, suelo - 1.45 * u)
      ..lineTo(cx + 3.95 * u, suelo - 0.85 * u)
      ..close();

    canvas.drawPath(
      cuerpo,
      Paint()
        ..color = const Color(0xFFCAD3DE)
        ..maskFilter = const MaskFilter.blur(
          BlurStyle.normal,
          1.5,
        ),
    );

    canvas.drawPath(cuerpo, _carroceria);
    canvas.drawPath(cuerpo, _borde);

    // FRANJA INFERIOR

    canvas.drawLine(
      Offset(cx - 4.1 * u, suelo - 1.0 * u),
      Offset(cx + 3.85 * u, suelo - 1.0 * u),
      Paint()
        ..color = const Color(0xFFD1D9E3)
        ..strokeWidth = 3,
    );

    // VENTANA PRINCIPAL

    final ventana = RRect.fromLTRBR(
      cx - 2.35 * u,
      suelo - 3.3 * u,
      cx - 0.65 * u,
      suelo - 2.15 * u,
      Radius.circular(0.18 * u),
    );

    canvas.drawRRect(ventana, _ventana);
    canvas.drawRRect(ventana, _borde);

    // VENTANA TRASERA

    final ventana2 = RRect.fromLTRBR(
      cx - 3.85 * u,
      suelo - 3.25 * u,
      cx - 2.65 * u,
      suelo - 2.2 * u,
      Radius.circular(0.15 * u),
    );

    canvas.drawRRect(ventana2, _ventana);
    canvas.drawRRect(ventana2, _borde);

    // CABINA

    final cabina = Path()
      ..moveTo(cx + 2.15 * u, suelo - 2.7 * u)
      ..lineTo(cx + 2.95 * u, suelo - 2.7 * u)
      ..lineTo(cx + 3.4 * u, suelo - 1.95 * u)
      ..lineTo(cx + 2.15 * u, suelo - 1.95 * u)
      ..close();

    canvas.drawPath(cabina, _ventana);
    canvas.drawPath(cabina, _borde);

    // PUERTA

    final puerta = RRect.fromLTRBR(
      cx - 0.25 * u,
      suelo - 2.7 * u,
      cx + 1.15 * u,
      suelo - 0.95 * u,
      Radius.circular(0.08 * u),
    );

    canvas.drawRRect(
      puerta,
      Paint()..color = const Color(0xFFE7ECF2),
    );

    canvas.drawRRect(puerta, _borde);

    canvas.drawCircle(
      Offset(cx + 0.92 * u, suelo - 1.9 * u),
      0.055 * u,
      Paint()..color = const Color(0xFF64748B),
    );

    // PARABRISAS

    final parabrisas = Path()
      ..moveTo(cx + 2.0 * u, suelo - 2.8 * u)
      ..lineTo(cx + 3.05 * u, suelo - 2.8 * u)
      ..lineTo(cx + 3.48 * u, suelo - 2.05 * u)
      ..lineTo(cx + 2.0 * u, suelo - 2.05 * u)
      ..close();

    canvas.drawPath(
      parabrisas,
      Paint()..color = const Color(0xFF253B52),
    );

    // RETROVISOR

    canvas.drawLine(
      Offset(cx + 3.35 * u, suelo - 2.75 * u),
      Offset(cx + 3.65 * u, suelo - 2.95 * u),
      Paint()
        ..color = const Color(0xFF68788B)
        ..strokeWidth = 2,
    );

    // FARO DELANTERO

    canvas.drawRRect(
      RRect.fromLTRBR(
        cx + 3.65 * u,
        suelo - 1.65 * u,
        cx + 3.95 * u,
        suelo - 1.35 * u,
        Radius.circular(0.07 * u),
      ),
      Paint()..color = const Color(0xFFFFD66E),
    );

    // PILOTO TRASERO

    canvas.drawRRect(
      RRect.fromLTRBR(
        cx - 4.2 * u,
        suelo - 1.8 * u,
        cx - 3.95 * u,
        suelo - 1.25 * u,
        Radius.circular(0.07 * u),
      ),
      Paint()..color = const Color(0xFFE65A5A),
    );

    // CLARABOYA

    canvas.drawRRect(
      RRect.fromLTRBR(
        cx - 1.0 * u,
        suelo - 4.05 * u,
        cx + 0.8 * u,
        suelo - 3.87 * u,
        Radius.circular(0.06 * u),
      ),
      Paint()..color = const Color(0xFF475D75),
    );

    // PANEL SOLAR

    _panelSolar(
      canvas,
      Rect.fromLTRB(
        cx - 3.3 * u,
        suelo - 4.25 * u,
        cx + 0.7 * u,
        suelo - 4.0 * u,
      ),
      u,
      t,
    );

    // REMATE INFERIOR

    canvas.drawLine(
      Offset(cx - 3.9 * u, suelo - 0.86 * u),
      Offset(cx + 3.8 * u, suelo - 0.86 * u),
      Paint()
        ..color = const Color(0xFF8995A5)
        ..strokeWidth = 2,
    );
  }

  // VISTA TRASERA DE LA AUTOCARAVANA

  void _dibujarTrasera(
    Canvas canvas,
    double cx,
    double suelo,
    double u,
    double t,
  ) {
    // CARROCERÍA

    final cuerpo = RRect.fromLTRBR(
      cx - 2.2 * u,
      suelo - 3.9 * u,
      cx + 2.2 * u,
      suelo - 0.85 * u,
      Radius.circular(0.38 * u),
    );

    canvas.drawRRect(cuerpo, _carroceria);
    canvas.drawRRect(cuerpo, _borde);

    // VENTANA PANORÁMICA

    final ventana = RRect.fromLTRBR(
      cx - 1.35 * u,
      suelo - 3.45 * u,
      cx + 1.35 * u,
      suelo - 2.4 * u,
      Radius.circular(0.2 * u),
    );

    canvas.drawRRect(ventana, _ventana);
    canvas.drawRRect(ventana, _borde);

    canvas.drawLine(
      Offset(cx, suelo - 3.4 * u),
      Offset(cx, suelo - 2.45 * u),
      Paint()
        ..color = const Color(0xFF64748B)
        ..strokeWidth = 1,
    );

    // PILOTOS TRASEROS

    for (final x in [-1.95, 1.95]) {
      canvas.drawRRect(
        RRect.fromLTRBR(
          cx + x * u - 0.18 * u,
          suelo - 2.15 * u,
          cx + x * u + 0.18 * u,
          suelo - 1.15 * u,
          Radius.circular(0.09 * u),
        ),
        Paint()..color = const Color(0xFFE44E57),
      );

      canvas.drawLine(
        Offset(cx + x * u - 0.12 * u, suelo - 1.75 * u),
        Offset(cx + x * u + 0.12 * u, suelo - 1.75 * u),
        Paint()
          ..color = const Color(0xFFFFB1A8)
          ..strokeWidth = 1,
      );
    }

    // MATRÍCULA

    canvas.drawRRect(
      RRect.fromLTRBR(
        cx - 0.65 * u,
        suelo - 1.65 * u,
        cx + 0.65 * u,
        suelo - 1.25 * u,
        Radius.circular(0.07 * u),
      ),
      Paint()..color = const Color(0xFFD6DDE6),
    );

    // PARAGOLPES

    canvas.drawRRect(
      RRect.fromLTRBR(
        cx - 2.05 * u,
        suelo - 1.05 * u,
        cx + 2.05 * u,
        suelo - 0.85 * u,
        Radius.circular(0.07 * u),
      ),
      Paint()..color = const Color(0xFF8995A5),
    );

    // PANEL SOLAR

    _panelSolar(
      canvas,
      Rect.fromLTRB(
        cx - 1.55 * u,
        suelo - 4.22 * u,
        cx + 1.55 * u,
        suelo - 3.98 * u,
      ),
      u,
      t,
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
