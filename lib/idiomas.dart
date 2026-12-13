import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// IDIOMAS DE CAMPERPRO
///
/// Idiomas disponibles: español, inglés, alemán, francés e italiano.
///  - El idioma elegido se guarda en el móvil y se recupera al abrir la app.
///  - La primera vez se usa el idioma del móvil (si es uno de los cinco)
///    o inglés en caso contrario.
///
/// Cada pantalla guarda sus textos en una tabla propia:
///   'clave': ['español', 'English', 'Deutsch', 'Français', 'Italiano']
/// y los lee con tr(tabla, 'clave'). Los huecos {0}, {1}... se rellenan
/// con los valores de la lista de argumentos.

const List<String> kIdiomas = ['es', 'en', 'de', 'fr', 'it'];

const Map<String, String> kNombreIdioma = {
  'es': 'Español',
  'en': 'English',
  'de': 'Deutsch',
  'fr': 'Français',
  'it': 'Italiano',
};

class IdiomaService extends ChangeNotifier {
  IdiomaService._();
  static final IdiomaService instance = IdiomaService._();

  static const String _kKey = 'idioma_v1';

  String _code = 'en';

  /// Código del idioma actual: es, en, de, fr o it.
  String get code => _code;

  /// Posición del idioma actual en las listas de textos.
  int get indice {
    final i = kIdiomas.indexOf(_code);
    return i < 0 ? 1 : i;
  }

  String _delSistema() {
    try {
      final c = WidgetsBinding.instance.platformDispatcher.locale.languageCode;
      return kIdiomas.contains(c) ? c : 'en';
    } catch (_) {
      return 'en';
    }
  }

  /// Carga el idioma guardado. Llamar antes de runApp.
  Future<void> load() async {
    _code = _delSistema();

    try {
      final prefs = await SharedPreferences.getInstance();
      final guardado = prefs.getString(_kKey);

      if (guardado != null && kIdiomas.contains(guardado)) {
        _code = guardado;
      }
    } catch (_) {}

    notifyListeners();
  }

  /// Cambia el idioma y lo guarda en el móvil.
  Future<void> set(String code) async {
    if (!kIdiomas.contains(code) || code == _code) return;

    _code = code;
    notifyListeners();

    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_kKey, code);
    } catch (_) {}
  }
}

typedef Textos = Map<String, List<String>>;

/// Devuelve el texto [clave] en el idioma actual.
/// Los huecos {0}, {1}... se sustituyen por [args].
String tr(Textos textos, String clave, [List<Object> args = const []]) {
  final lista = textos[clave];

  if (lista == null || lista.isEmpty) return clave;

  final i = IdiomaService.instance.indice;

  var s = i < lista.length ? lista[i] : lista[0];

  for (var n = 0; n < args.length; n++) {
    s = s.replaceAll('{$n}', '${args[n]}');
  }

  return s;
}

// ---------------------------------------------------------------------------
// Botón para la barra superior (icono de globo con la lista de idiomas)
// ---------------------------------------------------------------------------
class IdiomaButton extends StatelessWidget {
  const IdiomaButton({super.key});

  @override
  Widget build(BuildContext context) {
    final actual = IdiomaService.instance.code;

    return PopupMenuButton<String>(
      tooltip: 'Idioma / Language',
      icon: const Icon(Icons.language),
      onSelected: (c) => IdiomaService.instance.set(c),
      itemBuilder: (_) => [
        for (final c in kIdiomas)
          PopupMenuItem<String>(
            value: c,
            child: Row(
              children: [
                SizedBox(
                  width: 24,
                  child: c == actual ? const Icon(Icons.check, size: 18) : null,
                ),
                const SizedBox(width: 8),
                Text(kNombreIdioma[c]!),
              ],
            ),
          ),
      ],
    );
  }
}
