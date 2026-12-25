import 'dart:async';

import 'package:flutter/material.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'idiomas.dart';

// ---------------------------------------------------------------------------
// MODO PRUEBA: muestra un botón para activar/desactivar premium sin comprar.
// Déjalo en false para publicar. Ponlo en true solo para probar funciones.
// ---------------------------------------------------------------------------
const bool kPremiumTestMode = false;

// ID del producto de compra única creado en Play Console
// (Monetizar > Productos > Productos integrados en la aplicación).
// Tiene que ser EXACTAMENTE igual que el que crees allí.
const String kPremiumProductId = 'premium_camperpro';

// Precio de reserva: la pantalla muestra el precio real que devuelve
// Google Play (ya con tu moneda y con impuestos).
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
  'f11_t': [
    'Modo Ruta',
    'Route mode',
    'Routenmodus',
    'Mode itinéraire',
    'Modalità percorso',
  ],
  'f11_s': [
    'Ordena los sitios que quieres visitar y abre el recorrido en Google Maps',
    'Sort the places you want to visit and open the trip in Google Maps',
    'Sortiert deine Ziele und öffnet die Tour in Google Maps',
    'Classez les lieux à visiter et ouvrez le trajet dans Google Maps',
    'Ordina i luoghi da visitare e apri il percorso in Google Maps',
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
  'p_cargando': [
    'Cargando precio…',
    'Loading price…',
    'Preis wird geladen…',
    'Chargement du prix…',
    'Caricamento prezzo…',
  ],
  'p_no_disp': [
    'La compra no está disponible ahora. Comprueba tu conexión y que Google Play esté actualizado.',
    'Purchasing is not available right now. Check your connection and that Google Play is up to date.',
    'Der Kauf ist gerade nicht verfügbar. Prüfe deine Verbindung und ob Google Play aktuell ist.',
    "L'achat n'est pas disponible pour le moment. Vérifiez votre connexion et que Google Play est à jour.",
    "L'acquisto non è disponibile al momento. Controlla la connessione e che Google Play sia aggiornato.",
  ],
  'p_reintentar': [
    'Reintentar',
    'Retry',
    'Erneut versuchen',
    'Réessayer',
    'Riprova',
  ],
  'p_error': [
    'No se ha podido completar la compra. Si ya compraste Premium, pulsa «Restaurar compra».',
    'The purchase could not be completed. If you already bought Premium, tap “Restore purchase”.',
    'Der Kauf konnte nicht abgeschlossen werden. Wenn du Premium schon gekauft hast, tippe auf „Kauf wiederherstellen“.',
    "Impossible de finaliser l'achat. Si vous avez déjà acheté Premium, appuyez sur « Restaurer l'achat ».",
    "Impossibile completare l'acquisto. Se hai già acquistato Premium, tocca «Ripristina acquisto».",
  ],
  'p_pendiente': [
    'Pago pendiente. Premium se activará cuando Google Play lo confirme.',
    'Payment pending. Premium will be activated when Google Play confirms it.',
    'Zahlung ausstehend. Premium wird aktiviert, sobald Google Play es bestätigt.',
    'Paiement en attente. Premium sera activé dès que Google Play le confirmera.',
    'Pagamento in sospeso. Premium si attiverà quando Google Play lo confermerà.',
  ],
  'p_restaurando': [
    'Buscando tu compra en Google Play… Si ya compraste Premium con esta cuenta, se activará en unos segundos.',
    'Looking for your purchase on Google Play… If you already bought Premium with this account, it will be activated in a few seconds.',
    'Suche deinen Kauf bei Google Play… Wenn du Premium mit diesem Konto gekauft hast, wird es in wenigen Sekunden aktiviert.',
    "Recherche de votre achat sur Google Play… Si vous avez déjà acheté Premium avec ce compte, il sera activé dans quelques secondes.",
    'Ricerca del tuo acquisto su Google Play… Se hai già acquistato Premium con questo account, si attiverà in pochi secondi.',
  ],
};

// ---------------------------------------------------------------------------
// Estado premium (se guarda en el móvil) y compra con Google Play Billing
// ---------------------------------------------------------------------------
class PremiumService extends ChangeNotifier {
  PremiumService._();
  static final PremiumService instance = PremiumService._();

  static const String _kKey = 'premium_unlocked_v2';

  final InAppPurchase _iap = InAppPurchase.instance;
  StreamSubscription<List<PurchaseDetails>>? _sub;

  bool _isPremium = false;
  bool get isPremium => _isPremium;

  ProductDetails? _product;

  /// Producto real de Google Play (con el precio ya en tu moneda).
  ProductDetails? get product => _product;

  bool _loading = false;
  bool get loading => _loading;

  bool _buying = false;
  bool get buying => _buying;

  String? _message;

  /// Clave (de _tx) del aviso que se muestra bajo el botón de compra.
  String? get message => _message;

  /// Se llama al arrancar la app: carga lo guardado y conecta con Google Play.
  Future<void> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      _isPremium = prefs.getBool(_kKey) ?? false;
    } catch (_) {
      _isPremium = false;
    }
    notifyListeners();

    await initStore();
  }

  /// Conecta con Google Play, lee el precio y, si aún no eres premium,
  /// busca en silencio una compra anterior (por si reinstalaste la app).
  Future<void> initStore() async {
    if (_loading) return;

    _loading = true;
    notifyListeners();

    try {
      _sub ??= _iap.purchaseStream.listen(
        _onPurchases,
        onError: (_) {
          _buying = false;
          _message = 'p_error';
          notifyListeners();
        },
      );

      final disponible = await _iap.isAvailable();

      if (disponible) {
        final r = await _iap.queryProductDetails({kPremiumProductId});

        _product = r.productDetails.isEmpty ? null : r.productDetails.first;

        if (!_isPremium) await _iap.restorePurchases();
      }
    } catch (_) {
      // Sin Google Play o sin conexión: la pantalla ofrece reintentar.
    }

    _loading = false;
    notifyListeners();
  }

  Future<void> _onPurchases(List<PurchaseDetails> compras) async {
    for (final p in compras) {
      if (p.productID == kPremiumProductId) {
        switch (p.status) {
          case PurchaseStatus.pending:
            _buying = true;
            _message = 'p_pendiente';
            break;
          case PurchaseStatus.purchased:
          case PurchaseStatus.restored:
            _buying = false;
            _message = null;
            await setPremium(true);
            break;
          case PurchaseStatus.error:
            _buying = false;
            _message = 'p_error';
            break;
          case PurchaseStatus.canceled:
            _buying = false;
            _message = null;
            break;
        }
      }

      // Hay que confirmar la compra a Google Play; si no, la devuelve
      // (reembolsa) pasados unos días.
      if (p.pendingCompletePurchase) {
        try {
          await _iap.completePurchase(p);
        } catch (_) {}
      }
    }

    notifyListeners();
  }

  /// Abre el pago de Google Play.
  Future<void> buy() async {
    final p = _product;

    if (p == null || _buying) return;

    _buying = true;
    _message = null;
    notifyListeners();

    try {
      final ok = await _iap.buyNonConsumable(
        purchaseParam: PurchaseParam(productDetails: p),
      );

      if (!ok) {
        _buying = false;
        _message = 'p_error';
        notifyListeners();
      }
    } catch (_) {
      _buying = false;
      _message = 'p_error';
      notifyListeners();
    }
  }

  /// Recupera una compra hecha antes con la misma cuenta de Google.
  Future<void> restore() async {
    _message = 'p_restaurando';
    notifyListeners();

    try {
      await _iap.restorePurchases();
    } catch (_) {
      _message = 'p_error';
      notifyListeners();
    }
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
  _Feature(Icons.route, 'f11_t', 'f11_s'),
  _Feature(Icons.electrical_services, 'f8_t', 'f8_s'),
  _Feature(Icons.checklist, 'f9_t', 'f9_s'),
  _Feature(Icons.wb_sunny, 'f10_t', 'f10_s'),
  _Feature(Icons.picture_as_pdf, 'f3_t', 'f3_s'),
  _Feature(Icons.folder_copy, 'f4_t', 'f4_s'),
  _Feature(Icons.directions_car, 'f2_t', 'f2_s'),
  _Feature(Icons.nightlight_round, 'f5_t', 'f5_s'),
];

class PremiumPage extends StatefulWidget {
  const PremiumPage({super.key});

  @override
  State<PremiumPage> createState() => _PremiumPageState();
}

class _PremiumPageState extends State<PremiumPage> {
  @override
  void initState() {
    super.initState();

    // Si el precio aún no se ha cargado (sin conexión al abrir la app),
    // se intenta de nuevo al entrar aquí.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final s = PremiumService.instance;

      if (!s.isPremium && s.product == null) s.initStore();
    });
  }

  Widget _zonaCompra(PremiumService s) {
    final precio = s.product?.price ?? kPremiumPriceText;
    final sinProducto = s.product == null;

    final String etiqueta;

    if (sinProducto && s.loading) {
      etiqueta = tr(_tx, 'p_cargando');
    } else {
      etiqueta = tr(_tx, 'p_unlock', [precio]);
    }

    return Column(
      children: [
        SizedBox(
          width: double.infinity,
          child: FilledButton.icon(
            onPressed: (sinProducto || s.buying) ? null : s.buy,
            icon: s.buying
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.lock_open),
            label: Text(etiqueta),
          ),
        ),
        if (sinProducto && !s.loading) ...[
          const SizedBox(height: 8),
          Text(
            tr(_tx, 'p_no_disp'),
            textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.white60, fontSize: 12),
          ),
          TextButton(
            onPressed: s.initStore,
            child: Text(tr(_tx, 'p_reintentar')),
          ),
        ],
        TextButton(
          onPressed: s.buying ? null : s.restore,
          child: Text(tr(_tx, 'p_restore')),
        ),
        if (s.message != null)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(
              tr(_tx, s.message!),
              textAlign: TextAlign.center,
              style: const TextStyle(color: _kAmber, fontSize: 12),
            ),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: PremiumService.instance,
      builder: (context, _) {
        final s = PremiumService.instance;
        final on = s.isPremium;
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
                if (!on) _zonaCompra(s),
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
