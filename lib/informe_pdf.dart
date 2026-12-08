import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

/// INFORME PDF CAMPER SOLAR PRO (función Premium)
///
/// Genera un PDF de una o dos páginas con el resumen de la instalación:
/// balance energético, configuración del sistema y consumo de cada aparato.
///
/// Solo usa letras del alfabeto latino básico (con acentos y ñ), que
/// incluye la fuente estándar de los PDF.

class InformeConsumidor {
  const InformeConsumidor(this.nombre, this.potencia, this.horas);

  final String nombre;
  final double potencia; // W
  final double horas; // h/día

  double get wh => potencia * horas;
}

class DatosInforme {
  const DatosInforme({
    required this.tipoBateria,
    required this.capacidadAh,
    required this.profundidadUtil,
    required this.solar,
    required this.panelesW,
    required this.horasSol,
    required this.booster,
    required this.boosterA,
    required this.horasConduccion,
    required this.red230,
    required this.cargadorA,
    required this.horas230,
    required this.consumidores,
  });

  final String tipoBateria;
  final double capacidadAh;

  /// Parte de la batería que se puede usar (0 a 1).
  final double profundidadUtil;

  final bool solar;
  final double panelesW;
  final double horasSol;

  final bool booster;
  final double boosterA;
  final double horasConduccion;

  final bool red230;
  final double cargadorA;
  final double horas230;

  final List<InformeConsumidor> consumidores;

  // Mismas fórmulas que la pantalla de energía (sistema de 12 V).
  double get consumoDiario => consumidores.fold(0.0, (s, c) => s + c.wh);
  double get entradaSolar => solar ? panelesW * horasSol : 0;
  double get entradaBooster => booster ? boosterA * horasConduccion * 12 : 0;
  double get entrada230 => red230 ? cargadorA * 12 * horas230 : 0;
  double get entradaTotal => entradaSolar + entradaBooster + entrada230;
  double get balance => entradaTotal - consumoDiario;
  double get bateriaWh => capacidadAh * 12;
  double get bateriaUtilWh => bateriaWh * profundidadUtil;
  double get cobertura =>
      consumoDiario > 0 ? entradaTotal / consumoDiario : 1.0;

  /// Días que aguanta la batería sin recarga suficiente.
  /// Devuelve -1 si el sistema es autosuficiente.
  double get autonomiaDias {
    if (balance >= 0) return -1;

    return bateriaUtilWh / (consumoDiario - entradaTotal);
  }
}

// ------------------------------------------------------
// Colores
// ------------------------------------------------------

final PdfColor _azulOscuro = PdfColor.fromInt(0xFF0F172A);
final PdfColor _azul = PdfColor.fromInt(0xFF0284C7);
final PdfColor _ambar = PdfColor.fromInt(0xFFFBBF24);
final PdfColor _verde = PdfColor.fromInt(0xFF16A34A);
final PdfColor _naranja = PdfColor.fromInt(0xFFEA580C);
final PdfColor _rojo = PdfColor.fromInt(0xFFDC2626);
final PdfColor _gris = PdfColor.fromInt(0xFF64748B);
final PdfColor _grisClaro = PdfColor.fromInt(0xFFE2E8F0);
final PdfColor _fondo = PdfColor.fromInt(0xFFF1F5F9);

// ------------------------------------------------------
// Formato de números y fechas
// ------------------------------------------------------

/// Número con punto de millar y coma decimal. Ejemplo: 1.234,5
String _n(double v, [int dec = 0]) {
  final s = v.toStringAsFixed(dec);
  final partes = s.split('.');

  var ent = partes[0];
  final negativo = ent.startsWith('-');

  if (negativo) ent = ent.substring(1);

  final buf = StringBuffer();

  for (var i = 0; i < ent.length; i++) {
    if (i > 0 && (ent.length - i) % 3 == 0) buf.write('.');
    buf.write(ent[i]);
  }

  final decimales = partes.length > 1 ? ',${partes[1]}' : '';

  return '${negativo ? '-' : ''}$buf$decimales';
}

String _dos(int n) => n.toString().padLeft(2, '0');

String _fechaHora(DateTime d) =>
    '${_dos(d.day)}/${_dos(d.month)}/${d.year} ${_dos(d.hour)}:${_dos(d.minute)}';

String _nombreArchivo() {
  final d = DateTime.now();

  return 'informe-solar-${d.year}${_dos(d.month)}${_dos(d.day)}.pdf';
}

// ------------------------------------------------------
// Piezas del documento
// ------------------------------------------------------

pw.Widget _celda(
  String texto, {
  bool negrita = false,
  pw.Alignment alineacion = pw.Alignment.centerLeft,
  PdfColor? color,
  double tamano = 10,
}) {
  return pw.Padding(
    padding: const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 5),
    child: pw.Align(
      alignment: alineacion,
      child: pw.Text(
        texto,
        style: pw.TextStyle(
          fontSize: tamano,
          fontWeight: negrita ? pw.FontWeight.bold : pw.FontWeight.normal,
          color: color,
        ),
      ),
    ),
  );
}

pw.Widget _barra(
  double fraccion,
  PdfColor color, {
  double ancho = 100,
  double alto = 8,
}) {
  final f = fraccion.isNaN ? 0.0 : fraccion.clamp(0.0, 1.0).toDouble();

  return pw.Stack(
    children: [
      pw.Container(
        width: ancho,
        height: alto,
        decoration: pw.BoxDecoration(
          color: _grisClaro,
          borderRadius: pw.BorderRadius.circular(4),
        ),
      ),
      pw.Container(
        width: ancho * f,
        height: alto,
        decoration: pw.BoxDecoration(
          color: color,
          borderRadius: pw.BorderRadius.circular(4),
        ),
      ),
    ],
  );
}

pw.Widget _titulo(String texto) {
  return pw.Padding(
    padding: const pw.EdgeInsets.only(top: 16, bottom: 8),
    child: pw.Text(
      texto,
      style: pw.TextStyle(
        fontSize: 14,
        fontWeight: pw.FontWeight.bold,
        color: _azulOscuro,
      ),
    ),
  );
}

pw.Widget _caja(String titulo, String valor, String unidad, PdfColor color) {
  return pw.Container(
    padding: const pw.EdgeInsets.all(10),
    decoration: pw.BoxDecoration(
      color: _fondo,
      borderRadius: pw.BorderRadius.circular(8),
      border: pw.Border.all(color: _grisClaro, width: 1),
    ),
    child: pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Text(titulo, style: pw.TextStyle(fontSize: 9, color: _gris)),
        pw.SizedBox(height: 4),
        pw.Text(
          valor,
          style: pw.TextStyle(
            fontSize: 17,
            fontWeight: pw.FontWeight.bold,
            color: color,
          ),
        ),
        pw.Text(unidad, style: pw.TextStyle(fontSize: 9, color: _gris)),
      ],
    ),
  );
}

pw.TableBorder _bordeTabla() {
  return pw.TableBorder(
    horizontalInside: pw.BorderSide(color: _grisClaro, width: 0.7),
    bottom: pw.BorderSide(color: _grisClaro, width: 0.7),
  );
}

pw.TableRow _filaCabecera(List<String> textos, List<bool> derecha) {
  return pw.TableRow(
    decoration: pw.BoxDecoration(color: _azulOscuro),
    children: [
      for (var i = 0; i < textos.length; i++)
        _celda(
          textos[i],
          negrita: true,
          color: PdfColors.white,
          tamano: 9,
          alineacion:
              derecha[i] ? pw.Alignment.centerRight : pw.Alignment.centerLeft,
        ),
    ],
  );
}

// ------------------------------------------------------
// Documento
// ------------------------------------------------------

Future<Uint8List> generarInformePdf(DatosInforme d) async {
  final doc = pw.Document(
    title: 'Informe de instalacion solar',
    author: 'Camper Solar Pro',
    creator: 'Camper Solar Pro',
  );

  final autosuficiente = d.balance >= 0;
  final autonomia = d.autonomiaDias;

  final colorEstado = autosuficiente
      ? _verde
      : (autonomia >= 1 ? _naranja : _rojo);

  final consumidores = [...d.consumidores]
    ..sort((a, b) => b.wh.compareTo(a.wh));

  final maxBalance = [d.entradaTotal, d.consumoDiario, 1.0]
      .reduce((a, b) => a > b ? a : b);

  final textoVeredicto = autosuficiente
      ? 'Sistema autosuficiente: sobran ${_n(d.balance)} Wh al día. '
          'La energía generada cubre el consumo.'
      : 'Déficit diario de ${_n(-d.balance)} Wh. Sin otra fuente de '
          'carga, la batería aguantaría unos ${_n(autonomia, 1)} días.';

  doc.addPage(
    pw.MultiPage(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.all(32),
      footer: (pw.Context c) => pw.Padding(
        padding: const pw.EdgeInsets.only(top: 10),
        child: pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
          children: [
            pw.Text(
              'Generado con Camper Solar Pro',
              style: pw.TextStyle(fontSize: 8, color: _gris),
            ),
            pw.Text(
              'Página ${c.pageNumber} de ${c.pagesCount}',
              style: pw.TextStyle(fontSize: 8, color: _gris),
            ),
          ],
        ),
      ),
      build: (pw.Context c) => [
        // Cabecera
        pw.Container(
          padding: const pw.EdgeInsets.all(18),
          decoration: pw.BoxDecoration(
            color: _azulOscuro,
            borderRadius: pw.BorderRadius.circular(10),
          ),
          child: pw.Row(
            children: [
              pw.Expanded(
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text(
                      'Informe de instalación solar',
                      style: pw.TextStyle(
                        fontSize: 20,
                        fontWeight: pw.FontWeight.bold,
                        color: PdfColors.white,
                      ),
                    ),
                    pw.SizedBox(height: 4),
                    pw.Text(
                      'Camper Solar Pro',
                      style: pw.TextStyle(fontSize: 11, color: _ambar),
                    ),
                  ],
                ),
              ),
              pw.Text(
                _fechaHora(DateTime.now()),
                style: const pw.TextStyle(fontSize: 10, color: PdfColors.white),
              ),
            ],
          ),
        ),

        // Resumen
        _titulo('Resumen diario'),

        pw.Row(
          children: [
            pw.Expanded(
              child: _caja(
                'Consumo',
                _n(d.consumoDiario),
                'Wh al día',
                _rojo,
              ),
            ),
            pw.SizedBox(width: 8),
            pw.Expanded(
              child: _caja(
                'Energía generada',
                _n(d.entradaTotal),
                'Wh al día',
                _azul,
              ),
            ),
            pw.SizedBox(width: 8),
            pw.Expanded(
              child: _caja(
                'Balance',
                '${d.balance >= 0 ? '+' : ''}${_n(d.balance)}',
                'Wh al día',
                colorEstado,
              ),
            ),
            pw.SizedBox(width: 8),
            pw.Expanded(
              child: _caja(
                'Autonomía',
                autosuficiente ? 'Ilimitada' : _n(autonomia, 1),
                autosuficiente ? 'autosuficiente' : 'días sin recarga',
                colorEstado,
              ),
            ),
          ],
        ),

        pw.SizedBox(height: 10),

        pw.Container(
          width: double.infinity,
          padding: const pw.EdgeInsets.all(10),
          decoration: pw.BoxDecoration(
            color: _fondo,
            borderRadius: pw.BorderRadius.circular(8),
            border: pw.Border.all(color: colorEstado, width: 1.2),
          ),
          child: pw.Text(
            textoVeredicto,
            style: pw.TextStyle(
              fontSize: 11,
              fontWeight: pw.FontWeight.bold,
              color: colorEstado,
            ),
          ),
        ),

        pw.SizedBox(height: 10),

        pw.Row(
          children: [
            pw.Text(
              'Cobertura del consumo: ${_n(d.cobertura * 100)} %',
              style: pw.TextStyle(fontSize: 10, color: _gris),
            ),
            pw.SizedBox(width: 10),
            _barra(d.cobertura, colorEstado, ancho: 160),
          ],
        ),

        // Balance por fuentes
        _titulo('Balance energético'),

        for (final f in [
          ['Paneles solares', d.entradaSolar, _ambar],
          ['Booster del alternador', d.entradaBooster, _azul],
          ['Toma de 230 V', d.entrada230, PdfColor.fromInt(0xFF9333EA)],
          ['Total generado', d.entradaTotal, _verde],
          ['Consumo de los aparatos', d.consumoDiario, _rojo],
        ])
          pw.Padding(
            padding: const pw.EdgeInsets.only(bottom: 6),
            child: pw.Row(
              children: [
                pw.SizedBox(
                  width: 130,
                  child: pw.Text(
                    f[0] as String,
                    style: const pw.TextStyle(fontSize: 10),
                  ),
                ),
                _barra(
                  (f[1] as double) / maxBalance,
                  f[2] as PdfColor,
                  ancho: 250,
                  alto: 10,
                ),
                pw.SizedBox(width: 8),
                pw.Text(
                  '${_n(f[1] as double)} Wh',
                  style: pw.TextStyle(
                    fontSize: 10,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),

        // Sistema
        _titulo('Configuración del sistema'),

        pw.Table(
          border: _bordeTabla(),
          columnWidths: {
            0: const pw.FlexColumnWidth(2.2),
            1: const pw.FlexColumnWidth(4.4),
            2: const pw.FlexColumnWidth(2.6),
          },
          children: [
            _filaCabecera(
              ['Elemento', 'Configuración', 'Energía'],
              [false, false, true],
            ),
            pw.TableRow(
              children: [
                _celda('Batería', negrita: true),
                _celda(
                  '${d.tipoBateria} - ${_n(d.capacidadAh)} Ah a 12 V - '
                  '${_n(d.profundidadUtil * 100)} % utilizable',
                ),
                _celda(
                  '${_n(d.bateriaWh)} Wh '
                  '(${_n(d.bateriaUtilWh)} Wh útiles)',
                  alineacion: pw.Alignment.centerRight,
                ),
              ],
            ),
            pw.TableRow(
              children: [
                _celda('Paneles solares', negrita: true),
                _celda(
                  d.solar
                      ? '${_n(d.panelesW)} W - ${_n(d.horasSol, 1)} h de sol pico'
                      : 'No incluidos en el cálculo',
                ),
                _celda(
                  '+${_n(d.entradaSolar)} Wh/día',
                  alineacion: pw.Alignment.centerRight,
                ),
              ],
            ),
            pw.TableRow(
              children: [
                _celda('Booster alternador', negrita: true),
                _celda(
                  d.booster
                      ? '${_n(d.boosterA)} A - ${_n(d.horasConduccion, 1)} h de '
                          'conducción al día'
                      : 'No incluido en el cálculo',
                ),
                _celda(
                  '+${_n(d.entradaBooster)} Wh/día',
                  alineacion: pw.Alignment.centerRight,
                ),
              ],
            ),
            pw.TableRow(
              children: [
                _celda('Toma exterior 230 V', negrita: true),
                _celda(
                  d.red230
                      ? 'Cargador de ${_n(d.cargadorA)} A (12 V) - '
                          '${_n(d.horas230, 1)} h conectado al día'
                      : 'No incluida en el cálculo',
                ),
                _celda(
                  '+${_n(d.entrada230)} Wh/día',
                  alineacion: pw.Alignment.centerRight,
                ),
              ],
            ),
          ],
        ),

        // Consumidores
        _titulo('Consumo de los aparatos'),

        if (consumidores.isEmpty)
          pw.Text(
            'No hay aparatos en la lista.',
            style: pw.TextStyle(fontSize: 10, color: _gris),
          )
        else
          pw.Table(
            border: _bordeTabla(),
            columnWidths: {
              0: const pw.FlexColumnWidth(3),
              1: const pw.FixedColumnWidth(54),
              2: const pw.FixedColumnWidth(50),
              3: const pw.FixedColumnWidth(62),
              4: const pw.FixedColumnWidth(96),
            },
            children: [
              _filaCabecera(
                ['Aparato', 'Potencia', 'Horas/día', 'Wh/día', 'Parte del consumo'],
                [false, true, true, true, false],
              ),
              for (final a in consumidores)
                pw.TableRow(
                  children: [
                    _celda(a.nombre),
                    _celda(
                      '${_n(a.potencia, a.potencia % 1 == 0 ? 0 : 1)} W',
                      alineacion: pw.Alignment.centerRight,
                    ),
                    _celda(
                      '${_n(a.horas, a.horas % 1 == 0 ? 0 : 1)} h',
                      alineacion: pw.Alignment.centerRight,
                    ),
                    _celda(
                      _n(a.wh),
                      negrita: true,
                      alineacion: pw.Alignment.centerRight,
                    ),
                    pw.Padding(
                      padding: const pw.EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 7,
                      ),
                      child: pw.Row(
                        children: [
                          _barra(
                            d.consumoDiario > 0 ? a.wh / d.consumoDiario : 0,
                            _rojo,
                            ancho: 50,
                          ),
                          pw.SizedBox(width: 4),
                          pw.Text(
                            '${_n(d.consumoDiario > 0 ? a.wh / d.consumoDiario * 100 : 0)}%',
                            style: const pw.TextStyle(fontSize: 8),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              pw.TableRow(
                decoration: pw.BoxDecoration(color: _fondo),
                children: [
                  _celda('Total', negrita: true),
                  _celda(''),
                  _celda(''),
                  _celda(
                    _n(d.consumoDiario),
                    negrita: true,
                    alineacion: pw.Alignment.centerRight,
                  ),
                  _celda(''),
                ],
              ),
            ],
          ),

        // Notas
        _titulo('Notas'),

        pw.Text(
          '- Energía diaria (Wh) = potencia (W) x horas de uso al día.\n'
          '- La energía de la batería se calcula con un sistema de 12 V.\n'
          '- Las horas de sol pico son las horas equivalentes a pleno sol '
          'al día; dependen de la época del año y del lugar.\n'
          '- Es una estimación orientativa. El rendimiento real varía con '
          'la sombra, la temperatura, el estado de la batería y el cableado.',
          style: pw.TextStyle(fontSize: 9, color: _gris, lineSpacing: 3),
        ),
      ],
    ),
  );

  return doc.save();
}

// ------------------------------------------------------
// Acciones
// ------------------------------------------------------

/// Abre el menú de compartir del móvil (WhatsApp, correo, Drive, Archivos).
Future<void> compartirInforme(DatosInforme d) async {
  final bytes = await generarInformePdf(d);

  await Printing.sharePdf(bytes: bytes, filename: _nombreArchivo());
}

/// Muestra la vista previa y permite imprimir o guardar como PDF.
Future<void> vistaPreviaInforme(DatosInforme d) async {
  final bytes = await generarInformePdf(d);

  await Printing.layoutPdf(
    name: _nombreArchivo(),
    onLayout: (_) async => bytes,
  );
}
