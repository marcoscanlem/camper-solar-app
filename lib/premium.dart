import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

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
  final String title;
  final String subtitle;
  const _Feature(this.icon, this.title, this.subtitle);
}

// Edita esta lista según las funciones premium que vayamos terminando.
const List<_Feature> _features = [
  _Feature(Icons.straighten, 'Calzos en centímetros',
      'Vista 3D y cm exactos para nivelar cada rueda'),
  _Feature(Icons.directions_car, 'Perfiles de vehículo',
      'Guarda las medidas de tu autocaravana'),
  _Feature(Icons.picture_as_pdf, 'Informe en PDF',
      'Resumen de tu instalación para compartir'),
  _Feature(Icons.folder_copy, 'Varias configuraciones',
      'Guarda por ejemplo "verano" e "invierno"'),
  _Feature(Icons.nightlight_round, 'Modo noche',
      'Nivela de noche sin deslumbrar'),
];

class PremiumPage extends StatelessWidget {
  const PremiumPage({super.key});

  void _buy(BuildContext context) {
    // Aquí irá la compra real (paso 4, con in_app_purchase).
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('La compra estará disponible en la próxima versión.'),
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
            title: const Text('Camper Solar Pro Premium',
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
                        on ? 'Premium activado' : 'Hazte Premium',
                        style: const TextStyle(
                            fontSize: 22, fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        on
                            ? 'Gracias por apoyar la app.'
                            : 'Pago único. Sin suscripciones.',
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
                              Text(f.title,
                                  style: const TextStyle(
                                      fontWeight: FontWeight.bold)),
                              const SizedBox(height: 2),
                              Text(f.subtitle,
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
                      label: Text('Desbloquear Premium · $kPremiumPriceText'),
                    ),
                  ),
                  TextButton(
                    onPressed: () => _buy(context),
                    child: const Text('Restaurar compra'),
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
