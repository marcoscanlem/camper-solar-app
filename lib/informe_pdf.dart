import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import 'idiomas.dart';

/// INFORME PDF CAMPERPRO (función Premium)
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
// Textos en cinco idiomas: español, English, Deutsch, Français, Italiano
// (solo letras latinas con acentos: la fuente estándar del PDF las incluye)
// ------------------------------------------------------

const Map<String, List<String>> _tx = {
  'titulo': [
    'Informe de instalación solar',
    'Solar installation report',
    'Bericht zur Solaranlage',
    "Rapport de l'installation solaire",
    "Report dell'impianto solare",
  ],
  'resumen': ['Resumen diario', 'Daily summary', 'Tageszusammenfassung', 'Résumé quotidien', 'Riepilogo giornaliero'],
  'c_consumo': ['Consumo', 'Consumption', 'Verbrauch', 'Consommation', 'Consumo'],
  'c_generada': ['Energía generada', 'Generated energy', 'Erzeugte Energie', 'Énergie produite', 'Energia generata'],
  'c_balance': ['Balance', 'Balance', 'Bilanz', 'Bilan', 'Bilancio'],
  'c_autonomia': ['Autonomía', 'Autonomy', 'Autonomie', 'Autonomie', 'Autonomia'],
  'wh_dia': ['Wh al día', 'Wh per day', 'Wh pro Tag', 'Wh par jour', 'Wh al giorno'],
  'ilimitada': ['Ilimitada', 'Unlimited', 'Unbegrenzt', 'Illimitée', 'Illimitata'],
  'autosuf': ['autosuficiente', 'self-sufficient', 'autark', 'autosuffisant', 'autosufficiente'],
  'dias_sin': [
    'días sin recarga',
    'days without recharge',
    'Tage ohne Aufladung',
    'jours sans recharge',
    'giorni senza ricarica',
  ],
  'ver_ok': [
    'Sistema autosuficiente: sobran {0} Wh al día. La energía generada cubre el consumo.',
    'Self-sufficient system: {0} Wh per day to spare. The generated energy covers the consumption.',
    'Autarkes System: {0} Wh pro Tag übrig. Die erzeugte Energie deckt den Verbrauch.',
    "Système autosuffisant : {0} Wh par jour en surplus. L'énergie produite couvre la consommation.",
    "Sistema autosufficiente: avanzano {0} Wh al giorno. L'energia generata copre il consumo.",
  ],
  'ver_def': [
    'Déficit diario de {0} Wh. Sin otra fuente de carga, la batería aguantaría unos {1} días.',
    'Daily deficit of {0} Wh. With no other charging source, the battery would last about {1} days.',
    'Tägliches Defizit von {0} Wh. Ohne weitere Ladequelle hält die Batterie etwa {1} Tage.',
    'Déficit quotidien de {0} Wh. Sans autre source de charge, la batterie tiendrait environ {1} jours.',
    'Deficit giornaliero di {0} Wh. Senza altre fonti di ricarica, la batteria durerebbe circa {1} giorni.',
  ],
  'cobertura': [
    'Cobertura del consumo: {0} %',
    'Consumption coverage: {0} %',
    'Verbrauchsdeckung: {0} %',
    'Couverture de la consommation : {0} %',
    'Copertura del consumo: {0} %',
  ],
  'bal_t': ['Balance energético', 'Energy balance', 'Energiebilanz', 'Bilan énergétique', 'Bilancio energetico'],
  'f_solar': ['Paneles solares', 'Solar panels', 'Solarpanels', 'Panneaux solaires', 'Pannelli solari'],
  'f_booster': [
    'Booster del alternador',
    'Alternator booster',
    'Lichtmaschinen-Booster',
    "Booster de l'alternateur",
    "Booster dell'alternatore",
  ],
  'f_230': ['Toma de 230 V', '230 V hookup', '230-V-Anschluss', 'Prise 230 V', 'Presa 230 V'],
  'f_total': ['Total generado', 'Total generated', 'Gesamt erzeugt', 'Total produit', 'Totale generato'],
  'f_consumo': [
    'Consumo de los aparatos',
    'Appliance consumption',
    'Verbrauch der Geräte',
    'Consommation des appareils',
    'Consumo degli apparecchi',
  ],
  'conf_t': [
    'Configuración del sistema',
    'System configuration',
    'Systemkonfiguration',
    'Configuration du système',
    'Configurazione del sistema',
  ],
  'h_elem': ['Elemento', 'Item', 'Element', 'Élément', 'Elemento'],
  'h_conf': ['Configuración', 'Configuration', 'Konfiguration', 'Configuration', 'Configurazione'],
  'h_ener': ['Energía', 'Energy', 'Energie', 'Énergie', 'Energia'],
  'r_bateria': ['Batería', 'Battery', 'Batterie', 'Batterie', 'Batteria'],
  'r_booster': [
    'Booster alternador',
    'Alternator booster',
    'Lichtmaschinen-Booster',
    'Booster alternateur',
    'Booster alternatore',
  ],
  'r_230': [
    'Toma exterior 230 V',
    'External 230 V hookup',
    'Externer 230-V-Anschluss',
    'Prise extérieure 230 V',
    'Presa esterna 230 V',
  ],
  'bat_cfg': [
    '{0} - {1} Ah a 12 V - {2} % utilizable',
    '{0} - {1} Ah at 12 V - {2} % usable',
    '{0} - {1} Ah bei 12 V - {2} % nutzbar',
    '{0} - {1} Ah à 12 V - {2} % utilisable',
    '{0} - {1} Ah a 12 V - {2} % utilizzabile',
  ],
  'bat_wh': [
    '{0} Wh ({1} Wh útiles)',
    '{0} Wh ({1} Wh usable)',
    '{0} Wh ({1} Wh nutzbar)',
    '{0} Wh ({1} Wh utiles)',
    '{0} Wh ({1} Wh utili)',
  ],
  'sol_cfg': [
    '{0} W - {1} h de sol pico',
    '{0} W - {1} peak sun hours',
    '{0} W - {1} Spitzensonnenstunden',
    '{0} W - {1} h de soleil de pointe',
    '{0} W - {1} ore di sole di picco',
  ],
  'no_incl_p': [
    'No incluidos en el cálculo',
    'Not included in the calculation',
    'Nicht in der Berechnung enthalten',
    'Non inclus dans le calcul',
    'Non inclusi nel calcolo',
  ],
  'no_incl_s': [
    'No incluido en el cálculo',
    'Not included in the calculation',
    'Nicht in der Berechnung enthalten',
    'Non inclus dans le calcul',
    'Non incluso nel calcolo',
  ],
  'no_incl_f': [
    'No incluida en el cálculo',
    'Not included in the calculation',
    'Nicht in der Berechnung enthalten',
    'Non incluse dans le calcul',
    'Non inclusa nel calcolo',
  ],
  'mas_wh': ['+{0} Wh/día', '+{0} Wh/day', '+{0} Wh/Tag', '+{0} Wh/jour', '+{0} Wh/giorno'],
  'boo_cfg': [
    '{0} A - {1} h de conducción al día',
    '{0} A - {1} driving hours per day',
    '{0} A - {1} Fahrstunden pro Tag',
    '{0} A - {1} h de conduite par jour',
    '{0} A - {1} ore di guida al giorno',
  ],
  'c230_cfg': [
    'Cargador de {0} A (12 V) - {1} h conectado al día',
    '{0} A (12 V) charger - {1} h connected per day',
    '{0}-A-Ladegerät (12 V) - {1} h pro Tag angeschlossen',
    'Chargeur de {0} A (12 V) - {1} h branché par jour',
    'Caricatore da {0} A (12 V) - {1} h collegato al giorno',
  ],
  'sin_ap': [
    'No hay aparatos en la lista.',
    'There are no appliances in the list.',
    'Es sind keine Geräte in der Liste.',
    'Aucun appareil dans la liste.',
    'Nessun apparecchio nella lista.',
  ],
  'h_ap': ['Aparato', 'Appliance', 'Gerät', 'Appareil', 'Apparecchio'],
  'h_pot': ['Potencia', 'Power', 'Leistung', 'Puissance', 'Potenza'],
  'h_hdia': ['Horas/día', 'Hours/day', 'Std./Tag', 'Heures/jour', 'Ore/giorno'],
  'h_whdia': ['Wh/día', 'Wh/day', 'Wh/Tag', 'Wh/jour', 'Wh/giorno'],
  'h_parte': [
    'Parte del consumo',
    'Share of consumption',
    'Verbrauchsanteil',
    'Part de la consommation',
    'Quota del consumo',
  ],
  'total': ['Total', 'Total', 'Gesamt', 'Total', 'Totale'],
  'notas_t': ['Notas', 'Notes', 'Hinweise', 'Notes', 'Note'],
  'notas_txt': [
    '- Energía diaria (Wh) = potencia (W) x horas de uso al día.\n'
        '- La energía de la batería se calcula con un sistema de 12 V.\n'
        '- Las horas de sol pico son las horas equivalentes a pleno sol '
        'al día; dependen de la época del año y del lugar.\n'
        '- Es una estimación orientativa. El rendimiento real varía con '
        'la sombra, la temperatura, el estado de la batería y el cableado.',
    '- Daily energy (Wh) = power (W) x hours of use per day.\n'
        '- Battery energy is calculated for a 12 V system.\n'
        '- Peak sun hours are the hours equivalent to full sun per day; '
        'they depend on the season and the location.\n'
        '- This is an approximate estimate. Actual performance varies with '
        'shade, temperature, battery condition and wiring.',
    '- Tagesenergie (Wh) = Leistung (W) x Nutzungsstunden pro Tag.\n'
        '- Die Batterieenergie wird für ein 12-V-System berechnet.\n'
        '- Spitzensonnenstunden sind die Stunden mit voller Sonneneinstrahlung '
        'pro Tag; sie hängen von Jahreszeit und Standort ab.\n'
        '- Dies ist eine ungefähre Schätzung. Die tatsächliche Leistung '
        'hängt von Schatten, Temperatur, Batteriezustand und Verkabelung ab.',
    "- Énergie quotidienne (Wh) = puissance (W) x heures d'utilisation par jour.\n"
        '- L\'énergie de la batterie est calculée pour un système de 12 V.\n'
        '- Les heures de soleil de pointe sont les heures équivalentes à plein '
        'soleil par jour ; elles dépendent de la saison et du lieu.\n'
        '- Il s\'agit d\'une estimation indicative. Le rendement réel varie '
        'avec l\'ombre, la température, l\'état de la batterie et le câblage.',
    "- Energia giornaliera (Wh) = potenza (W) x ore di utilizzo al giorno.\n"
        "- L'energia della batteria è calcolata per un sistema a 12 V.\n"
        '- Le ore di sole di picco sono le ore equivalenti a pieno sole al '
        'giorno; dipendono dalla stagione e dal luogo.\n'
        "- È una stima indicativa. Il rendimento reale varia con l'ombra, la "
        'temperatura, lo stato della batteria e il cablaggio.',
  ],
  'generado': [
    'Generado con CamperPro',
    'Generated with CamperPro',
    'Erstellt mit CamperPro',
    'Généré avec CamperPro',
    'Generato con CamperPro',
  ],
  'pagina': ['Página {0} de {1}', 'Page {0} of {1}', 'Seite {0} von {1}', 'Page {0} sur {1}', 'Pagina {0} di {1}'],
};

/// Separador de millares según el idioma.
String _sepMiles() {
  final c = IdiomaService.instance.code;
  return c == 'en' ? ',' : (c == 'fr' ? ' ' : '.');
}

/// Separador decimal según el idioma.
String _sepDec() => IdiomaService.instance.code == 'en' ? '.' : ',';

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
    if (i > 0 && (ent.length - i) % 3 == 0) buf.write(_sepMiles());
    buf.write(ent[i]);
  }

  final decimales = partes.length > 1 ? '${_sepDec()}${partes[1]}' : '';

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
    title: tr(_tx, 'titulo'),
    author: 'CamperPro',
    creator: 'CamperPro',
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
      ? tr(_tx, 'ver_ok', [_n(d.balance)])
      : tr(_tx, 'ver_def', [_n(-d.balance), _n(autonomia, 1)]);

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
              tr(_tx, 'generado'),
              style: pw.TextStyle(fontSize: 8, color: _gris),
            ),
            pw.Text(
              tr(_tx, 'pagina', [c.pageNumber, c.pagesCount]),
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
                      tr(_tx, 'titulo'),
                      style: pw.TextStyle(
                        fontSize: 20,
                        fontWeight: pw.FontWeight.bold,
                        color: PdfColors.white,
                      ),
                    ),
                    pw.SizedBox(height: 4),
                    pw.Text(
                      'CamperPro',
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
        _titulo(tr(_tx, 'resumen')),

        pw.Row(
          children: [
            pw.Expanded(
              child: _caja(
                tr(_tx, 'c_consumo'),
                _n(d.consumoDiario),
                tr(_tx, 'wh_dia'),
                _rojo,
              ),
            ),
            pw.SizedBox(width: 8),
            pw.Expanded(
              child: _caja(
                tr(_tx, 'c_generada'),
                _n(d.entradaTotal),
                tr(_tx, 'wh_dia'),
                _azul,
              ),
            ),
            pw.SizedBox(width: 8),
            pw.Expanded(
              child: _caja(
                tr(_tx, 'c_balance'),
                '${d.balance >= 0 ? '+' : ''}${_n(d.balance)}',
                tr(_tx, 'wh_dia'),
                colorEstado,
              ),
            ),
            pw.SizedBox(width: 8),
            pw.Expanded(
              child: _caja(
                tr(_tx, 'c_autonomia'),
                autosuficiente ? tr(_tx, 'ilimitada') : _n(autonomia, 1),
                autosuficiente ? tr(_tx, 'autosuf') : tr(_tx, 'dias_sin'),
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
              tr(_tx, 'cobertura', [_n(d.cobertura * 100)]),
              style: pw.TextStyle(fontSize: 10, color: _gris),
            ),
            pw.SizedBox(width: 10),
            _barra(d.cobertura, colorEstado, ancho: 160),
          ],
        ),

        // Balance por fuentes
        _titulo(tr(_tx, 'bal_t')),

        for (final f in [
          [tr(_tx, 'f_solar'), d.entradaSolar, _ambar],
          [tr(_tx, 'f_booster'), d.entradaBooster, _azul],
          [tr(_tx, 'f_230'), d.entrada230, PdfColor.fromInt(0xFF9333EA)],
          [tr(_tx, 'f_total'), d.entradaTotal, _verde],
          [tr(_tx, 'f_consumo'), d.consumoDiario, _rojo],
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
        _titulo(tr(_tx, 'conf_t')),

        pw.Table(
          border: _bordeTabla(),
          columnWidths: {
            0: const pw.FlexColumnWidth(2.2),
            1: const pw.FlexColumnWidth(4.4),
            2: const pw.FlexColumnWidth(2.6),
          },
          children: [
            _filaCabecera(
              [tr(_tx, 'h_elem'), tr(_tx, 'h_conf'), tr(_tx, 'h_ener')],
              [false, false, true],
            ),
            pw.TableRow(
              children: [
                _celda(tr(_tx, 'r_bateria'), negrita: true),
                _celda(
                  tr(_tx, 'bat_cfg', [
                    d.tipoBateria,
                    _n(d.capacidadAh),
                    _n(d.profundidadUtil * 100),
                  ]),
                ),
                _celda(
                  tr(_tx, 'bat_wh', [_n(d.bateriaWh), _n(d.bateriaUtilWh)]),
                  alineacion: pw.Alignment.centerRight,
                ),
              ],
            ),
            pw.TableRow(
              children: [
                _celda(tr(_tx, 'f_solar'), negrita: true),
                _celda(
                  d.solar
                      ? tr(_tx, 'sol_cfg', [_n(d.panelesW), _n(d.horasSol, 1)])
                      : tr(_tx, 'no_incl_p'),
                ),
                _celda(
                  tr(_tx, 'mas_wh', [_n(d.entradaSolar)]),
                  alineacion: pw.Alignment.centerRight,
                ),
              ],
            ),
            pw.TableRow(
              children: [
                _celda(tr(_tx, 'r_booster'), negrita: true),
                _celda(
                  d.booster
                      ? tr(_tx, 'boo_cfg',
                          [_n(d.boosterA), _n(d.horasConduccion, 1)])
                      : tr(_tx, 'no_incl_s'),
                ),
                _celda(
                  tr(_tx, 'mas_wh', [_n(d.entradaBooster)]),
                  alineacion: pw.Alignment.centerRight,
                ),
              ],
            ),
            pw.TableRow(
              children: [
                _celda(tr(_tx, 'r_230'), negrita: true),
                _celda(
                  d.red230
                      ? tr(_tx, 'c230_cfg', [_n(d.cargadorA), _n(d.horas230, 1)])
                      : tr(_tx, 'no_incl_f'),
                ),
                _celda(
                  tr(_tx, 'mas_wh', [_n(d.entrada230)]),
                  alineacion: pw.Alignment.centerRight,
                ),
              ],
            ),
          ],
        ),

        // Consumidores
        _titulo(tr(_tx, 'f_consumo')),

        if (consumidores.isEmpty)
          pw.Text(
            tr(_tx, 'sin_ap'),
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
                [
                  tr(_tx, 'h_ap'),
                  tr(_tx, 'h_pot'),
                  tr(_tx, 'h_hdia'),
                  tr(_tx, 'h_whdia'),
                  tr(_tx, 'h_parte'),
                ],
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
                  _celda(tr(_tx, 'total'), negrita: true),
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
        _titulo(tr(_tx, 'notas_t')),

        pw.Text(
          tr(_tx, 'notas_txt'),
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
