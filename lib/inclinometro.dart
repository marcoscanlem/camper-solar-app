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
          'Calza las ruedas $lado:${_cuna(_rollC, _via).toStringAsFixed(1)} cm');
    }
    if (frontal) {
      final eje = _pitchC > 0 ? 'traseras' : 'delanteras';
      partes.add(
          'Calza las ruedas $eje:${_cuna(_pitchC, _batalla).toStringAsFixed(1)} cm');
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
                      textColor: cs.onSurface.withOpacity(0.
