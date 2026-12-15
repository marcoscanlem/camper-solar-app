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
    'Presa esterna 230V (campeggio)',
  ],
  'carg230': ['Cargador 230V', '230V charger', '230V-Ladegerät', 'Chargeur 230V', 'Caricatore 230V'],
  'h_230': [
    'Horas conectado a 230V',
    'Hours connected to 230V',
    'Stunden am 230V-Anschluss',
    'Heures branché en 230V',
    'Ore collegato a 230V',
  ],
  'sin_cons': [
    'No hay consumidores. Añade el primero abajo.',
    'No appliances. Add the first one below.',
    'Keine Verbraucher. Füge unten den ersten hinzu.',
    'Aucun appareil. Ajoutez le premier ci-dessous.',
    'Nessun apparecchio. Aggiungi il primo qui sotto.',
  ],
  'w_h': [
    '{0} W · {1} h/día',
    '{0} W · {1} h/day',
    '{0} W · {1} h/Tag',
    '{0} W · {1} h/jour',
    '{0} W · {1} h/giorno',
  ],
  'frecuentes': ['Aparatos frecuentes', 'Common appliances', 'Häufige Geräte', 'Appareils courants', 'Apparecchi comuni'],
  'nombre_ap': [
    'Nombre del aparato',
    'Appliance name',
    'Name des Geräts',
    "Nom de l'appareil",
    "Nome dell'apparecchio",
  ],
  'anadir_lista': [
    'Añadir a la lista',
    'Add to the list',
    'Zur Liste hinzufügen',
    'Ajouter à la liste',
    'Aggiungi alla lista',
  ],
  'd_nevera': [
    'Nevera de compresor',
    'Compressor fridge',
    'Kompressor-Kühlschrank',
    'Réfrigérateur à compresseur',
    'Frigorifero a compressore',
  ],
  'd_calef': [
    'Calefacción estacionaria',
    'Parking heater',
    'Standheizung',
    'Chauffage stationnaire',
    'Riscaldamento stazionario',
  ],
  'd_luces': [
    'Luces LED y USB',
    'LED lights and USB',
    'LED-Lichter und USB',
    'Lumières LED et USB',
    'Luci LED e USB',
  ],
  'p_tv': ['TV 12V', 'TV 12V', 'TV 12V', 'TV 12V', 'TV 12V'],
  'p_portatil': ['Portátil', 'Laptop', 'Laptop', 'Ordinateur portable', 'Portatile'],
  'p_bomba': ['Bomba de agua', 'Water pump', 'Wasserpumpe', 'Pompe à eau', "Pompa dell'acqua"],
  'p_vent': ['Ventilador', 'Fan', 'Ventilator', 'Ventilateur', 'Ventilatore'],
  'p_router': ['Router 4G', 'Router 4G', 'Router 4G', 'Routeur 4G', 'Router 4G'],
  'p_cargador': [
    'Cargador móvil',
    'Phone charger',
    'Handy-Ladegerät',
    'Chargeur de téléphone',
    'Caricabatterie telefono',
  ],
  'carga': ['CARGA {0} %', 'CHARGE {0} %', 'LADUNG {0} %', 'CHARGE {0} %', 'CARICA {0} %'],
  'wh_utiles': [
    '{0} Wh útiles · al final del día',
    '{0} Wh usable · at end of day',
    '{0} Wh nutzbar · am Tagesende',
    '{0} Wh utiles · en fin de journée',
    '{0} Wh utili · a fine giornata',
  ],
};

/// Aparatos de serie de versiones anteriores (guardados con su nombre en
/// español): se reconocen para que se traduzcan al cambiar de idioma.
const Map<String, String> _claveDeSerie = {
  'Nevera de compresor': 'd_nevera',
  'Calefacción estacionaria': 'd_calef',
  'Luces LED y USB': 'd_luces',
};

/// Tipos de batería: la clave guardada es siempre la española.
const Map<String, String> _bateriaClave = {
  'Litio (LiFePO4)': 'bat_litio',
  'AGM': 'bat_agm',
  'Gel': 'bat_gel',
  'Ácido-Plomo / Estándar': 'bat_plomo',
};

String _bateriaTxt(String t) {
  final k = _bateriaClave[t];
  return k == null ? t : tr(_tx, k);
}

// ---------------------------------------------------------------------------
// App
// ---------------------------------------------------------------------------
class CamperSolarApp extends StatelessWidget {
  const CamperSolarApp({super.key});

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: IdiomaService.instance,
      builder: (context, _) => MaterialApp(
      key: ValueKey(IdiomaService.instance.code),
      title: 'CamperPro',
      locale: Locale(IdiomaService.instance.code),
      supportedLocales: const [
        Locale('es'),
        Locale('en'),
        Locale('de'),
        Locale('fr'),
        Locale('it'),
      ],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        scaffoldBackgroundColor: kBg,
        colorScheme: ColorScheme.fromSeed(
          seedColor: kBlue,
          brightness: Brightness.dark,
        ),
        navigationBarTheme: NavigationBarThemeData(
          labelTextStyle: WidgetStateProperty.all(
            const TextStyle(fontSize: 10, fontWeight: FontWeight.w600),
          ),
        ),
        sliderTheme: SliderThemeData(
          activeTrackColor: kBlue,
          inactiveTrackColor: Colors.white12,
          thumbColor: kBlue,
          overlayColor: op(kBlue, 0.15),
          tickMarkShape: SliderTickMarkShape.noTickMark,
        ),
      ),
      home: const MainShell(),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Estructura principal: barra inferior con Energía / Inclinómetro / Lugares / Sol / Checklist
// ---------------------------------------------------------------------------
class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _tab,
        children: [
          // La pantalla de energía se mantiene viva para no perder nada,
          // pero se pausa su animación cuando no se ve.
          TickerMode(
            enabled: _tab == 0,
            child: CamperHomePage(
              onOpenInclinometro: () => setState(() => _tab = 1),
            ),
          ),
          // El inclinómetro solo existe mientras está abierto
          // (así no gasta sensor ni batería en segundo plano).
          _tab == 1 ? const InclinometroPage() : const SizedBox.shrink(),
          // Los lugares guardados solo usan el GPS al pulsar el botón.
          const LugaresPage(),
          // La brújula y el GPS solo se activan mientras esta pantalla está abierta.
          _tab == 3 ? const OrientacionSolarPage() : const SizedBox.shrink(),
          // El checklist se queda en memoria (no usa sensores).
          const ChecklistPage(),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        backgroundColor: kCard,
        selectedIndex: _tab,
        onDestinationSelected: (i) => setState(() => _tab = i),
        destinations: [
          NavigationDestination(
            icon: Icon(Icons.solar_power_outlined),
            selectedIcon: Icon(Icons.solar_power),
            label: tr(_tx, 'tab_energia'),
          ),
          NavigationDestination(
            icon: Icon(Icons.straighten),
            selectedIcon: Icon(Icons.straighten),
            label: tr(_tx, 'tab_incl'),
          ),
          NavigationDestination(
            icon: Icon(Icons.place_outlined),
            selectedIcon: Icon(Icons.place),
            label: tr(_tx, 'tab_lugares'),
          ),
          NavigationDestination(
            icon: Icon(Icons.wb_sunny_outlined),
            selectedIcon: Icon(Icons.wb_sunny),
            label: tr(_tx, 'tab_sol'),
          ),
          NavigationDestination(
            icon: Icon(Icons.fact_check_outlined),
            selectedIcon: Icon(Icons.fact_check),
            label: tr(_tx, 'tab_check'),
          ),
        ],
      ),
    );
  }
}

class CamperHomePage extends StatefulWidget {
  const CamperHomePage({super.key, this.onOpenInclinometro});

  final VoidCallback? onOpenInclinometro;

  @override
  State<CamperHomePage> createState() => _CamperHomePageState();
}

class _CamperHomePageState extends State<CamperHomePage>
    with SingleTickerProviderStateMixin {
  static const String _kPrefsKey = 'camper_config_v1';

  // Configuración del sistema
  double batteryCapacity = 150.0; // Ah

  // Fuentes de energía y toggles de activación
  bool enableSolar = true;
  double solarPanels = 350.0; // W
  double sunHours = 4.0; // h sol pico

  bool enableBooster = true;
  double boosterAlternator = 30.0; // A
  double drivingHours = 1.5; // h/día

  bool enableShore230 = false; // Toma exterior 230V camping
  double shorePowerAmps = 16.0; // Amperios del cargador de 230V
  double shoreHours = 6.0; // Horas conectado a 230V al día

  String batteryType = 'Litio (LiFePO4)';
  final Map<String, double> batteryEfficiencyMap = {
    'Litio (LiFePO4)': 0.90,
    'AGM': 0.50,
    'Gel': 0.50,
    'Ácido-Plomo / Estándar': 0.40,
  };

  final List<Appliance> consumers = [
    Appliance('Nevera de compresor', 45, 24, clave: 'd_nevera'),
    Appliance('Calefacción estacionaria', 40, 8, clave: 'd_calef'),
    Appliance('Luces LED y USB', 15, 5, clave: 'd_luces'),
  ];

  final List<Appliance> presets = [
    Appliance('TV 12V', 30, 3, clave: 'p_tv'),
    Appliance('Portátil', 60, 4, clave: 'p_portatil'),
    Appliance('Bomba de agua', 60, 0.5, clave: 'p_bomba'),
    Appliance('Ventilador', 20, 6, clave: 'p_vent'),
    Appliance('Router 4G', 10, 24, clave: 'p_router'),
    Appliance('Cargador móvil', 10, 3, clave: 'p_cargador'),
  ];

  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _powerController = TextEditingController();
  final TextEditingController _hoursController = TextEditingController();

  late final AnimationController _flow;

  @override
  void initState() {
    super.initState();
    _flow = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 3),
    )..repeat();
    _loadPrefs();
  }

  @override
  void dispose() {
    _flow.dispose();
    _nameController.dispose();
    _powerController.dispose();
    _hoursController.dispose();
    super.dispose();
  }

  // -------------------------------------------------------------------------
  // Guardado y carga de datos
  // -------------------------------------------------------------------------
  Future<void> _loadPrefs() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_kPrefsKey);
      if (raw == null) return;
      final m = jsonDecode(raw);
      if (m is! Map) return;

      double d(String k, double def, double min, double max) {
        final v = m[k];
        if (v is num) return v.toDouble().clamp(min, max).toDouble();
        return def;
      }

      bool b(String k, bool def) {
        final v = m[k];
        return v is bool ? v : def;
      }

      final loaded = <Appliance>[];
      bool hasList = false;
      final list = m['consumers'];
      if (list is List) {
        hasList = true;
        for (final e in list) {
          if (e is Map) {
            final n = e['n'];
            final p = e['p'];
            final h = e['h'];
            final k = e['k'];
            if (n is String && p is num && h is num) {
              loaded.add(Appliance(n, p.toDouble(), h.toDouble(),
                  clave: k is String ? k : _claveDeSerie[n]));
            }
          }
        }
      }

      if (!mounted) return;
      setState(() {
        batteryCapacity = d('batteryCapacity', batteryCapacity, 50, 400);
        enableSolar = b('enableSolar', enableSolar);
        solarPanels = d('solarPanels', solarPanels, 50, 1000);
        sunHours = d('sunHours', sunHours, 1, 8);
        enableBooster = b('enableBooster', enableBooster);
        boosterAlternator = d('boosterAlternator', boosterAlternator, 0, 100);
        drivingHours = d('drivingHours', drivingHours, 0, 6);
        enableShore230 = b('enableShore230', enableShore230);
        shorePowerAmps = d('shorePowerAmps', shorePowerAmps, 5, 50);
        shoreHours = d('shoreHours', shoreHours, 0, 24);
        final t = m['batteryType'];
        if (t is String && batteryEfficiencyMap.containsKey(t)) {
          batteryType = t;
        }
        if (hasList) {
          consumers
            ..clear()
            ..addAll(loaded);
        }
      });
    } catch (_) {
      // Si algo falla se quedan los valores por defecto.
    }
  }

  Future<void> _save() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _kPrefsKey,
        jsonEncode({
          'batteryCapacity': batteryCapacity,
          'enableSolar': enableSolar,
          'solarPanels': solarPanels,
          'sunHours': sunHours,
          'enableBooster': enableBooster,
          'boosterAlternator': boosterAlternator,
          'drivingHours': drivingHours,
          'enableShore230': enableShore230,
          'shorePowerAmps': shorePowerAmps,
          'shoreHours': shoreHours,
          'batteryType': batteryType,
          'consumers': [
            for (final c in consumers)
              {
                'n': c.name,
                'p': c.power,
                'h': c.hours,
                if (c.clave != null) 'k': c.clave,
              }
          ],
        }),
      );
    } catch (_) {}
  }

  /// setState + guardado automático.
  void _update(VoidCallback fn) {
    setState(fn);
    _save();
  }

  void _addConsumer() {
    // Límite de la versión gratis: kFreeMaxDevices equipos (premium.dart).
    if (!PremiumService.instance.isPremium &&
        consumers.length >= kFreeMaxDevices) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(tr(_tx, 'limite_equipos', [kFreeMaxDevices])),
            action: SnackBarAction(
              label: tr(_tx, 'premium'),
              onPressed: () {
                requirePremium(context);
              },
            ),
          ),
        );
      return;
    }

    final name = _nameController.text.trim();
    final power = parseNum(_powerController.text);
    final hours = parseNum(_hoursController.text);
    if (name.isEmpty ||
        power == null ||
        hours == null ||
        power < 0 ||
        hours < 0 ||
        hours > 24) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(tr(_tx, 'revisa')),
        ),
      );
      return;
    }
    _update(() {
      consumers.add(Appliance(name, power, hours));
      _nameController.clear();
      _powerController.clear();
      _hoursController.clear();
    });
    FocusScope.of(context).unfocus();
  }

  Future<void> _editConsumer(int i) async {
    final c = consumers[i];
    final p = TextEditingController(text: fmt(c.power));
    final h = TextEditingController(text: fmt(c.hours));
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: kCard,
        title: Text(c.etiqueta),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: p,
              keyboardType: numKeyboard,
              decoration: InputDecoration(labelText: tr(_tx, 'pot_w')),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: h,
              keyboardType: numKeyboard,
              decoration: InputDecoration(labelText: tr(_tx, 'horas_uso')),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(tr(_tx, 'cancelar')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(tr(_tx, 'guardar')),
          ),
        ],
      ),
    );
    if (ok == true) {
      final pv = parseNum(p.text);
      final hv = parseNum(h.text);
      if (pv != null && pv >= 0 && hv != null && hv >= 0 && hv <= 24) {
        _update(() {
          c.power = pv;
          c.hours = hv;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final usableDepth = batteryEfficiencyMap[batteryType] ?? 0.50;

    final dailyConsumption = consumers.fold<double>(0, (s, a) => s + a.wh);

    final dailySolar = enableSolar ? (solarPanels * sunHours) : 0.0;
    final dailyAlternator =
        enableBooster ? (boosterAlternator * drivingHours * 12.0) : 0.0;
    final dailyShore =
        enableShore230 ? (shorePowerAmps * 12.0 * shoreHours) : 0.0;

    final totalInput = dailySolar + dailyAlternator + dailyShore;
    final netBalance = totalInput - dailyConsumption;
    final totalBatteryWh = batteryCapacity * 12.0;
    final usableBatteryWh = totalBatteryWh * usableDepth;

    // Si hay autosuficiencia (balance >= 0), la autonomía es infinita.
    final double autonomyDays = netBalance >= 0
        ? -1.0 // Marcador de infinito
        : (dailyConsumption > totalInput
            ? usableBatteryWh / (dailyConsumption - totalInput)
            : 0.0);

    final isSelfSufficient = netBalance >= 0;
    final coverage = dailyConsumption > 0 ? totalInput / dailyConsumption : 1.0;

    final soc = usableBatteryWh > 0
        ? ((usableBatteryWh + math.min(0.0, netBalance)) / usableBatteryWh)
            .clamp(0.0, 1.0)
            .toDouble()
        : 0.0;

    return Scaffold(
      appBar: AppBar(
        actions: const [IdiomaButton(), PremiumButton()],
        backgroundColor: kCard,
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: op(kBlue, 0.2),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Icon(Icons.solar_power, color: kAmber, size: 26),
            ),
            const SizedBox(width: 12),
            const Text('CamperPro',
                style: TextStyle(fontWeight: FontWeight.bold)),
          ],
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (widget.onOpenInclinometro != null) ...[
                _buildLevelBanner(),
                const SizedBox(height: 16),
              ],
              _buildDiagramCard(
                isSelfSufficient: isSelfSufficient,
                totalInput: totalInput,
                dailySolar: dailySolar,
                dailyAlternator: dailyAlternator,
                dailyShore: dailyShore,
                dailyConsumption: dailyConsumption,
                totalBatteryWh: totalBatteryWh,
                usableBatteryWh: usableBatteryWh,
                soc: soc,
              ),
              const SizedBox(height: 16),
              _buildBalanceCard(
                dailyConsumption: dailyConsumption,
                totalInput: totalInput,
                autonomyDays: autonomyDays,
                netBalance: netBalance,
                coverage: coverage,
              ),
              const SizedBox(height: 12),
              _buildPdfCard(),
              const SizedBox(height: 24),
              _sectionTitle(tr(_tx, 'sec_config'), Icons.tune),
              _buildConfigCard(),
              const SizedBox(height: 24),
              _sectionTitle(tr(_tx, 'sec_consum'), Icons.power),
              _buildLimiteBanner(),
              _buildConsumerList(dailyConsumption),
              const SizedBox(height: 24),
              _sectionTitle(tr(_tx, 'sec_add'), Icons.add_circle_outline),
              _buildAddCard(),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }

  // -------------------------------------------------------------------------
  // Banda del límite de equipos (solo en la versión gratis)
  // -------------------------------------------------------------------------
  Widget _buildLimiteBanner() {
    return AnimatedBuilder(
      animation: PremiumService.instance,
      builder: (context, _) {
        if (PremiumService.instance.isPremium) {
          return const SizedBox.shrink();
        }

        return Container(
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.fromLTRB(12, 10, 10, 10),
          decoration: BoxDecoration(
            color: op(kAmber, 0.12),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: op(kAmber, 0.5)),
          ),
          child: Row(
            children: [
              const Icon(Icons.lock_outline, color: kAmber),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  tr(_tx, 'banda_equipos',
                      [consumers.length, kFreeMaxDevices]),
                  style: const TextStyle(
                      fontSize: 12, fontWeight: FontWeight.w600),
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
      },
    );
  }

  // -------------------------------------------------------------------------
  // Informe en PDF (función Premium)
  // -------------------------------------------------------------------------
  DatosInforme _datosInforme() {
    return DatosInforme(
      tipoBateria: _bateriaTxt(batteryType),
      capacidadAh: batteryCapacity,
      profundidadUtil: batteryEfficiencyMap[batteryType] ?? 0.5,
      solar: enableSolar,
      panelesW: solarPanels,
      horasSol: sunHours,
      booster: enableBooster,
      boosterA: boosterAlternator,
      horasConduccion: drivingHours,
      red230: enableShore230,
      cargadorA: shorePowerAmps,
      horas230: shoreHours,
      consumidores: [
        for (final c in consumers) InformeConsumidor(c.etiqueta, c.power, c.hours),
      ],
    );
  }

  Future<void> _exportarPdf() async {
    // Función Premium: si no lo es, se abre la pantalla Premium.
    if (!await requirePremium(context)) return;
    if (!mounted) return;

    final accion = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: kCard,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 8),
            ListTile(
              leading: const Icon(Icons.share, color: kBlue),
              title: Text(tr(_tx, 'pdf_compartir')),
              subtitle: Text(tr(_tx, 'pdf_compartir_sub')),
              onTap: () => Navigator.pop(ctx, 'compartir'),
            ),
            ListTile(
              leading: const Icon(Icons.print, color: kAmber),
              title: Text(tr(_tx, 'pdf_vista')),
              onTap: () => Navigator.pop(ctx, 'vista'),
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );

    if (accion == null || !mounted) return;

    try {
      final datos = _datosInforme();

      if (accion == 'compartir') {
        await compartirInforme(datos);
      } else {
        await vistaPreviaInforme(datos);
      }
    } catch (_) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(tr(_tx, 'pdf_error'))),
      );
    }
  }

  // Tarjeta para crear el informe en PDF
  Widget _buildPdfCard() {
    return AnimatedBuilder(
      animation: PremiumService.instance,
      builder: (context, _) {
        final premium = PremiumService.instance.isPremium;

        return InkWell(
          onTap: _exportarPdf,
          borderRadius: BorderRadius.circular(16),
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [op(kBlue, 0.22), op(kBlue, 0.08)],
              ),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: op(kBlue, 0.5)),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: op(kBlue, 0.25),
                  ),
                  child: const Icon(
                    Icons.picture_as_pdf,
                    color: kBlue,
                    size: 26,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(tr(_tx, 'pdf_titulo'),
                          style: TextStyle(
                              fontWeight: FontWeight.bold, fontSize: 15)),
                      SizedBox(height: 2),
                      Text(
                        tr(_tx, 'pdf_sub'),
                        style:
                            TextStyle(color: Colors.white70, fontSize: 12),
                      ),
                    ],
                  ),
                ),
                Icon(
                  premium ? Icons.chevron_right : Icons.lock_outline,
                  color: kAmber,
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  // Tarjeta visible para entrar al inclinómetro
  Widget _buildLevelBanner() {
    return InkWell(
      onTap: widget.onOpenInclinometro,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [op(kAmber, 0.22), op(kAmber, 0.08)],
          ),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: op(kAmber, 0.5)),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: op(kAmber, 0.25),
              ),
              child: const Icon(Icons.local_parking, color: kAmber, size: 26),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(tr(_tx, 'nivelar_t'),
                      style: TextStyle(
                          fontWeight: FontWeight.bold, fontSize: 15)),
                  SizedBox(height: 2),
                  Text(
                    tr(_tx, 'nivelar_s'),
                    style: TextStyle(color: Colors.white70, fontSize: 12),
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right, color: kAmber),
          ],
        ),
      ),
    );
  }

  Widget _sectionTitle(String text, IconData icon) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: [
          Icon(icon, color: kBlue, size: 20),
          const SizedBox(width: 8),
          Text(text,
              style:
                  const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }

  Widget _card({required Widget child, Color? border}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: kCard,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: border ?? Colors.white10),
      ),
      child: child,
    );
  }

  Widget _chip(Widget child, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: op(Colors.black, 0.55),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: op(color, 0.5)),
      ),
      child: child,
    );
  }

  Widget _buildDiagramCard({
    required bool isSelfSufficient,
    required double totalInput,
    required double dailySolar,
    required double dailyAlternator,
    required double dailyShore,
    required double dailyConsumption,
    required double totalBatteryWh,
    required double usableBatteryWh,
    required double soc,
  }) {
    final statusColor = isSelfSufficient ? kGreen : Colors.orangeAccent;
    return _card(
      border: op(kBlue, 0.3),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(tr(_tx, 'esq_t'),
                        style: TextStyle(
                            fontWeight: FontWeight.bold, fontSize: 16)),
                    Text(tr(_tx, 'esq_s'),
                        style: TextStyle(color: Colors.white60, fontSize: 11)),
                  ],
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: op(statusColor, 0.18),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: statusColor),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                        isSelfSufficient
                            ? Icons.check_circle
                            : Icons.warning_amber_rounded,
                        color: statusColor,
                        size: 14),
                    const SizedBox(width: 4),
                    Text(isSelfSufficient ? tr(_tx, 'autosuf') : tr(_tx, 'deficit'),
                        style: TextStyle(
                            color: statusColor,
                            fontSize: 12,
                            fontWeight: FontWeight.bold)),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(tr(_tx, 'bateria_up', [_bateriaTxt(batteryType).toUpperCase()]),
                  style: const TextStyle(
                      color: kBlue,
                      fontSize: 11,
                      fontWeight: FontWeight.bold)),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: kBg,
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: op(kAmber, 0.4)),
                ),
                child: Text(tr(_tx, 'entrada_dia', [totalInput.toInt()]),
                    style: const TextStyle(
                        color: kAmber,
                        fontSize: 11,
                        fontWeight: FontWeight.bold)),
              ),
            ],
          ),
          const SizedBox(height: 12),
          AspectRatio(
            aspectRatio: 400 / 340,
            child: Container(
              decoration: BoxDecoration(
                color: kBg,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: Colors.white12),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: Stack(
                  children: [
                    Positioned.fill(
                      child: CustomPaint(
                        painter: CamperVanPainter(
                          anim: _flow,
                          soc: soc,
                          solarOn: enableSolar && dailySolar > 0,
                          boosterOn: enableBooster && dailyAlternator > 0,
                          shoreOn: enableShore230 && dailyShore > 0,
                          solarW: solarPanels,
                          boosterA: boosterAlternator,
                          shoreW: shorePowerAmps * 12.0,
                          inputWh: totalInput,
                          usedWh: dailyConsumption,
                          usableWh: usableBatteryWh,
                        ),
                      ),
                    ),
                    if (enableSolar)
                      Positioned(
                        top: 6,
                        left: 6,
                        child: _chip(
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.wb_sunny,
                                  color: kAmber, size: 13),
                              const SizedBox(width: 4),
                              Text(tr(_tx, 'h_sol', [fmt(sunHours)]),
                                  style: const TextStyle(
                                      color: kAmber,
                                      fontSize: 10,
                                      fontWeight: FontWeight.bold)),
                            ],
                          ),
                          kAmber,
                        ),
                      ),
                    if (enableShore230)
                      Positioned(
                        top: enableSolar ? 34 : 6,
                        left: 6,
                        child: _chip(
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.power, color: kBlue, size: 13),
                              const SizedBox(width: 4),
                              Text('230V (${fmt(shoreHours)}h)',
                                  style: const TextStyle(
                                      color: kBlue,
                                      fontSize: 10,
                                      fontWeight: FontWeight.bold)),
                            ],
                          ),
                          kBlue,
                        ),
                      ),
                    Positioned(
                      top: 6,
                      right: 6,
                      child: _chip(
                        Text(
                          enableSolar
                              ? tr(_tx, 'paneles_chip',
                                  [solarPanels.toInt(), dailySolar.toInt()])
                              : tr(_tx, 'paneles_off'),
                          textAlign: TextAlign.right,
                          style: TextStyle(
                              color: enableSolar ? kAmber : Colors.white38,
                              fontSize: 10,
                              fontWeight: FontWeight.bold),
                        ),
                        kBlue,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              _metricBox(tr(_tx, 'm_bateria'), '${totalBatteryWh.toInt()} Wh', kGreen),
              const SizedBox(width: 6),
              _metricBox(tr(_tx, 'm_solar'),
                  enableSolar ? '+${dailySolar.toInt()} Wh' : '0 Wh', kAmber),
              const SizedBox(width: 6),
              _metricBox(
                  tr(_tx, 'm_booster'),
                  enableBooster ? '+${dailyAlternator.toInt()} Wh' : '0 Wh',
                  kBlue),
              const SizedBox(width: 6),
              _metricBox(
                  tr(_tx, 'm_230'),
                  enableShore230 ? '+${dailyShore.toInt()} Wh' : '0 Wh',
                  Colors.purpleAccent),
            ],
          ),
        ],
      ),
    );
  }

  Widget _metricBox(String label, String value, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
        decoration: BoxDecoration(
          color: kBg,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: op(color, 0.35)),
        ),
        child: Column(
          children: [
            Text(label,
                style: const TextStyle(color: Colors.white60, fontSize: 10)),
            const SizedBox(height: 2),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(value,
                  style: TextStyle(
                      color: color,
                      fontWeight: FontWeight.bold,
                      fontSize: 12)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBalanceCard({
    required double dailyConsumption,
    required double totalInput,
    required double autonomyDays,
    required double netBalance,
    required double coverage,
  }) {
    final barColor = coverage >= 1 ? kGreen : (coverage >= 0.7 ? kAmber : kRed);

    final autoText = autonomyDays < 0
        ? tr(_tx, 'infinito')
        : tr(_tx, 'dias', [autonomyDays.toStringAsFixed(1)]);
    final autoColor = autonomyDays < 0
        ? kGreen
        : (autonomyDays >= 2 ? kGreen : (autonomyDays >= 1 ? kAmber : kRed));

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF0369A1), Color(0xFF0284C7)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(tr(_tx, 'res_t'),
              style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Colors.white)),
          const SizedBox(height: 12),
          Row(
            children: [
              _bigStat(tr(_tx, 'consumo_d'), '${dailyConsumption.toInt()} Wh',
                  Colors.white),
              _bigStat(
                  tr(_tx, 'entrada_d'), '${totalInput.toInt()} Wh', Colors.white),
              _bigStat(tr(_tx, 'autonomia'), autoText, autoColor),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(tr(_tx, 'cobertura'),
                  style: TextStyle(color: Colors.white70, fontSize: 12)),
              Text('${(coverage * 100).toInt()} %',
                  style: const TextStyle(
                      color: Colors.white, fontWeight: FontWeight.bold)),
            ],
          ),
          const SizedBox(height: 6),
          LinearProgressIndicator(
            value: coverage.clamp(0.0, 1.0).toDouble(),
            minHeight: 10,
            borderRadius: BorderRadius.circular(6),
            backgroundColor: Colors.black26,
            color: barColor,
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: Colors.black26,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(
              children: [
                Icon(
                    netBalance >= 0
                        ? Icons.check_circle
                        : Icons.warning_amber_rounded,
                    color: netBalance >= 0 ? kGreen : Colors.orangeAccent),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    netBalance >= 0
                        ? tr(_tx, 'sobran', [netBalance.toInt()])
                        : tr(_tx, 'deficit_txt', [netBalance.abs().toInt()]),
                    style: TextStyle(
                        color: netBalance >= 0 ? kGreen : Colors.orangeAccent,
                        fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _bigStat(String label, String value, Color color) {
    return Expanded(
      child: Column(
        children: [
          Text(label,
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.white70, fontSize: 11)),
          const SizedBox(height: 2),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(value,
                style: TextStyle(
                    fontSize: 17, fontWeight: FontWeight.bold, color: color)),
          ),
        ],
      ),
    );
  }

  Widget _buildConfigCard() {
    return _card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(tr(_tx, 'tipo_bat'),
              style: TextStyle(color: Colors.white70)),
          const SizedBox(height: 6),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(
              color: kBg,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: Colors.white24),
            ),
            child: DropdownButton<String>(
              value: batteryType,
              isExpanded: true,
              dropdownColor: kCard,
              underline: const SizedBox(),
              items: batteryEfficiencyMap.keys
                  .map((t) => DropdownMenuItem<String>(
                        value: t,
                        child: Text(tr(_tx, 'util_pct', [
                          _bateriaTxt(t),
                          (batteryEfficiencyMap[t]! * 100).toInt()
                        ])),
                      ))
                  .toList(),
              onChanged: (v) {
                if (v != null) _update(() => batteryType = v);
              },
            ),
          ),
          const SizedBox(height: 12),
          _slider(Icons.battery_charging_full, tr(_tx, 'cap_bat'), 'Ah',
              batteryCapacity, 50, 400, 5,
              (v) => _update(() => batteryCapacity = v)),
          const Divider(height: 24, color: Colors.white12),
          Row(
            children: [
              const Icon(Icons.solar_power, color: kAmber, size: 20),
              const SizedBox(width: 8),
              Expanded(
                  child: Text(tr(_tx, 'paneles_sol'),
                      style: TextStyle(fontWeight: FontWeight.bold))),
              Switch(
                value: enableSolar,
                activeColor: kAmber,
                onChanged: (val) => _update(() => enableSolar = val),
              ),
            ],
          ),
          if (enableSolar) ...[
            _slider(Icons.wb_sunny, tr(_tx, 'pot_paneles'), 'W', solarPanels, 50,
                1000, 25, (v) => _update(() => solarPanels = v)),
            _slider(Icons.access_time, tr(_tx, 'horas_sol'), tr(_tx, 'h_dia'), sunHours,
                1, 8, 0.5, (v) => _update(() => sunHours = v)),
          ],
          const Divider(height: 24, color: Colors.white12),
          Row(
            children: [
              const Icon(Icons.bolt, color: kBlue, size: 20),
              const SizedBox(width: 8),
              Expanded(
                  child: Text(tr(_tx, 'booster_alt'),
                      style: TextStyle(fontWeight: FontWeight.bold))),
              Switch(
                value: enableBooster,
                activeColor: kBlue,
                onChanged: (val) => _update(() => enableBooster = val),
              ),
            ],
          ),
          if (enableBooster) ...[
            _slider(Icons.electric_car, tr(_tx, 'int_booster'), 'A',
                boosterAlternator, 0, 100, 5,
                (v) => _update(() => boosterAlternator = v)),
            _slider(Icons.timer, tr(_tx, 'h_cond'), tr(_tx, 'h_dia'), drivingHours,
                0, 6, 0.5, (v) => _update(() => drivingHours = v)),
          ],
          const Divider(height: 24, color: Colors.white12),
          Row(
            children: [
              const Icon(Icons.power, color: Colors.purpleAccent, size: 20),
              const SizedBox(width: 8),
              Expanded(
                  child: Text(tr(_tx, 'toma230'),
                      style: TextStyle(fontWeight: FontWeight.bold))),
              Switch(
                value: enableShore230,
                activeColor: Colors.purpleAccent,
                onChanged: (val) => _update(() => enableShore230 = val),
              ),
            ],
          ),
          if (enableShore230) ...[
            _slider(Icons.ev_station, tr(_tx, 'carg230'), 'A (12V)',
                shorePowerAmps, 5, 50, 5,
                (v) => _update(() => shorePowerAmps = v)),
            _slider(Icons.timer_outlined, tr(_tx, 'h_230'), tr(_tx, 'h_dia'),
                shoreHours, 0, 24, 1, (v) => _update(() => shoreHours = v)),
          ],
        ],
      ),
    );
  }

  Widget _slider(IconData icon, String label, String unit, double value,
      double min, double max, double step, ValueChanged<double> onChanged) {
    var divisions = ((max - min) / step).round();
    if (divisions <= 0) divisions = 1;
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 16, color: Colors.white54),
              const SizedBox(width: 8),
              Expanded(
                child: Text(label,
                    style:
                        const TextStyle(color: Colors.white70, fontSize: 13)),
              ),
              Text('${fmt(value)} $unit',
                  style: const TextStyle(
                      fontWeight: FontWeight.bold, color: kBlue)),
            ],
          ),
          Slider(
            value: value,
            min: min,
            max: max,
            divisions: divisions,
            onChanged: onChanged,
          ),
        ],
      ),
    );
  }

  Widget _buildConsumerList(double total) {
    if (consumers.isEmpty) {
      return _card(
        child: Text(tr(_tx, 'sin_cons'),
            style: TextStyle(color: Colors.white60)),
      );
    }
    return Column(
      children: [
        for (int i = 0; i < consumers.length; i++)
          Container(
            margin: const EdgeInsets.only(bottom: 8),
            padding: const EdgeInsets.fromLTRB(14, 10, 4, 10),
            decoration: BoxDecoration(
              color: kCard,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: Colors.white10),
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: InkWell(
                        onTap: () => _editConsumer(i),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(consumers[i].etiqueta,
                                style: const TextStyle(
                                    fontWeight: FontWeight.bold)),
                            const SizedBox(height: 2),
                            Text(
                              tr(_tx, 'w_h', [fmt(consumers[i].power), fmt(consumers[i].hours)]),
                              style: const TextStyle(
                                  color: Colors.white60, fontSize: 12),
                            ),
                          ],
                        ),
                      ),
                    ),
                    Text('${consumers[i].wh.toInt()} Wh',
                        style: const TextStyle(
                            color: kRed, fontWeight: FontWeight.bold)),
                    IconButton(
                      icon: const Icon(Icons.edit, size: 18),
                      color: Colors.white54,
                      onPressed: () => _editConsumer(i),
                    ),
                    IconButton(
                      icon: const Icon(Icons.delete, size: 20),
                      color: kRed,
                      onPressed: () => _update(() => consumers.removeAt(i)),
                    ),
                  ],
                ),
                Padding(
                  padding: const EdgeInsets.only(right: 10),
                  child: LinearProgressIndicator(
                    value: total > 0 ? consumers[i].wh / total : 0,
                    minHeight: 4,
                    borderRadius: BorderRadius.circular(4),
                    backgroundColor: Colors.white10,
                    color: op(kRed, 0.8),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _buildAddCard() {
    return _card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(tr(_tx, 'frecuentes'),
              style: TextStyle(color: Colors.white70, fontSize: 12)),
          const SizedBox(height: 6),
          Wrap(
            spacing: 8,
            runSpacing: 0,
            children: [
              for (final p in presets)
                ActionChip(
                  label: Text(p.etiqueta, style: const TextStyle(fontSize: 12)),
                  onPressed: () {
                    _nameController.text = p.etiqueta;
                    _powerController.text = fmt(p.power);
                    _hoursController.text = fmt(p.hours);
                  },
                ),
            ],
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _nameController,
            textCapitalization: TextCapitalization.sentences,
            decoration: InputDecoration(labelText: tr(_tx, 'nombre_ap')),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _powerController,
                  keyboardType: numKeyboard,
                  decoration: InputDecoration(labelText: tr(_tx, 'pot_w')),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextField(
                  controller: _hoursController,
                  keyboardType: numKeyboard,
                  decoration: InputDecoration(labelText: tr(_tx, 'horas_dia')),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: _addConsumer,
              icon: const Icon(Icons.add),
              label: Text(tr(_tx, 'anadir_lista')),
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Dibujo del esquema (inspirado en el logo de la app)
// ---------------------------------------------------------------------------
class CamperVanPainter extends CustomPainter {
  final Animation<double> anim;
  final double soc;
  final bool solarOn;
  final bool boosterOn;
  final bool shoreOn;
  final double solarW;
  final double boosterA;
  final double shoreW;
  final double inputWh;
  final double usedWh;
  final double usableWh;

  CamperVanPainter({
    required this.anim,
    required this.soc,
    required this.solarOn,
    required this.boosterOn,
    required this.shoreOn,
    required this.solarW,
    required this.boosterA,
    required this.shoreW,
    required this.inputWh,
    required this.usedWh,
    required this.usableWh,
  }) : super(repaint: anim);

  static const double w = 400;
  static const double h = 340;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / w, size.height / h);

    _drawSun(canvas);
    _drawDashedRays(canvas);
    _drawPanel(canvas);
    _drawShoreBadge(canvas);
    _drawVan(canvas);
    _drawCalzos(canvas);
    _drawGauge(canvas);
    _drawBattery(canvas);
    _drawFlows(canvas);

    canvas.restore();
  }

  void _drawSun(Canvas canvas) {
    const c = Offset(48, 62);
    if (!solarOn) return;

    final beam = Path()
      ..moveTo(c.dx, c.dy)
      ..lineTo(215, 50)
      ..lineTo(200, 84)
      ..close();
    canvas.drawPath(beam, Paint()..color = op(kAmber, 0.10));

    canvas.drawCircle(
      c,
      36,
      Paint()
        ..shader = RadialGradient(
          colors: [op(kAmber, 0.55), op(kAmber, 0.0)],
        ).createShader(Rect.fromCircle(center: c, radius: 36)),
    );
    canvas.drawCircle(c, 15, Paint()..color = const Color(0xFFFDE68A));
    canvas.drawCircle(c, 11, Paint()..color = kAmber);

    final ray = Paint()
      ..color = kAmber
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;
    for (int i = 0; i < 10; i++) {
      final a = i * math.pi / 5;
      canvas.drawLine(
        Offset(c.dx + 20 * math.cos(a), c.dy + 20 * math.sin(a)),
        Offset(c.dx + 27 * math.cos(a), c.dy + 27 * math.sin(a)),
        ray,
      );
    }
  }

  // Rayitos discontinuos sobre el panel (como en el logo)
  void _drawDashedRays(Canvas canvas) {
    if (!solarOn) return;
    const c = Offset(262, 72);
    for (int i = 0; i < 6; i++) {
      final a = -math.pi * (0.18 + 0.64 * i / 5);
      final pulse = 0.55 + 0.45 * math.sin(anim.value * 2 * math.pi + i);
      final p = Paint()
        ..color = op(kAmber, pulse)
        ..strokeWidth = 2
        ..strokeCap = StrokeCap.round;
      canvas.drawLine(
        Offset(c.dx + 44 * math.cos(a), c.dy + 44 * math.sin(a)),
        Offset(c.dx + 54 * math.cos(a), c.dy + 54 * math.sin(a)),
        p,
      );
    }
  }

  // Etiqueta 230V a la derecha de la autocaravana
  void _drawShoreBadge(Canvas canvas) {
    final r = RRect.fromRectAndRadius(
      const Rect.fromLTWH(344, 168, 52, 24),
      const Radius.circular(7),
    );
    final c = shoreOn ? kBlue : Colors.white24;
    canvas.drawRRect(r, Paint()..color = op(c, shoreOn ? 0.35 : 0.12));
    canvas.drawRRect(
      r,
      Paint()
        ..color = c
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.8,
    );
    _text(canvas, '230V', const Offset(370, 180), 11,
        shoreOn ? Colors.white : Colors.white38);
  }

  void _drawPanel(Canvas canvas) {
    const tl = Offset(215, 50);
    const tr = Offset(315, 50);
    const br = Offset(300, 84);
    const bl = Offset(200, 84);

    final leg = Paint()
      ..color = const Color(0xFFE2E8F0)
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(const Offset(225, 84), const Offset(225, 94), leg);
    canvas.drawLine(const Offset(285, 84), const Offset(285, 94), leg);

    final path = Path()
      ..moveTo(tl.dx, tl.dy)
      ..lineTo(tr.dx, tr.dy)
      ..lineTo(br.dx, br.dy)
      ..lineTo(bl.dx, bl.dy)
      ..close();

    canvas.drawPath(
      path,
      Paint()
        ..shader = LinearGradient(
          colors: solarOn
              ? [const Color(0xFF2A5C8F), const Color(0xFF0B1B33)]
              : [Colors.grey.shade800, Colors.grey.shade900],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ).createShader(const Rect.fromLTRB(200, 50, 315, 84)),
    );

    if (solarOn) {
      final grid = Paint()
        ..color = op(Colors.white, 0.35)
        ..strokeWidth = 0.8;
      for (int i = 1; i < 7; i++) {
        final t = i / 7;
        canvas.drawLine(Offset.lerp(tl, tr, t)!, Offset.lerp(bl, br, t)!, grid);
      }
      canvas.drawLine(
          Offset.lerp(tl, bl, 0.5)!, Offset.lerp(tr, br, 0.5)!, grid);
    }

    canvas.drawPath(
      path,
      Paint()
        ..color = solarOn ? const Color(0xFFE2E8F0) : Colors.grey
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6
        ..strokeJoin = StrokeJoin.round,
    );

    final pill = RRect.fromRectAndRadius(
      Rect.fromCenter(center: const Offset(257, 67), width: 54, height: 16),
      const Radius.circular(8),
    );
    canvas.drawRRect(pill, Paint()..color = op(Colors.black, 0.6));
    _text(canvas, solarOn ? '${solarW.toInt()} W' : 'OFF',
        const Offset(257, 67), 11, solarOn ? kAmber : Colors.white38);
  }

  void _drawVan(Canvas canvas) {
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(200, 237), width: 310, height: 8),
      Paint()..color = op(Colors.black, 0.4),
    );

    canvas.save();
    canvas.translate(58, 92);
    canvas.scale(0.6);

    const white = Color(0xFFF8FAFC);
    const edge = Color(0xFFCBD5E1);
    const dark = Color(0xFF1E293B);

    final fill = Paint()..color = white;
    final edgeLine = Paint()
      ..color = edge
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5
      ..strokeJoin = StrokeJoin.round
      ..strokeCap = StrokeCap.round;

    final bulge = RRect.fromRectAndRadius(
        const Rect.fromLTWH(430, 92, 40, 82), const Radius.circular(14));
    canvas.drawRRect(bulge, fill);
    canvas.drawRRect(bulge, edgeLine);

    final van = Path()
      ..moveTo(445, 214)
      ..lineTo(445, 28)
      ..quadraticBezierTo(445, 3, 420, 3)
      ..lineTo(95, 3)
      ..cubicTo(62, 3, 48, 20, 48, 44)
      ..lineTo(48, 58)
      ..quadraticBezierTo(48, 68, 60, 68)
      ..lineTo(118, 68)
      ..lineTo(34, 148)
      ..quadraticBezierTo(4, 152, 2, 176)
      ..lineTo(2, 196)
      ..quadraticBezierTo(2, 214, 22, 214)
      ..close();
    canvas.drawPath(van, fill);
    canvas.drawPath(van, edgeLine);

    canvas.drawRRect(
      RRect.fromRectAndRadius(
          const Rect.fromLTWH(0, 194, 38, 16), const Radius.circular(6)),
      Paint()..color = const Color(0xFF94A3B8),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
          const Rect.fromLTWH(6, 160, 18, 10), const Radius.circular(4)),
      Paint()..color = kAmber,
    );

    canvas.drawLine(
        const Offset(180, 33),
        const Offset(435, 33),
        Paint()
          ..color = edge
          ..strokeWidth = 3
          ..strokeCap = StrokeCap.round);

    final glass = Paint()..color = dark;

    canvas.drawRRect(
      RRect.fromRectAndRadius(
          const Rect.fromLTWH(98, 18, 68, 28), const Radius.circular(14)),
      glass,
    );

    final cabWin = Path()
      ..moveTo(118, 82)
      ..lineTo(165, 82)
      ..lineTo(165, 138)
      ..lineTo(70, 138)
      ..close();
    canvas.drawPath(cabWin, Paint()..color = dark);
    canvas.drawPath(
      cabWin,
      Paint()
        ..color = dark
        ..style = PaintingStyle.stroke
        ..strokeWidth = 8
        ..strokeJoin = StrokeJoin.round,
    );

    canvas.drawLine(const Offset(172, 72), const Offset(172, 205), edgeLine);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
          const Rect.fromLTWH(150, 150, 14, 5), const Radius.circular(2)),
      Paint()..color = const Color(0xFF94A3B8),
    );

    canvas.drawRRect(
      RRect.fromRectAndRadius(
          const Rect.fromLTWH(198, 58, 94, 50), const Radius.circular(10)),
      glass,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
          const Rect.fromLTWH(366, 58, 56, 40), const Radius.circular(10)),
      glass,
    );

    canvas.drawRRect(
      RRect.fromRectAndRadius(
          const Rect.fromLTWH(394, 128, 40, 70), const Radius.circular(8)),
      edgeLine,
    );

    final booster = RRect.fromRectAndRadius(
        const Rect.fromLTWH(300, 112, 56, 40), const Radius.circular(8));
    canvas.drawRRect(
        booster,
        Paint()
          ..color =
              boosterOn ? const Color(0xFFF59E0B) : Colors.grey.shade700);
    canvas.drawRRect(
      booster,
      Paint()
        ..color = boosterOn ? const Color(0xFFB45309) : Colors.grey.shade900
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3,
    );

    for (final cx in [70.0, 350.0]) {
      final c = Offset(cx, 210);
      canvas.drawCircle(c, 31, Paint()..color = kBg);
      canvas.drawCircle(c, 25, Paint()..color = white);
      canvas.drawCircle(c, 18, Paint()..color = dark);
      canvas.drawCircle(c, 10, Paint()..color = white);
      canvas.drawCircle(c, 3.5, Paint()..color = dark);
    }

    canvas.restore();

    _text(canvas, 'BOOSTER', const Offset(255, 166), 6.5,
        boosterOn ? const Color(0xFF1F2937) : Colors.white38);
    _text(canvas, boosterOn ? '${boosterA.toInt()} A' : 'OFF',
        const Offset(255, 177), 9,
        boosterOn ? const Color(0xFF1F2937) : Colors.white38);
  }

  // Línea de suelo y calzos ámbar bajo las ruedas (como en el logo)
  void _drawCalzos(Canvas canvas) {
    canvas.drawLine(
      const Offset(14, 242),
      const Offset(386, 242),
      Paint()
        ..color = op(Colors.white, 0.22)
        ..strokeWidth = 1.5,
    );

    for (final cx in [100.0, 268.0]) {
      final wedge = Path()
        ..moveTo(cx - 34, 242)
        ..lineTo(cx + 14, 242)
        ..lineTo(cx + 14, 233)
        ..lineTo(cx + 6, 231)
        ..close();
      canvas.drawPath(wedge, Paint()..color = kAmber);
      canvas.drawPath(
        wedge,
        Paint()
          ..color = const Color(0xFFB45309)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.4
          ..strokeJoin = StrokeJoin.round,
      );
      final stria = Paint()
        ..color = const Color(0xFFB45309)
        ..strokeWidth = 1.2;
      for (final dx in [-24.0, -15.0, -6.0]) {
        canvas.drawLine(Offset(cx + dx, 242), Offset(cx + dx + 8, 237), stria);
      }
    }
  }

  // Indicador de inclinación abajo a la izquierda (como en el logo)
  void _drawGauge(Canvas canvas) {
    const c = Offset(52, 296);
    canvas.drawCircle(c, 27, Paint()..color = const Color(0xFF0B1220));
    canvas.drawCircle(
      c,
      27,
      Paint()
        ..color = const Color(0xFF64748B)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5,
    );

    final tick = Paint()
      ..color = op(Colors.white, 0.6)
      ..strokeWidth = 1;
    for (int i = 0; i <= 10; i++) {
      final a = math.pi * (0.75 + 1.5 * i / 10);
      canvas.drawLine(
        Offset(c.dx + 20 * math.cos(a), c.dy + 20 * math.sin(a)),
        Offset(c.dx + 24 * math.cos(a), c.dy + 24 * math.sin(a)),
        tick,
      );
    }

    // Aguja con un ligero balanceo
    final na = 1.5 * math.pi + 0.22 * math.sin(anim.value * 2 * math.pi);
    canvas.drawLine(
      c,
      Offset(c.dx + 19 * math.cos(na), c.dy + 19 * math.sin(na)),
      Paint()
        ..color = kGreen
        ..strokeWidth = 2.5
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawCircle(c, 5, Paint()..color = kGreen);
    _text(canvas, '-3° / +4°', Offset(c.dx, c.dy + 15), 6.5, Colors.white70);

    // Flecha verde curva alrededor
    final arc = Rect.fromCircle(center: c, radius: 33);
    final arrow = Paint()
      ..color = kGreen
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.4
      ..strokeCap = StrokeCap.round;
    const start = -1.3;
    const sweep = 1.9;
    canvas.drawArc(arc, start, sweep, false, arrow);

    const endA = start + sweep;
    final p = Offset(c.dx + 33 * math.cos(endA), c.dy + 33 * math.sin(endA));
    final dir = Offset(-math.sin(endA), math.cos(endA));
    final perp = Offset(-dir.dy, dir.dx);
    final head = Path()
      ..moveTo(p.dx + dir.dx * 7, p.dy + dir.dy * 7)
      ..lineTo(p.dx + perp.dx * 4.5, p.dy + perp.dy * 4.5)
      ..lineTo(p.dx - perp.dx * 4.5, p.dy - perp.dy * 4.5)
      ..close();
    canvas.drawPath(head, Paint()..color = kGreen);
  }

  void _drawBattery(Canvas canvas) {
    const x = 120.0, y = 262.0;
    final body = RRect.fromRectAndRadius(
        const Rect.fromLTWH(x, y, 130, 34), const Radius.circular(7));
    canvas.drawRRect(body, Paint()..color = const Color(0xFF0B1220));
    canvas.drawRRect(
      body,
      Paint()
        ..color = const Color(0xFFE2E8F0)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
          const Rect.fromLTWH(x + 130, y + 9, 6, 16), const Radius.circular(2)),
      Paint()..color = const Color(0xFFE2E8F0),
    );

    final Color c = soc > 0.5
        ? const Color(0xFF10B981)
        : (soc > 0.25 ? const Color(0xFFF59E0B) : const Color(0xFFEF4444));
    final filled = (soc * 5).ceil().clamp(0, 5);
    const segW = 20.8;
    for (int i = 0; i < 5; i++) {
      final segColor = Color.lerp(
          const Color(0xFF22C55E), const Color(0xFFF97316), i / 4)!;
      canvas.drawRRect(
        RRect.fromRectAndRadius(
            Rect.fromLTWH(x + 7 + i * (segW + 3), y + 6, segW, 22),
            const Radius.circular(3)),
        Paint()..color = i < filled ? segColor : const Color(0xFF334155),
      );
    }

    _text(canvas, tr(_tx, 'carga', [(soc * 100).round()]), const Offset(185, 312), 11,
        c);
    _text(canvas, tr(_tx, 'wh_utiles', [usableWh.toInt()]),
        const Offset(185, 327), 8, Colors.white70);
  }

  void _drawFlows(Canvas canvas) {
    // Panel solar -> batería (directo, sin pasar por el booster)
    _flowLine(
      canvas,
      const [Offset(236, 84), Offset(236, 258)],
      kGreen,
      solarOn,
    );

    // 230V -> batería (azul, entra por la derecha como en el logo)
    _flowLine(
      canvas,
      const [Offset(370, 193), Offset(370, 279), Offset(262, 279)],
      kBlue,
      shoreOn,
    );

    // Booster (cargador 12/12 del alternador) -> batería
    _flowLine(
      canvas,
      const [
        Offset(255, 184),
        Offset(255, 196),
        Offset(245, 196),
        Offset(245, 258)
      ],
      kGreen,
      boosterOn,
    );

    // Batería -> consumo
    _flowLine(
      canvas,
      const [Offset(155, 260), Offset(155, 224)],
      kRed,
      true,
    );

    _text(canvas, '+${inputWh.toInt()} Wh/d', const Offset(280, 262), 8.5,
        kGreen);
    _text(canvas, '-${usedWh.toInt()} Wh/d', const Offset(112, 247), 8.5, kRed);
  }

  void _flowLine(Canvas canvas, List<Offset> pts, Color color, bool active) {
    final line = Paint()
      ..color = op(color, active ? 0.95 : 0.15)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.4
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final path = Path()..moveTo(pts.first.dx, pts.first.dy);
    for (final p in pts.skip(1)) {
      path.lineTo(p.dx, p.dy);
    }
    canvas.drawPath(path, line);

    final a = pts[pts.length - 2];
    final b = pts.last;
    final ang = math.atan2(b.dy - a.dy, b.dx - a.dx);
    final head = Path()
      ..moveTo(b.dx - 7 * math.cos(ang - 0.5), b.dy - 7 * math.sin(ang - 0.5))
      ..lineTo(b.dx, b.dy)
      ..lineTo(b.dx - 7 * math.cos(ang + 0.5), b.dy - 7 * math.sin(ang + 0.5));
    canvas.drawPath(head, line);

    if (!active) return;

    double total = 0;
    for (int i = 0; i < pts.length - 1; i++) {
      total += (pts[i + 1] - pts[i]).distance;
    }
    for (int k = 0; k < 3; k++) {
      double d = ((anim.value + k / 3) % 1.0) * total;
      for (int i = 0; i < pts.length - 1; i++) {
        final seg = (pts[i + 1] - pts[i]).distance;
        if (d <= seg) {
          final pos = Offset.lerp(pts[i], pts[i + 1], d / seg)!;
          canvas.drawCircle(pos, 5, Paint()..color = op(color, 0.35));
          canvas.drawCircle(pos, 2.8, Paint()..color = Colors.white);
          break;
        }
        d -= seg;
      }
    }
  }

  void _text(Canvas canvas, String t, Offset center, double size, Color color) {
    final tp = TextPainter(
      text: TextSpan(
        text: t,
        style: TextStyle(
            color: color, fontSize: size, fontWeight: FontWeight.bold),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, center - Offset(tp.width / 2, tp.height / 2));
  }

  @override
  bool shouldRepaint(covariant CamperVanPainter old) =>
      old.soc != soc ||
      old.solarOn != solarOn ||
      old.boosterOn != boosterOn ||
      old.shoreOn != shoreOn ||
      old.solarW != solarW ||
      old.boosterA != boosterA ||
      old.shoreW != shoreW ||
      old.inputWh != inputWh ||
      old.usedWh != usedWh ||
      old.usableWh != usableWh;
}
