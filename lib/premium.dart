import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'idiomas.dart';

// ---------------------------------------------------------------------------
// MODO PRUEBA: permite activar/desactivar premium con un botón para probar.
// IMPORTANTE: poner en false ANTES de subir la versión a Play Store.
// ---------------------------------------------------------------------------
const bool kPremiumTestMode = true;

// Texto del precio (cuando exista la compra real se leerá de Play Console).
const String kPremiumPriceText = '2,99 €';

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
    'Vista 3D y cm exactos para nivelar cada rueda',
    '3D view and exact cm to level each wheel',
    '3D-Ansicht und genaue cm zum Ausgleichen jedes Rades',
    'Vue 3D et cm exacts pour mettre chaque roue à niveau',
    'Vista 3D e cm esatti per livellare ogni ruota',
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
  _Feature(Icons.directions_car, 'f2_t', 'f2_s'),
  _Feature(Icons.picture_as_pdf, 'f3_t', 'f3_s'),
  _Feature(Icons.folder_copy, 'f4_t', 'f4_s'),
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
