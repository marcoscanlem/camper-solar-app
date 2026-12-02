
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

  final Color _blanco = const Color(0xFFF4F6FA);
  final Color _cristal = const Color(0xFF172638);
  final Color _azul = const Color(0xFF2878B9);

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

    // 1. SUELO FIJO: nunca gira con el vehículo.
    final sombra = Paint()
      ..color = Colors.black.withValues(alpha: 0.13)
      ..maskFilter = const MaskFilter.blur(
        BlurStyle.normal, 5,
      );

    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(cx, suelo + 3),
        width: size.width * 0.75,
        height: 7,
      ),
      sombra,
    );

    canvas.drawLine(
      Offset(0, suelo),
      Offset(size.width, suelo),
      Paint()
        ..color = color.withValues(alpha: 0.8)
        ..strokeWidth = 2.5,
    );

    // 2. CALZO ANIMADO.
    if (objetivo.abs() > _tol) {
      final x = lateral
          ? (objetivo > 0 ? 1.75 : -1.75) * u
          : (objetivo > 0 ? -2.6 : 2.6) * u;

      final pulso = 0.5 +
          0.5 * math.sin(t * math.pi * 2);

      final altura = 0.22 * u;

      final cuña = Path()
        ..moveTo(cx + x - 0.55 * u, suelo)
        ..lineTo(cx + x + 0.55 * u, suelo)
        ..lineTo(cx + x + 0.55 * u, suelo - altura)
        ..close();

      canvas.drawPath(
        cuña,
        Paint()..color = Colors.amber.shade700,
      );

      canvas.drawPath(
        cuña,
        Paint()
          ..color = Colors.white.withValues(alpha: 0.35)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1,
      );

      // Flecha animada que indica dónde actuar.
      final flecha = Path()
        ..moveTo(cx + x, suelo - altura - 5 - pulso * 5)
        ..lineTo(cx + x + 0.30 * u,
            suelo - altura - 0.35 * u - pulso * 5)
        ..lineTo(cx + x + 0.12 * u,
            suelo - altura - 0.35 * u - pulso * 5)
        ..lineTo(cx + x + 0.12 * u,
            suelo - altura - 0.75 * u - pulso * 5)
        ..lineTo(cx + x - 0.12 * u,
            suelo - altura - 0.75 * u - pulso * 5)
        ..lineTo(cx + x - 0.12 * u,
            suelo - altura - 0.35 * u - pulso * 5)
        ..lineTo(cx + x - 0.30 * u,
            suelo - altura - 0.35 * u - pulso * 5)
        ..close();

      canvas.drawPath(
        flecha,
        Paint()
          ..color = Colors.amber.shade600
          ..maskFilter = const MaskFilter.blur(
            BlurStyle.normal, 1,
          ),
      );
    }

    // 3. RUEDAS: permanecen apoyadas en el suelo.
    if (lateral) {
      _rueda(canvas, cx - 1.75 * u, suelo, u, 0.45);
      _rueda(canvas, cx + 1.75 * u, suelo, u, 0.45);
    } else {
      _rueda(canvas, cx - 2.6 * u, suelo, u, 0.58);
      _rueda(canvas, cx + 2.6 * u, suelo, u, 0.58);
    }

    // 4. CARROCERÍA: se inclina respecto al suelo.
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

  Paint get _carroceria => Paint()..color = _blanco;

  Paint get _ventana => Paint()..color = _cristal;

  Paint get _borde => Paint()
    ..color = const Color(0xFFB7C5D5)
    ..style = PaintingStyle.stroke
    ..strokeWidth = 1.3;

  void _rueda(
    Canvas canvas,
    double x,
    double suelo,
    double u,
    double escala,
  ) {
    final r = escala * u;
    final centro = Offset(x, suelo - r);

    // Sombra de la rueda.
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(x, suelo + 1),
        width: r * 2.3,
        height: 4,
      ),
      Paint()..color = Colors.black.withValues(alpha: 0.18),
    );

    // Neumático.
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
      final x = rect.left + rect.width * i / 7;
      canvas.drawLine(
        Offset(x, rect.top),
        Offset(x, rect.bottom),
        lineas,
      );
    }

    canvas.drawLine(
      Offset(rect.left, rect.center.dy),
      Offset(rect.right, rect.center.dy),
      lineas,
    );

    // Reflejo animado del panel.
    final fase = t % 1;
    final x = rect.left - u + fase * (rect.width + 2 * u);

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

  void _dibujarLateral(
    Canvas canvas,
    double cx,
    double suelo,
    double u,
    double t,
  ) {
    // Carrocería principal.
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
          BlurStyle.normal, 1.5,
        ),
    );

    canvas.drawPath(cuerpo, _carroceria);

    canvas.drawPath(
      cuerpo,
      Paint()
        ..color = const Color(0xFFB8C6D5)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2,
    );

    // Franja inferior de la autocaravana.
    canvas.drawLine(
      Offset(cx - 4.1 * u, suelo - 1.0 * u),
      Offset(cx + 3.85 * u, suelo - 1.0 * u),
      Paint()
        ..color = const Color(0xFFD1D9E3)
        ..strokeWidth = 3,
    );

    // Ventana vivienda.
    final ventana = RRect.fromLTRBR(
      cx - 2.35 * u,
      suelo - 3.3 * u,
      cx - 0.65 * u,
      suelo - 2.15 * u,
      Radius.circular(0.18 * u),
    );

    canvas.drawRRect(ventana, _ventana);
    canvas.drawRRect(ventana, _borde);

    // Ventana trasera.
    final ventana2 = RRect.fromLTRBR(
      cx - 3.85 * u,
      suelo - 3.25 * u,
      cx - 2.65 * u,
      suelo - 2.2 * u,
      Radius.circular(0.15 * u),
    );

    canvas.drawRRect(ventana2, _ventana);
    canvas.drawRRect(ventana2, _borde);

    // Ventana de la cabina.
    final cabina = Path()
      ..moveTo(cx + 2.15 * u, suelo - 2.7 * u)
      ..lineTo(cx + 2.95 * u, suelo - 2.7 * u)
      ..lineTo(cx + 3.4 * u, suelo - 1.95 * u)
      ..lineTo(cx + 2.15 * u, suelo - 1.95 * u)
      ..close();

    canvas.drawPath(cabina, _ventana);
    canvas.drawPath(cabina, _borde);

    // Puerta.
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

    // Parabrisas y retrovisor.
    canvas.drawPath(
      Path()
        ..moveTo(cx + 2.0 * u, suelo - 2.8 * u)
        ..lineTo(cx + 3.05 * u, suelo - 2.8 * u)
        ..lineTo(cx + 3.48 * u, suelo - 2.05 * u)
        ..lineTo(cx + 2.0 * u, suelo - 2.05 * u)
        ..close(),
      Paint()..color = const Color(0xFF253B52),
    );

    canvas.drawLine(
      Offset(cx + 3.35 * u, suelo - 2.75 * u),
      Offset(cx + 3.65 * u, suelo - 2.95 * u),
      Paint()
        ..color = const Color(0xFF68788B)
        ..strokeWidth = 2,
    );

    // Faro delantero.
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

    // Piloto trasero.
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

    // Claraboya.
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

    // Panel solar.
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

    // Sombra inferior de la carrocería.
    canvas.drawLine(
      Offset(cx - 3.9 * u, suelo - 0.86 * u),
      Offset(cx + 3.8 * u, suelo - 0.86 * u),
      Paint()
        ..color = const Color(0xFF8995A5)
        ..strokeWidth = 2,
    );
  }

  void _dibujarTrasera(
    Canvas canvas,
    double cx,
    double suelo,
    double u,
    double t,
  ) {
    // Carrocería trasera.
    final cuerpo = RRect.fromLTRBR(
      cx - 2.2 * u,
      suelo - 3.9 * u,
      cx + 2.2 * u,
      suelo - 0.85 * u,
      Radius.circular(0.38 * u),
    );

    canvas.drawRRect(cuerpo, _carroceria);
    canvas.drawRRect(cuerpo, _borde);

    // Ventana panorámica.
    final ventana = RRect.fromLTRBR(
      cx - 1.35 * u,
      suelo - 3.45 * u,
      cx + 1.35 * u,
      suelo - 2.4 * u,
      Radius.circular(0.2 * u),
    );

    canvas.drawRRect(ventana, _ventana);
    canvas.drawRRect(ventana, _borde);

    // Marco y detalles de ventana.
    canvas.drawLine(
      Offset(cx, suelo - 3.4 * u),
      Offset(cx, suelo - 2.45 * u),
      Paint()
        ..color = const Color(0xFF64748B)
        ..strokeWidth = 1,
    );

    // Pilotos traseros.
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

    // Matrícula.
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

    // Paragolpes.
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

    // Panel solar.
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
