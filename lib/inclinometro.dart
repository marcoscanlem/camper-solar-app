import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:sensors_plus/sensors_plus.dart';

/// Inclinómetro animado para autocaravana.
/// Uso: móvil plano sobre el suelo, con la parte superior apuntando al frente.
class InclinometroPage extends StatefulWidget {
  const InclinometroPage({super.key});

  @override
  State<InclinometroPage> createState() => _InclinometroPageState();
}

class _InclinometroPageState extends State<InclinometroPage>
    with SingleTickerProviderStateMixin {
  static const double _tol = 0.5; // grados para considerar "nivelado"

  late final AnimationController _anim;
  StreamSubscription<AccelerometerEvent>? _sub;

  double _roll = 0; // + = lado derecho bajo
  double _pitch = 0; // + = morro alto
  double _rollOff = 0;
  double _pitchOff = 0;
  bool _primera = true;

  double _via = 200; // cm entre ruedas izquierda y derecha
  double _batalla = 380; // cm entre eje delantero y trasero

  @override
  void initState() {
    super.initState();
    _anim = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 3),
    )..repeat();
    SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
    _sub = accelerometerEventStream(
      samplingPeriod: SensorInterval.uiInterval,
    ).listen((e) {
      final r = math.atan2(-e.x, e.z) * 180 / math.pi;
      final p = math.atan2(-e.y, e.z) * 180 / math.pi;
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
    SystemChrome.setPreferredOrientations(DeviceOrientation.values);
    super.dispose();
  }

  double get _rollC => _roll - _rollOff;
  double get _pitchC => _pitch - _pitchOff;
  bool get _estaCalibrado => _rollOff != 0 || _pitchOff != 0;

  double _cuna(double grados, double distanciaCm) =>
      math.tan(grados.abs() * math.pi / 180) * distanciaCm;

  Color _colorPara(double grados) {
    final a = grados.abs();
    if (a <= _tol) return Colors.green.shade600;
    if (a <= 3) return Colors.amber.shade700;
    return Colors.red.shade600;
  }

  String _consejo() {
    final lateral = _rollC.abs() > _tol;
    final frontal = _pitchC.abs() > _tol;
    if (!lateral && !frontal) return 'Autocaravana nivelada. Lista para aparcar.';
    final partes = <String>[];
    if (lateral) {
      final lado = _rollC > 0 ? 'derechas' : 'izquierdas';
      partes.add(
          'Calza las ruedas $lado: ${_cuna(_rollC, _via).toStringAsFixed(1)} cm');
    }
    if (frontal) {
      final eje = _pitchC > 0 ? 'traseras' : 'delanteras';
      partes.add(
          'Calza las ruedas $eje: ${_cuna(_pitchC, _batalla).toStringAsFixed(1)} cm');
    }
    return partes.join('\n');
  }

  void _calibrar() => setState(() {
        _rollOff = _roll;
        _pitchOff = _pitch;
      });

  void _quitarCalibracion() => setState(() {
        _rollOff = 0;
        _pitchOff = 0;
      });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final nivelado = _rollC.abs() <= _tol && _pitchC.abs() <= _tol;
    final peor = math.max(_rollC.abs(), _pitchC.abs());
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
                avatar: Icon(Icons.tune, size: 16, color: cs.primary),
                label: const Text('Calibrado'),
              ),
            ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Tarjeta principal con burbuja de nivel y lectura rápida
          Container(
            padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 14),
            decoration: BoxDecoration(
              color: cs.surfaceContainerLow,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: cs.outlineVariant.withOpacity(0.5)),
            ),
            child: Column(
              children: [
                _EstadoChip(nivelado: nivelado, color: colorEstado),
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
                      lineColor: cs.onSurface.withOpacity(0.45),
                      textColor: cs.onSurface.withOpacity(0.65),
                      nivelado: nivelado,
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  'Desnivel máximo: ${peor.toStringAsFixed(1)}°',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                        color: colorEstado,
                      ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Tarjetas Frontal y Lateral con silueta camper animada
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: _TarjetaVehiculo(
                  titulo: 'Frontal (Pitch)',
                  grados: _pitchC,
                  detalle: _pitchC.abs() <= _tol
                      ? 'Recto'
                      : (_pitchC > 0 ? 'Morro alto' : 'Morro bajo'),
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
            'El dibujo exagera la inclinación para facilitar la lectura visual.',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 12),

          // Recomendación de calzos
          AnimatedContainer(
            duration: const Duration(milliseconds: 300),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: (nivelado ? Colors.green : cs.primary).withOpacity(0.12),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: (nivelado ? Colors.green : cs.primary).withOpacity(0.35),
              ),
            ),
            child: Row(
              children: [
                Icon(
                  nivelado ? Icons.check_circle : Icons.build_circle_outlined,
                  color: nivelado ? Colors.green.shade600 : cs.primary,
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

          // Calibración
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
            'Calibra con el móvil apoyado en una superficie plana conocida.',
            style: Theme.of(context).textTheme.bodySmall,
          ),

          const Divider(height: 32),

          // Medidas de la autocaravana
          Text('Medidas de tu autocaravana',
              style: Theme.of(context).textTheme.titleSmall),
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

class _EstadoChip extends StatelessWidget {
  const _EstadoChip({required this.nivelado, required this.color});

  final bool nivelado;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: color.withOpacity(0.14),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: color.withOpacity(0.35)),
      ),
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 250),
        transitionBuilder: (child, anim) => FadeTransition(
          opacity: anim,
          child: ScaleTransition(scale: anim, child: child),
        ),
        child: Row(
          key: ValueKey(nivelado),
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              nivelado ? Icons.check_circle : Icons.warning_amber_rounded,
              color: color,
            ),
            const SizedBox(width: 8),
            Text(
              nivelado ? 'Nivelada' : 'Desnivelada',
              style: Theme.of(context)
                  .textTheme
                  .titleMedium
                  ?.copyWith(color: color, fontWeight: FontWeight.w700),
            ),
          ],
        ),
      ),
    );
  }
}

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
    final pct = math.tan(grados.abs() * math.pi / 180) * 100;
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
          Text(titulo, style: Theme.of(context).textTheme.labelLarge),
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
                    ?.copyWith(color: color, fontWeight: FontWeight.w700),
              ),
              const SizedBox(width: 6),
              Text(
                '${pct.toStringAsFixed(1)}%',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ),
          const SizedBox(height: 2),
          Text(detalle, style: Theme.of(context).textTheme.bodyMedium),
          const SizedBox(height: 8),
          SizedBox(
            height: 138,
            width: double.infinity,
            child: TweenAnimationBuilder<double>(
              tween: Tween<double>(begin: 0, end: grados),
              duration: const Duration(milliseconds: 250),
              curve: Curves.easeOut,
              builder: (context, valor, _) => CustomPaint(
                painter: _VehiculoPainter(
                  anim: anim,
                  angulo: valor,
                  objetivo: grados,
                  lateral: lateral,
                  color: color,
                  tinta: cs.onSurface,
                  relleno: cs.surface,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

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
          child: Text('$etiqueta\n${valor.round()} cm',
              style: Theme.of(context).textTheme.bodySmall),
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

/// Nivel de burbuja: la burbuja pulsa si está desnivelado y emite ondas
/// verdes cuando está nivelado.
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
        style: TextStyle(color: textColor, fontSize: 11, fontWeight: FontWeight.w500),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, o - Offset(tp.width / 2, tp.height / 2));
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
      Paint()..color = lineColor.withOpacity(0.06),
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
      _texto(canvas, '${d.toInt()}°', Offset(c.dx + rr + 12, c.dy - 9));
    }
    canvas.drawLine(Offset(c.dx - r, c.dy), Offset(c.dx + r, c.dy), fino);
    canvas.drawLine(Offset(c.dx, c.dy - r), Offset(c.dx, c.dy + r), fino);

    final tri = Path()
      ..moveTo(c.dx, c.dy - r + 4)
      ..lineTo(c.dx - 6, c.dy - r + 14)
      ..lineTo(c.dx + 6, c.dy - r + 14)
      ..close();
    canvas.drawPath(tri, Paint()..color = lineColor);
    _texto(canvas, 'Frente', Offset(c.dx, c.dy - r + 26));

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
            ..color = color.withOpacity((1 - fase) * 0.45)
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
      final pulso = 0.5 + 0.5 * math.sin(4 * math.pi * t);
      canvas.drawCircle(
        pos,
        br * 1.5,
        Paint()
          ..color = color.withOpacity(0.45)
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, 8 + 8 * pulso),
      );
    }

    canvas.drawCircle(pos, br, Paint()..color = color.withOpacity(0.92));
    canvas.drawCircle(
      pos,
      br,
      Paint()
        ..color = Colors.white.withOpacity(0.6)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5,
    );
  }

  @override
  bool shouldRepaint(covariant _NivelPainter old) =>
      old.roll != roll ||
      old.pitch != pitch ||
      old.color != color ||
      old.nivelado != nivelado;
}

/// Autocaravana capuchina detallada que se inclina con el móvil:
/// vista lateral (frontal = morro arriba/abajo) o vista trasera
/// (lateral = un lado más bajo que el otro).
class _VehiculoPainter extends CustomPainter {
  _VehiculoPainter({
    required this.anim,
    required this.angulo,
    required this.objetivo,
    required this.lateral,
    required this.color,
    required this.tinta,
    required this.relleno,
  }) : super(repaint: anim);

  final Animation<double> anim;
  final double angulo;
  final double objetivo;
  final bool lateral;
  final Color color;
  final Color tinta;
  final Color relleno;

  static const double _tol = 0.5;
  static const double _exag = 2.5;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.clipRect(Offset.zero & size);
    final suelo = size.height * 0.72;
    final u = math.min(
      size.width / (lateral ? 6.6 : 10.4),
      suelo / 5.1,
    );
    final cx = size.width / 2 + (lateral ? 0 : 0.2 * u);
    final t = anim.value;

    // Línea de referencia horizontal punteada
    final ref = Paint()
      ..color = tinta.withOpacity(0.32)
      ..strokeWidth = 1;
    for (double x = 0; x < size.width; x += 10) {
      canvas.drawLine(Offset(x, suelo), Offset(x + 5, suelo), ref);
    }

    canvas.save();
    canvas.translate(cx, suelo);
    final grados = (angulo * _exag).clamp(-15.0, 15.0).toDouble();
    canvas.rotate(grados * math.pi / 180 * (lateral ? 1 : -1));

    // Franja del terreno inclinado
    final w = size.width * 1.5;
    canvas.drawRect(
      Rect.fromLTRB(-w, 0, w, 0.35 * u),
      Paint()..color = color.withOpacity(0.18),
    );
    canvas.drawLine(
      Offset(-w, 0),
      Offset(w, 0),
      Paint()
        ..color = color
        ..strokeWidth = 2,
    );

    if (lateral) {
      _dibujarTrasera(canvas, u, t);
    } else {
      _dibujarLateral(canvas, u, t);
    }

    // Calzo + flecha animada bajo la rueda que hay que calzar
    if (objetivo.abs() > _tol) {
      final x = lateral
          ? (objetivo > 0 ? 1.75 : -1.75) * u
          : (objetivo > 0 ? -2.6 : 2.6) * u;
      final b = (0.5 + 0.5 * math.sin(4 * math.pi * t)) * 0.18 * u;

      // Pequeña cuña bajo la rueda
      final cuna = Path()
        ..moveTo(x - 0.55 * u, 0)
        ..lineTo(x + 0.55 * u, 0)
        ..lineTo(x + 0.55 * u, -0.22 * u)
        ..close();
      canvas.drawPath(cuna, Paint()..color = Colors.amber.shade700);

      // Flecha indicadora
      final flecha = Path()
        ..moveTo(x, 0.45 * u - b)
        ..lineTo(x + 0.42 * u, 0.98 * u - b)
        ..lineTo(x + 0.16 * u, 0.98 * u - b)
        ..lineTo(x + 0.16 * u, 1.5 * u - b)
        ..lineTo(x - 0.16 * u, 1.5 * u - b)
        ..lineTo(x - 0.16 * u, 0.98 * u - b)
        ..lineTo(x - 0.42 * u, 0.98 * u - b)
        ..close();
      canvas.drawPath(flecha, Paint()..color = Colors.amber.shade700);
    }

    canvas.restore();
  }

  Paint get _contorno => Paint()
    ..color = tinta.withOpacity(0.85)
    ..style = PaintingStyle.stroke
    ..strokeWidth = 2
    ..strokeJoin = StrokeJoin.round;

  Paint get _fino => Paint()
    ..color = tinta.withOpacity(0.62)
    ..style = PaintingStyle.stroke
    ..strokeWidth = 1.2;

  Paint get _cristal =>
      Paint()..color = const Color(0xFF7FB8E8).withOpacity(0.45);

  void _panelSolar(Canvas canvas, Rect rect, double u, double t) {
    final rr = RRect.fromRectAndRadius(rect, Radius.circular(0.06 * u));
    canvas.drawRRect(rr, Paint()..color = const Color(0xFF1F3A63));
    canvas.drawRRect(
      rr,
      Paint()
        ..color = const Color(0xFF6C9BEA)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1,
    );
    final celdas = Paint()
      ..color = const Color(0xFF6C9BEA).withOpacity(0.55)
      ..strokeWidth = 0.8;
    for (var i = 1; i < 6; i++) {
      final x = rect.left + i * rect.width / 6;
      canvas.drawLine(Offset(x, rect.top), Offset(x, rect.bottom), celdas);
    }

    final s = t / 0.6;
    if (s <= 1) {
      canvas.save();
      canvas.clipRRect(rr);
      final x0 = rect.left - 0.5 * u + s * (rect.width + 1.0 * u);
      final brillo = Path()
        ..moveTo(x0, rect.top)
        ..lineTo(x0 + 0.35 * u, rect.top)
        ..lineTo(x0 + 0.1 * u, rect.bottom)
        ..lineTo(x0 - 0.25 * u, rect.bottom)
        ..close();
      canvas.drawPath(brillo, Paint()..color = Colors.white.withOpacity(0.55));
      canvas.restore();
    }
  }

  void _rueda(Canvas canvas, double x, double u) {
    // Paso de rueda
    canvas.drawArc(
      Rect.fromCircle(center: Offset(x, -0.55 * u), radius: 0.68 * u),
      math.pi,
      math.pi,
      false,
      _contorno,
    );
    // Neumático + llanta + tapacubo
    canvas.drawCircle(
      Offset(x, -0.55 * u),
      0.54 * u,
      Paint()..color = tinta.withOpacity(0.88),
    );
    canvas.drawCircle(
      Offset(x, -0.55 * u),
      0.32 * u,
      Paint()..color = relleno,
    );
    canvas.drawCircle(
      Offset(x, -0.55 * u),
      0.13 * u,
      Paint()..color = tinta.withOpacity(0.65),
    );
  }

  void _dibujarLateral(Canvas canvas, double u, double t) {
    // Silueta con capuchina delantera (derecha = morro, izquierda = trasera)
    final cuerpo = Path()
      ..moveTo(-4.3 * u, -0.95 * u)
      ..lineTo(-4.3 * u, -3.85 * u)
      ..lineTo(2.4 * u, -3.85 * u)
      ..quadraticCurveTo(3.35 * u, -3.85 * u, 3.45 * u, -3.0 * u)
      ..lineTo(3.95 * u, -2.05 * u)
      ..lineTo(3.95 * u, -0.95 * u)
      ..close();
    canvas.drawPath(cuerpo, Paint()..color = relleno);
    canvas.drawPath(cuerpo, _contorno);

    // Franja decorativa lateral
    canvas.drawLine(
      Offset(-4.1 * u, -1.35 * u),
      Offset(3.75 * u, -1.35 * u),
      Paint()
        ..color = color.withOpacity(0.75)
        ..strokeWidth = 1.6,
    );

    // Claraboya en el techo
    canvas.drawRRect(
      RRect.fromLTRBR(
          -1.45 * u, -4.08 * u, -0.65 * u, -3.85 * u, Radius.circular(0.05 * u)),
      Paint()..color = tinta.withOpacity(0.35),
    );

    // Puerta de célula con ventanilla
    canvas.drawRRect(
      RRect.fromLTRBR(
          0.35 * u, -3.45 * u, 1.45 * u, -1.05 * u, Radius.circular(0.12 * u)),
      _fino,
    );
    canvas.drawRRect(
      RRect.fromLTRBR(
          0.55 * u, -3.2 * u, 1.25 * u, -2.25 * u, Radius.circular(0.1 * u)),
      _cristal,
    );
    canvas.drawRRect(
      RRect.fromLTRBR(
          0.55 * u, -3.2 * u, 1.25 * u, -2.25 * u, Radius.circular(0.1 * u)),
      _fino,
    );

    // Ventana trasera vivienda
    final ventana = RRect.fromLTRBR(
        -3.55 * u, -3.25 * u, -1.85 * u, -2.15 * u, Radius.circular(0.16 * u));
    canvas.drawRRect(ventana, _cristal);
    canvas.drawRRect(ventana, _fino);

    // Parabrisas / ventanilla de cabina
    final cabina = Path()
      ..moveTo(2.05 * u, -3.0 * u)
      ..lineTo(3.05 * u, -3.0 * u)
      ..lineTo(3.55 * u, -2.15 * u)
      ..lineTo(2.05 * u, -2.15 * u)
      ..close();
    canvas.drawPath(cabina, _cristal);
    canvas.drawPath(cabina, _fino);

    // Retrovisor y faro delantero
    canvas.drawRRect(
      RRect.fromLTRBR(
          2.65 * u, -2.75 * u, 3.05 * u, -2.35 * u, Radius.circular(0.08 * u)),
      Paint()..color = tinta.withOpacity(0.7),
    );
    canvas.drawRRect(
      RRect.fromLTRBR(
          3.65 * u, -1.8 * u, 3.92 * u, -1.45 * u, Radius.circular(0.06 * u)),
      Paint()..color = Colors.amber.shade400,
    );

    _rueda(canvas, -2.6 * u, u);
    _rueda(canvas, 2.6 * u, u);

    _panelSolar(
      canvas,
      Rect.fromLTRB(-3.75 * u, -4.22 * u, 0.25 * u, -3.92 * u),
      u,
      t,
    );
  }

  void _dibujarTrasera(Canvas canvas, double u, double t) {
    final cuerpo = RRect.fromLTRBR(
        -2.25 * u, -4.0 * u, 2.25 * u, -0.95 * u, Radius.circular(0.45 * u));
    canvas.drawRRect(cuerpo, Paint()..color = relleno);
    canvas.drawRRect(cuerpo, _contorno);

    // Luz superior de posición
    canvas.drawRRect(
      RRect.fromLTRBR(
          -0.55 * u, -4.12 * u, 0.55 * u, -3.98 * u, Radius.circular(0.04 * u)),
      Paint()..color = Colors.red.shade300,
    );

    // Retrovisores laterales
    canvas.drawRRect(
      RRect.fromLTRBR(
          -2.55 * u, -3.15 * u, -2.25 * u, -2.55 * u, Radius.circular(0.08 * u)),
      Paint()..color = tinta.withOpacity(0.72),
    );
    canvas.drawRRect(
      RRect.fromLTRBR(
          2.25 * u, -3.15 * u, 2.55 * u, -2.55 * u, Radius.circular(0.08 * u)),
      Paint()..color = tinta.withOpacity(0.72),
    );

    // Ventana trasera
    final ventana = RRect.fromLTRBR(
        -1.15 * u, -3.55 * u, 1.15 * u, -2.5 * u, Radius.circular(0.2 * u));
    canvas.drawRRect(ventana, _cristal);
    canvas.drawRRect(ventana, _fino);

    // Línea de acento
    canvas.drawLine(
      Offset(-2.05 * u, -2.35 * u),
      Offset(2.05 * u, -2.35 * u),
      Paint()
        ..color = color.withOpacity(0.75)
        ..strokeWidth = 1.5,
    );

    // Pilotos traseros
    final luz = Paint()..color = Colors.red.shade400;
    canvas.drawRRect(
        RRect.fromLTRBR(-2.05 * u, -2.25 * u, -1.68 * u, -1.25 * u,
            Radius.circular(0.1 * u)),
        luz);
    canvas.drawRRect(
        RRect.fromLTRBR(
            1.68 * u, -2.25 * u, 2.05 * u, -1.25 * u, Radius.circular(0.1 * u)),
        luz);

    // Portamatrículas y paragolpes inferior
    canvas.drawRRect(
        RRect.fromLTRBR(
            -0.65 * u, -1.75 * u, 0.65 * u, -1.25 * u, Radius.circular(0.08 * u)),
        Paint()..color = tinta.withOpacity(0.22));
    canvas.drawRRect(
        RRect.fromLTRBR(
            -2.05 * u, -1.05 * u, 2.05 * u, -0.78 * u, Radius.circular(0.1 * u)),
        Paint()..color = tinta.withOpacity(0.55));

    // Ruedas traseras
    final rueda = Paint()..color = tinta.withOpacity(0.88);
    canvas.drawRRect(
        RRect.fromLTRBR(
            -2.02 * u, -1.15 * u, -1.48 * u, 0, Radius.circular(0.12 * u)),
        rueda);
    canvas.drawRRect(
        RRect.fromLTRBR(
            1.48 * u, -1.15 * u, 2.02 * u, 0, Radius.circular(0.12 * u)),
        rueda);

    _panelSolar(
      canvas,
      Rect.fromLTRB(-1.65 * u, -4.32 * u, 1.65 * u, -4.02 * u),
      u,
      t,
    );
  }

  @override
  bool shouldRepaint(covariant _VehiculoPainter old) =>
      old.angulo != angulo ||
      old.objetivo != objetivo ||
      old.color != color ||
      old.lateral != lateral;
}
