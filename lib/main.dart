import 'dart:convert';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'inclinometro.dart';
import 'lugares.dart';
import 'orientacion_solar.dart';
import 'checklist.dart';
import 'informe_pdf.dart';
import 'premium.dart';
import 'idiomas.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await PremiumService.instance.load();
  await IdiomaService.instance.load();
  runApp(const CamperSolarApp());
}

// ---------------------------------------------------------------------------
// Paleta y utilidades
// ---------------------------------------------------------------------------
const Color kBg = Color(0xFF0F172A);
const Color kCard = Color(0xFF1E293B);
const Color kGreen = Color(0xFF4ADE80);
const Color kAmber = Color(0xFFFBBF24);
const Color kBlue = Color(0xFF38BDF8);
const Color kRed = Color(0xFFF87171);

Color op(Color c, double o) => c.withAlpha((o * 255).round());

String fmt(double v) =>
    v == v.roundToDouble() ? v.toInt().toString() : v.toStringAsFixed(1);

double? parseNum(String s) => double.tryParse(s.trim().replaceAll(',', '.'));

const TextInputType numKeyboard =
    TextInputType.numberWithOptions(decimal: true);

class Appliance {
  String name;
  double power;
  double hours;

  /// Si no es null, es un aparato de serie y su nombre se traduce.
  final String? clave;

  Appliance(this.name, this.power, this.hours, {this.clave});

  double get wh => power * hours;

  String get etiqueta => clave != null ? tr(_tx, clave!) : name;
}

// ---------------------------------------------------------------------------
// Textos en cinco idiomas: español, English, Deutsch, Français, Italiano
// ---------------------------------------------------------------------------
const Map<String, List<String>> _tx = {
  'tab_energia': ['Energía', 'Energy', 'Energie', 'Énergie', 'Energia'],
  'tab_incl': ['Inclinómetro', 'Inclinometer', 'Neigungsmesser', 'Inclinomètre', 'Inclinometro'],
  'tab_lugares': ['Lugares', 'Places', 'Orte', 'Lieux', 'Luoghi'],
  'tab_sol': ['Sol', 'Sun', 'Sonne', 'Soleil', 'Sole'],
  'tab_check': ['Checklist', 'Checklist', 'Checkliste', 'Check-list', 'Checklist'],
  'revisa': [
    'Revisa los datos: nombre, potencia (W) y horas (0-24).',
    'Check the data: name, power (W) and hours (0-24).',
    'Bitte Angaben prüfen: Name, Leistung (W) und Stunden (0-24).',
    'Vérifiez les données : nom, puissance (W) et heures (0-24).',
    'Controlla i dati: nome, potenza (W) e ore (0-24).',
  ],
  'limite_equipos': [
    'Límite de la versión gratis alcanzado ({0} equipos). Borra alguno o pásate a Premium.',
    'Free version limit reached ({0} appliances). Delete one or go Premium.',
    'Limit der kostenlosen Version erreicht ({0} Geräte). Lösche eines oder hole dir Premium.',
    'Limite de la version gratuite atteinte ({0} appareils). Supprimez-en un ou passez à Premium.',
    'Limite della versione gratuita raggiunto ({0} apparecchi). Eliminane uno o passa a Premium.',
  ],
  'banda_equipos': [
    'Equipos: {0}/{1}. Con Premium añades todos los que quieras.',
    'Appliances: {0}/{1}. With Premium you can add as many as you like.',
    'Geräte: {0}/{1}. Mit Premium kannst du beliebig viele hinzufügen.',
    'Appareils : {0}/{1}. Avec Premium, ajoutez-en autant que vous voulez.',
    'Apparecchi: {0}/{1}. Con Premium ne aggiungi quanti vuoi.',
  ],
  'premium': ['Premium', 'Premium', 'Premium', 'Premium', 'Premium'],
  'pot_w': ['Potencia (W)', 'Power (W)', 'Leistung (W)', 'Puissance (W)', 'Potenza (W)'],
  'horas_uso': [
    'Horas de uso al día',
    'Hours of use per day',
    'Nutzungsstunden pro Tag',
    "Heures d'utilisation par jour",
    'Ore di utilizzo al giorno',
  ],
  'horas_dia': ['Horas al día', 'Hours per day', 'Stunden pro Tag', 'Heures par jour', 'Ore al giorno'],
  'cancelar': ['Cancelar', 'Cancel', 'Abbrechen', 'Annuler', 'Annulla'],
  'guardar': ['Guardar', 'Save', 'Speichern', 'Enregistrer', 'Salva'],
  'pdf_compartir': [
    'Compartir o guardar el PDF',
    'Share or save the PDF',
    'PDF teilen oder speichern',
    'Partager ou enregistrer le PDF',
    'Condividi o salva il PDF',
  ],
  'pdf_compartir_sub': [
    'WhatsApp, correo, Drive, Archivos...',
    'WhatsApp, email, Drive, Files...',
    'WhatsApp, E-Mail, Drive, Dateien...',
    'WhatsApp, e-mail, Drive, Fichiers...',
    'WhatsApp, e-mail, Drive, File...',
  ],
  'pdf_vista': [
    'Vista previa o imprimir',
    'Preview or print',
    'Vorschau oder Drucken',
    'Aperçu ou impression',
    'Anteprima o stampa',
  ],
  'pdf_error': [
    'No se ha podido crear el PDF.',
    'The PDF could not be created.',
    'Das PDF konnte nicht erstellt werden.',
    'Impossible de créer le PDF.',
    'Impossibile creare il PDF.',
  ],
  'pdf_titulo': ['Informe en PDF', 'PDF report', 'PDF-Bericht', 'Rapport PDF', 'Report PDF'],
  'pdf_sub': [
    'Resumen de tu instalación para compartir o imprimir.',
    'Summary of your setup to share or print.',
    'Zusammenfassung deiner Anlage zum Teilen oder Drucken.',
    'Résumé de votre installation à partager ou imprimer.',
    'Riepilogo del tuo impianto da condividere o stampare.',
  ],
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
  'sec_config': [
    'Configuración del sistema',
    'System settings',
    'Systemeinstellungen',
    'Configuration du système',
    'Configurazione del sistema',
  ],
  'sec_consum': [
    'Consumidores conectados',
    'Connected appliances',
    'Angeschlossene Verbraucher',
    'Appareils connectés',
    'Apparecchi collegati',
  ],
  'sec_add': [
    'Añadir consumidor',
    'Add appliance',
    'Verbraucher hinzufügen',
    'Ajouter un appareil',
    'Aggiungi apparecchio',
  ],
  'esq_t': [
    'Esquema energético animado',
    'Animated energy diagram',
    'Animiertes Energieschema',
    'Schéma énergétique animé',
    'Schema energetico animato',
  ],
  'esq_s': [
    'Flujos en tiempo real con fuentes configuradas',
    'Real-time flows with your configured sources',
    'Echtzeit-Flüsse mit den konfigurierten Quellen',
    'Flux en temps réel avec les sources configurées',
    'Flussi in tempo reale con le fonti configurate',
  ],
  'autosuf': ['Autosuficiente', 'Self-sufficient', 'Autark', 'Autosuffisant', 'Autosufficiente'],
  'deficit': ['Déficit', 'Deficit', 'Defizit', 'Déficit', 'Deficit'],
  'bateria_up': ['BATERÍA {0}', 'BATTERY {0}', 'BATTERIE {0}', 'BATTERIE {0}', 'BATTERIA {0}'],
  'entrada_dia': [
    'Entrada: +{0} Wh/día',
    'Input: +{0} Wh/day',
    'Eingang: +{0} Wh/Tag',
    'Entrée : +{0} Wh/jour',
    'Ingresso: +{0} Wh/giorno',
  ],
  'h_sol': ['{0} h sol', '{0} h sun', '{0} h Sonne', '{0} h de soleil', '{0} h di sole'],
  'paneles_chip': [
    'PANELES {0} W\n+{1} Wh/d',
    'PANELS {0} W\n+{1} Wh/d',
    'PANELE {0} W\n+{1} Wh/d',
    'PANNEAUX {0} W\n+{1} Wh/j',
    'PANNELLI {0} W\n+{1} Wh/g',
  ],
  'paneles_off': ['PANELES APAGADOS', 'PANELS OFF', 'PANELE AUS', 'PANNEAUX ÉTEINTS', 'PANNELLI SPENTI'],
  'm_bateria': ['Batería', 'Battery', 'Batterie', 'Batterie', 'Batteria'],
  'm_solar': ['Solar/día', 'Solar/day', 'Solar/Tag', 'Solaire/jour', 'Solare/giorno'],
  'm_booster': ['Booster/día', 'Booster/day', 'Booster/Tag', 'Booster/jour', 'Booster/giorno'],
  'm_230': ['230V/día', '230V/day', '230V/Tag', '230V/jour', '230V/giorno'],
  'res_t': [
    'Resumen de autonomía y balance',
    'Autonomy and balance summary',
    'Zusammenfassung von Autonomie und Bilanz',
    "Résumé de l'autonomie et du bilan",
    'Riepilogo di autonomia e bilancio',
  ],
  'consumo_d': ['Consumo diario', 'Daily consumption', 'Tagesverbrauch', 'Consommation quotidienne', 'Consumo giornaliero'],
  'entrada_d': ['Entrada diaria', 'Daily input', 'Tageseingang', 'Apport quotidien', 'Ingresso giornaliero'],
  'autonomia': ['Autonomía útil', 'Usable autonomy', 'Nutzbare Autonomie', 'Autonomie utile', 'Autonomia utile'],
  'cobertura': [
    'Cobertura de la energía generada',
    'Coverage by generated energy',
    'Abdeckung durch erzeugte Energie',
    "Couverture par l'énergie produite",
    "Copertura dell'energia generata",
  ],
  'infinito': ['Infinito (∞)', 'Infinite (∞)', 'Unendlich (∞)', 'Infinie (∞)', 'Infinita (∞)'],
  'dias': ['{0} días', '{0} days', '{0} Tage', '{0} jours', '{0} giorni'],
  'sobran': [
    '¡Sistema autosuficiente! Sobran {0} Wh/día',
    'Self-sufficient system! {0} Wh/day to spare',
    'Autarkes System! {0} Wh/Tag übrig',
    'Système autosuffisant ! {0} Wh/jour en surplus',
    'Sistema autosufficiente! Avanzano {0} Wh/giorno',
  ],
  'deficit_txt': [
    'Déficit energético diario de {0} Wh',
    'Daily energy deficit of {0} Wh',
    'Tägliches Energiedefizit von {0} Wh',
    'Déficit énergétique quotidien de {0} Wh',
    'Deficit energetico giornaliero di {0} Wh',
  ],
  'tipo_bat': ['Tipo de batería', 'Battery type', 'Batterietyp', 'Type de batterie', 'Tipo di batteria'],
  'util_pct': [
    '{0}  ·  {1}% útil',
    '{0}  ·  {1}% usable',
    '{0}  ·  {1}% nutzbar',
    '{0}  ·  {1}% utilisable',
    '{0}  ·  {1}% utilizzabile',
  ],
  'bat_litio': ['Litio (LiFePO4)', 'Lithium (LiFePO4)', 'Lithium (LiFePO4)', 'Lithium (LiFePO4)', 'Litio (LiFePO4)'],
  'bat_agm': ['AGM', 'AGM', 'AGM', 'AGM', 'AGM'],
  'bat_gel': ['Gel', 'Gel', 'Gel', 'Gel', 'Gel'],
  'bat_plomo': [
    'Ácido-Plomo / Estándar',
    'Lead-acid / Standard',
    'Blei-Säure / Standard',
    'Plomb-acide / Standard',
    'Piombo-acido / Standard',
  ],
  'cap_bat': ['Capacidad batería', 'Battery capacity', 'Batteriekapazität', 'Capacité de la batterie', 'Capacità batteria'],
  'paneles_sol': ['Paneles solares', 'Solar panels', 'Solarpanels', 'Panneaux solaires', 'Pannelli solari'],
  'pot_paneles': ['Potencia paneles', 'Panel power', 'Panelleistung', 'Puissance des panneaux', 'Potenza pannelli'],
  'horas_sol': [
    'Horas de sol pico',
    'Peak sun hours',
    'Spitzensonnenstunden',
    'Heures de soleil de pointe',
    'Ore di sole di picco',
  ],
  'h_dia': ['h/día', 'h/day', 'h/Tag', 'h/jour', 'h/giorno'],
  'booster_alt': ['Booster alternador', 'Alternator booster', 'Lichtmaschinen-Booster', 'Booster alternateur', 'Booster alternatore'],
  'int_booster': ['Intensidad booster', 'Booster current', 'Booster-Strom', 'Intensité du booster', 'Corrente booster'],
  'h_cond': ['Horas de conducción', 'Driving hours', 'Fahrstunden', 'Heures de conduite', 'Ore di guida'],
  'toma230': [
    'Toma exterior 230V (Camping)',
    'External 230V hookup (campsite)',
    'Externer 230V-Anschluss (Campingplatz)',
    'Prise extérieure 230V (camping)',
    'Presa esterna 230
