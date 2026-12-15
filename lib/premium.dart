import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'idiomas.dart';

// ---------------------------------------------------------------------------
// MODO PRUEBA: permite activar/desactivar premium con un botón para probar.
// IMPORTANTE: poner en false ANTES de subir la versión a Play Store.
// ---------------------------------------------------------------------------
const bool kPremiumTestMode = true;

// Texto del precio (cuando exista la compra real se leerá de Play Console).
const String kPremiumPriceText = '1,99 €';

// ---------------------------------------------------------------------------
// Límites de la versión gratuita (se usan en el resto de pantallas).
// ---------------------------------------------------------------------------
const int kFreeMaxPlaces = 1; // lugares guardados
const int kFreeMaxDevices = 5; // equipos en la pantalla Energía

const Color _kBg = Color(0xFF0F172A);
const Color _kCard = Color(0xFF1E293B);
const Color _kAmber = Color(0xFFFBBF24);
const Color _kGreen = Color(0xFF4ADE80);

// ---------------------------------------------------------------------------
// Textos en cinco idiomas: español, English, Deutsch, Français, Italiano
// ---------------------------------------------------------------------------
const Map<String, List<String>> _tx = {
  'f1_t': [
    'Calzos en centímetros',
    'Levelling wedges in centimetres',
    'Auffahrkeile in Zentimetern',
    'Cales en centimètres',
    'Cunei in centimetri',
  ],
  'f1_s': [
    'Nivela a la primera: vista 3D y cm exactos por rueda',
    'Level first time: 3D view and exact cm per wheel',
    'Gleich beim ersten Mal ausgleichen: 3D-Ansicht und genaue cm pro Rad',
    'Mettez à niveau du premier coup : vue 3D et cm exacts par roue',
    'Livella al primo colpo: vista 3D e cm esatti per ruota',
  ],
  'f6_t': [
    'Aviso sonoro al nivelar',
    'Sound alert when level',
    'Signalton beim Ausrichten',
    'Alerte sonore à la mise à niveau',
    'Avviso sonoro in piano',
  ],
  'f6_s': [
    'Ajusta los calzos sin mirar el móvil: suena cuando estás nivelado',
    'Adjust the wedges without looking at your phone: it beeps when you are level',
    'Keile einstellen, ohne aufs Handy zu schauen: es piept, sobald du eben stehst',
    'Réglez les cales sans regarder le téléphone : il sonne quand vous êtes à niveau',
    'Regola i cunei senza guardare il telefono: suona quando sei in piano',
  ],
  'f7_t': [
    'Lugares ilimitados',
    'Unlimited places',
    'Unbegrenzte Orte',
    'Lieux illimités',
    'Luoghi illimitati',
  ],
  'f7_s': [
    'Guarda todos los sitios donde aparcas, no solo uno',
    'Save every place where you park, not just one',
    'Speichere alle Orte, an denen du parkst, nicht nur einen',
    'Enregistrez tous les endroits où vous stationnez, pas un seul',
    'Salva tutti i posti dove parcheggi, non solo uno',
  ],
  'f8_t': [
    'Equipos ilimitados',
    'Unlimited appliances',
    'Unbegrenzte Geräte',
    'Appareils illimités',
    'Apparecchi illimitati',
  ],
  'f8_s': [
    'Añade todos tus aparatos al cálculo de Energía',
    'Add all your appliances to the Energy calculation',
    'Füge alle deine Geräte zur Energieberechnung hinzu',
    "Ajoutez tous vos appareils au calcul d'Énergie",
    "Aggiungi tutti i tuoi apparecchi al calcolo dell'Energia",
  ],
  'f9_t': [
    'Checklist personalizada',
    'Custom checklist',
    'Eigene Checkliste',
    'Checklist personnalisée',
    'Checklist personalizzata',
  ],
  'f9_s': [
    'Crea tus propias tareas al salir y al llegar',
    'Create your own tasks for leaving and arriving',
    'Erstelle deine eigenen Aufgaben für Abfahrt und Ankunft',
    'Créez vos propres tâches au départ et à l\'arrivée',
    'Crea le tue attività per la partenza e l\'arrivo',
  ],
  'f10_t': [
    'Sol y sombra',
    'Sun and shade',
    'Sonne und Schatten',
    'Soleil et ombre',
    'Sole e ombra',
  ],
  'f10_s': [
    'Trayectoria del sol durante el día y consejo para orientar y buscar sombra',
    'Sun path through the day and tips to position and find shade',
    'Sonnenverlauf über den Tag und Tipps zum Ausrichten und für Schatten',
    'Trajectoire du soleil dans la journée et conseils pour s\'orienter et trouver de l\'ombre',
    'Percorso del sole durante il giorno e consigli per orientarti e trovare ombra',
  ],
  'f3_t': [
    'Informe en PDF',
    'PDF report',
    'PDF-Bericht',
    'Rapport PDF',
    'Report PDF',
  ],
  'f3_s': [
    'Resumen de tu instalación para compartir',
    'Summary of your setup to share',
    'Zusammenfassung deiner Anlage zum Teilen',
    'Résumé de votre installation à partager',
    'Riepilogo del tuo impianto da condividere',
  ],
  'f4_t': [
    'Varias configuraciones',
    'Multiple setups',
    'Mehrere Konfigurationen',
    'Plusieurs configurations',
    'Più configurazioni',
  ],
  'f4_s': [
    'Guarda por ejemplo "verano" e "invierno"',
    'Save e.g. "summer" and "winter"',
    'Speichere z. B. „Sommer“ und „Winter“',
    'Enregistrez par exemple « été » et « hiver »',
    'Salva ad esempio "estate" e "inverno"',
  ],
  'f2_t': [
    'Perfiles de vehículo',
    'Vehicle profiles',
    'Fahrzeugprofile',
    'Profils de véhicule',
    'Profili del veicolo',
  ],
  'f2_s': [
    'Guarda las medidas de tu autocaravana',
    "Save your motorhome's dimensions",
    'Speichere die Maße deines Wohnmobils',
    'Enregistrez les dimensions de votre camping-car',
    'Salva le misure del tuo camper',
  ],
  'f5_t': [
    'Modo noche',
    'Night mode',
    'Nachtmodus',
    'Mode nuit',
    'Modalità notte',
  ],
  'f5_s': [
    'Nivela de noche sin deslumbrar',
    'Level at night without glare',
    'Nachts ausrichten ohne Blendung',
    'Mettez à niveau la nuit sans éblouir',
    'Livella di notte senza abbagliare',
  ],
  'p_on': [
    'Premium activado',
    'Premium activated',
    'Premium aktiviert',
    'Premium activé',
    'Premium attivato',
  ],
  'p_off': [
    'Hazte Premium',
    'Go Premium',
    'Premium holen',
    'Passez à Premium',
    'Passa a Premium',
  ],
  'p_gracias': [
    'Gracias por apoyar la app.',
    'Thanks for supporting the app.',
    'Danke, dass du die App unterstützt.',
    "Merci de soutenir l'appli.",
    "Grazie per supportare l'app.",
  ],
  'p_unico': [
    'Pago único. Sin suscripciones.',
    'One-time payment. No subscriptions.',
    'Einmalzahlung. Kein Abo.',
    'Paiement unique. Sans abonnement.',
    'Pagamento unico. Nessun abbonamento.',
  ],
  'p_compra': [
    'La compra estará disponible en la próxima versión.',
    'Purchasing will be available in the next version.',
    'Der Kauf ist in der nächsten Version verfügbar.',
    "L'achat sera disponible dans la prochaine version.",
    "L'acquisto sarà disponibile nella prossima versione.",
  ],
  'p_unlock': [
    'Desbloquear Premium · {0}',
    'Unlock Premium · {0}',
    'Premium freischalten · {0}',
    'Débloquer Premium · {0}',
    'Sblocca Premium · {0}',
  ],
  'p_restore': [
    'Restaurar compra',
    'Restore purchase',
    'Kauf wiederherstellen',
    "Restaurer l'achat",
    'Ripristina acquisto',
  ],
};

// ---------------------------------------------------------------------------
// Estado premium (se guarda en el móvil)
// ---------------------------------------------------------------------------
class PremiumService extends ChangeNotifier {
  PremiumService._();
  static final PremiumService instance = PremiumService._();

  static const String _kKey = 'premium_unlocked_v1';

  bool _isPremium = false;
  bool get isPremium => _isPremium;

  Future<void> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      _isPremium = prefs.getBool(_kKey) ?? false;
    } catch (_) {
      _isPremium = false;
    }
    notifyListeners();
  }

  Future<void> setPremium(bool value) async {
    _isPremium = value;
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_kKey, value);
    } catch (_) {}
  }
}

/// Úsalo antes de una función premium:
///   if (!await requirePremium(context)) return;
/// Si no es premium abre la pantalla Premium y devuelve el resultado.
Future<bool> requirePremium(BuildContext context) async {
  if (PremiumService.instance.isPremium) return true;
  await Navigator.of(context).push(
    MaterialPageRoute(builder: (_) => const PremiumPage()),
  );
  return PremiumService.instance.isPremium;
}

// ---------------------------------------------------------------------------
// Botón para la barra superior
// ---------------------------------------------------------------------------
class PremiumButton extends StatelessWidget {
  const PremiumButton({super.key});

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: PremiumService.instance,
      builder: (context, _) {
        final on = PremiumService.instance.isPremium;
        return TextButton.icon(
          onPressed: () => Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => const PremiumPage()),
          ),
          icon: Icon(
            on ? Icons.workspace_premium : Icons.workspace_premium_outlined,
            color: _kAmber,
            size: 20,
          ),
          label: Text(
            on ? 'PRO' : 'Premium',
            style: const TextStyle(
              color: _kAmber,
              fontWeight: FontWeight.bold,
            ),
          ),
        );
      },
    );
  }
}

// ---------------------------------------------------------------------------
// Pantalla Premium
// ---------------------------------------------------------------------------
class _Feature {
  final IconData icon;
  final String title; // clave de _tx
  final String subtitle; // clave de _tx
  const _Feature(this.icon, this.title, this.subtitle);
}

// Edita esta lista según las funciones premium que vayamos terminando.
const List<_Feature> _features = [
  _Feature(Icons.straighten, 'f1_t', 'f1_s'),
  _Feature(Icons.volume_up, 'f6_t', 'f6_s'),
  _Feature(Icons.place, 'f7_t', 'f7_s'),
  _Feature(Icons.electrical_services, 'f8_t', 'f8_s'),
  _Feature(Icons.checklist, 'f9_t', 'f9_s'),
  _Feature(Icons.wb_sunny, 'f10_t', 'f10_s'),
  _Feature(Icons.picture_as_pdf, 'f3_t', 'f3_s'),
  _Feature(Icons.folder_copy, 'f4_t', 'f4_s'),
  _Feature(Icons.directions_car, 'f2_t', 'f2_s'),
  _Feature(Icons.nightlight_round, 'f5_t', 'f5_s'),
];

class PremiumPage extends StatelessWidget {
  const PremiumPage({super.key});

  void _buy(BuildContext context) {
    // Aquí irá la compra real (paso 4, con in_app_purchase).
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(tr(_tx, 'p_compra')),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: PremiumService.instance,
      builder: (context, _) {
        final on = PremiumService.instance.isPremium;
        return Scaffold(
          backgroundColor: _kBg,
          appBar: AppBar(
            backgroundColor: _kCard,
            title: const Text('CamperPro Premium',
                style: TextStyle(fontWeight: FontWeight.bold)),
          ),
          body: SafeArea(
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        _kAmber.withAlpha(60),
                        _kAmber.withAlpha(15),
                      ],
                    ),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: _kAmber.withAlpha(130)),
                  ),
                  child: Column(
                    children: [
                      const Icon(Icons.workspace_premium,
                          color: _kAmber, size: 48),
                      const SizedBox(height: 8),
                      Text(
                        on ? tr(_tx, 'p_on') : tr(_tx, 'p_off'),
                        style: const TextStyle(
                            fontSize: 22, fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        on ? tr(_tx, 'p_gracias') : tr(_tx, 'p_unico'),
                        style: const TextStyle(color: Colors.white70),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                for (final f in _features)
                  Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: _kCard,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: Colors.white10),
                    ),
                    child: Row(
                      children: [
                        Icon(f.icon, color: _kAmber),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(tr(_tx, f.title),
                                  style: const TextStyle(
                                      fontWeight: FontWeight.bold)),
                              const SizedBox(height: 2),
                              Text(tr(_tx, f.subtitle),
                                  style: const TextStyle(
                                      color: Colors.white60, fontSize: 12)),
                            ],
                          ),
                        ),
                        Icon(
                          on ? Icons.check_circle : Icons.lock_outline,
                          color: on ? _kGreen : Colors.white38,
                          size: 20,
                        ),
                      ],
                    ),
                  ),
                const SizedBox(height: 8),
                if (!on) ...[
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: () => _buy(context),
                      icon: const Icon(Icons.lock_open),
                      label: Text(tr(_tx, 'p_unlock', [kPremiumPriceText])),
                    ),
                  ),
                  TextButton(
                    onPressed: () => _buy(context),
                    child: Text(tr(_tx, 'p_restore')),
                  ),
                ],
                if (kPremiumTestMode) ...[
                  const Divider(height: 32, color: Colors.white12),
                  const Text(
                    'MODO PRUEBA (quitar antes de publicar)',
                    style: TextStyle(color: Colors.white38, fontSize: 11),
                  ),
                  const SizedBox(height: 8),
                  OutlinedButton.icon(
                    onPressed: () => PremiumService.instance.setPremium(!on),
                    icon: const Icon(Icons.science),
                    label: Text(on
                        ? 'Desactivar premium (prueba)'
                        : 'Activar premium (prueba)'),
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}
