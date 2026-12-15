import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'idiomas.dart';
import 'premium.dart';

/// CHECKLIST CAMPERPRO
/// Dos listas de recordatorio: "Al salir" y "Al llegar".
/// GRATIS:  marcar, borrar y restaurar tareas.
/// PREMIUM: crear tareas nuevas y editar el texto de las existentes.
/// Todo se guarda en el móvil.
///
/// Las tareas de serie se traducen al cambiar de idioma. Las que escribe el
/// usuario se quedan tal como las escribió.

// Colores de la app
const Color _kCard = Color(0xFF1E293B);
const Color _kOscuro = Color(0xFF0B1220);
const Color _kAmbar = Color(0xFFFBBF24);
const Color _kNaranja = Color(0xFFF97316);
const Color _kVerde = Color(0xFF4ADE80);
const Color _kAzul = Color(0xFF38BDF8);

// ---------------------------------------------------------------------------
// Textos en cinco idiomas: español, English, Deutsch, Français, Italiano
// ---------------------------------------------------------------------------
const Map<String, List<String>> _tx = {
  // Tareas de serie: al salir
  's1': [
    'Cerrar claraboyas y ventanas',
    'Close roof vents and windows',
    'Dachluken und Fenster schließen',
    'Fermer les lanterneaux et les fenêtres',
    'Chiudere oblò e finestre',
  ],
  's2': [
    'Cerrar la llave del gas',
    'Turn off the gas valve',
    'Gashahn schließen',
    'Fermer le robinet du gaz',
    'Chiudere il rubinetto del gas',
  ],
  's3': [
    'Nevera en modo 12 V (si es trivalente)',
    'Fridge on 12 V mode (if three-way)',
    'Kühlschrank auf 12-V-Betrieb (bei Dreiwege-Modell)',
    'Réfrigérateur en mode 12 V (si trimixte)',
    'Frigorifero in modalità 12 V (se trivalente)',
  ],
  's4': [
    'Bombonas bien sujetas',
    'Gas bottles securely fastened',
    'Gasflaschen gut gesichert',
    'Bouteilles de gaz bien fixées',
    'Bombole ben fissate',
  ],
  's5': [
    'Moto o bicicletas sujetas (si se llevan)',
    'Motorbike or bicycles secured (if carried)',
    'Motorrad oder Fahrräder gesichert (falls dabei)',
    'Moto ou vélos bien fixés (si transportés)',
    'Moto o biciclette fissate (se trasportate)',
  ],
  's6': [
    'Cuñas y calzos recogidos',
    'Levelling ramps and wheel chocks stowed',
    'Auffahrkeile und Unterlegkeile verstaut',
    'Cales et cales de roue rangées',
    'Cunei e ferma-ruote riposti',
  ],
  's7': [
    'Cable de 230 V desconectado y recogido',
    '230 V cable disconnected and stowed',
    '230-V-Kabel abgesteckt und verstaut',
    'Câble 230 V débranché et rangé',
    'Cavo 230 V scollegato e riposto',
  ],
  's8': [
    'Toldo, mesa y sillas recogidos',
    'Awning, table and chairs packed away',
    'Markise, Tisch und Stühle eingepackt',
    'Store, table et chaises rangés',
    'Veranda, tavolo e sedie riposti',
  ],
  's9': [
    'Escalón recogido',
    'Step retracted',
    'Trittstufe eingefahren',
    'Marchepied rentré',
    'Gradino rientrato',
  ],
  's10': [
    'Armarios, cajones y nevera cerrados',
    'Cupboards, drawers and fridge closed',
    'Schränke, Schubladen und Kühlschrank geschlossen',
    'Placards, tiroirs et réfrigérateur fermés',
    'Armadi, cassetti e frigorifero chiusi',
  ],
  's11': [
    'Objetos sueltos guardados',
    'Loose items stowed',
    'Lose Gegenstände verstaut',
    'Objets en vrac rangés',
    'Oggetti sciolti riposti',
  ],
  's12': [
    'Bomba de agua y calefacción apagadas',
    'Water pump and heating off',
    'Wasserpumpe und Heizung aus',
    "Pompe à eau et chauffage éteints",
    "Pompa dell'acqua e riscaldamento spenti",
  ],
  // Tareas de serie: al llegar
  'l1': [
    'Freno de mano puesto y marcha metida',
    'Handbrake on and in gear',
    'Handbremse angezogen und Gang eingelegt',
    'Frein à main serré et vitesse enclenchée',
    'Freno a mano inserito e marcia innestata',
  ],
  'l2': [
    'Calzar y nivelar (usa el inclinómetro)',
    'Chock and level (use the inclinometer)',
    'Unterlegen und ausrichten (Neigungsmesser nutzen)',
    "Caler et mettre à niveau (utilisez l'inclinomètre)",
    "Calzare e livellare (usa l'inclinometro)",
  ],
  'l3': [
    'Conectar el cable de 230 V (si hay toma)',
    'Connect the 230 V cable (if there is a hookup)',
    '230-V-Kabel anschließen (falls Anschluss vorhanden)',
    'Brancher le câble 230 V (si prise disponible)',
    'Collegare il cavo 230 V (se c\'è la presa)',
  ],
  'l4': [
    'Abrir la llave del gas',
    'Open the gas valve',
    'Gashahn öffnen',
    'Ouvrir le robinet du gaz',
    'Aprire il rubinetto del gas',
  ],
  'l5': [
    'Nevera: pasar de 12 V a gas o 230 V',
    'Fridge: switch from 12 V to gas or 230 V',
    'Kühlschrank: von 12 V auf Gas oder 230 V umstellen',
    'Réfrigérateur : passer du 12 V au gaz ou au 230 V',
    'Frigorifero: passare da 12 V a gas o 230 V',
  ],
  'l6': [
    'Abrir claraboyas para ventilar',
    'Open roof vents to ventilate',
    'Dachluken zum Lüften öffnen',
    'Ouvrir les lanterneaux pour aérer',
    'Aprire gli oblò per ventilare',
  ],
  'l7': [
    'Comprobar el agua limpia y conectar la bomba',
    'Check the fresh water and switch on the pump',
    'Frischwasser prüfen und Pumpe einschalten',
    "Vérifier l'eau propre et brancher la pompe",
    "Controllare l'acqua pulita e collegare la pompa",
  ],
  'l8': [
    'Sacar el escalón',
    'Extend the step',
    'Trittstufe ausfahren',
    'Sortir le marchepied',
    'Estrarre il gradino',
  ],
  'l9': [
    'Revisar la batería de servicio',
    'Check the leisure battery',
    'Aufbaubatterie prüfen',
    'Vérifier la batterie cellule',
    'Controllare la batteria servizi',
  ],
  // Pantalla
  'tarea': ['Tarea', 'Task', 'Aufgabe', 'Tâche', 'Attività'],
  'cancelar': ['Cancelar', 'Cancel', 'Abbrechen', 'Annuler', 'Annulla'],
  'anadir': ['Añadir', 'Add', 'Hinzufügen', 'Ajouter', 'Aggiungi'],
  'guardar': ['Guardar', 'Save', 'Speichern', 'Enregistrer', 'Salva'],
  'premium': ['Premium', 'Premium', 'Premium', 'Premium', 'Premium'],
  'banda_check': [
    'Con Premium creas tus propias tareas y editas las de serie.',
    'With Premium you can create your own tasks and edit the default ones.',
    'Mit Premium erstellst du eigene Aufgaben und bearbeitest die vorgegebenen.',
    'Avec Premium, créez vos propres tâches et modifiez celles par défaut.',
    'Con Premium crei le tue attività e modifichi quelle predefinite.',
  ],
  'nueva_salir': [
    'Nueva tarea al salir',
    'New task when leaving',
    'Neue Aufgabe vor der Abfahrt',
    'Nouvelle tâche au départ',
    'Nuova attività alla partenza',
  ],
  'nueva_llegar': [
    'Nueva tarea al llegar',
    'New task on arrival',
    'Neue Aufgabe bei der Ankunft',
    "Nouvelle tâche à l'arrivée",
    "Nuova attività all'arrivo",
  ],
  'editar_tarea': ['Editar tarea', 'Edit task', 'Aufgabe bearbeiten', 'Modifier la tâche', 'Modifica attività'],
  'rest_salir': [
    'Restaurar la lista "Al salir"',
    'Restore the "Leaving" list',
    'Liste „Abfahrt“ wiederherstellen',
    'Restaurer la liste « Au départ »',
    'Ripristina la lista "Alla partenza"',
  ],
  'rest_llegar': [
    'Restaurar la lista "Al llegar"',
    'Restore the "Arriving" list',
    'Liste „Ankunft“ wiederherstellen',
    'Restaurer la liste « À l\'arrivée »',
    'Ripristina la lista "All\'arrivo"',
  ],
  'rest_aviso': [
    'Se borrarán tus cambios y volverá la lista original.',
    'Your changes will be deleted and the original list will return.',
    'Deine Änderungen werden gelöscht und die Originalliste kehrt zurück.',
    "Vos modifications seront supprimées et la liste d'origine reviendra.",
    'Le tue modifiche verranno cancellate e tornerà la lista originale.',
  ],
  'restaurar': ['Restaurar', 'Restore', 'Wiederherstellen', 'Restaurer', 'Ripristina'],
  'borrada': [
    'Tarea borrada: {0}',
    'Task deleted: {0}',
    'Aufgabe gelöscht: {0}',
    'Tâche supprimée : {0}',
    'Attività eliminata: {0}',
  ],
  'deshacer': ['Deshacer', 'Undo', 'Rückgängig', 'Annuler', 'Annulla'],
  'al_salir': ['Al salir', 'Leaving', 'Abfahrt', 'Au départ', 'Alla partenza'],
  'al_llegar': ['Al llegar', 'Arriving', 'Ankunft', "À l'arrivée", "All'arrivo"],
  'todo_listo': ['¡Todo listo!', 'All set!', 'Alles bereit!', 'Tout est prêt !', 'Tutto pronto!'],
  'a_rodar': ['¡A rodar!', "Let's roll!", 'Los geht’s!', 'En route !', 'Si parte!'],
  'llegamos': ['¡Llegamos!', "We're here!", 'Wir sind da!', 'On est arrivés !', 'Siamo arrivati!'],
  'buen_viaje': ['Buen viaje.', 'Have a good trip.', 'Gute Reise.', 'Bon voyage.', 'Buon viaggio.'],
  'disfrutar': [
    'A disfrutar del sitio.',
    'Enjoy the spot.',
    'Viel Spaß am Stellplatz.',
    "Profitez de l'endroit.",
    'Buon soggiorno.',
  ],
  'repasa': [
    'Repasa todo antes de arrancar.',
    'Check everything before you set off.',
    'Alles vor der Abfahrt prüfen.',
    'Vérifiez tout avant de démarrer.',
    'Controlla tutto prima di partire.',
  ],
  'deja_punto': [
    'Deja todo a punto en el sitio.',
    'Get everything ready at the spot.',
    'Alles am Stellplatz vorbereiten.',
    "Préparez tout sur l'emplacement.",
    'Prepara tutto nella piazzola.',
  ],
  'hechas': ['hechas', 'done', 'erledigt', 'faites', 'fatte'],
  'de_nuevo': ['Empezar de nuevo', 'Start over', 'Neu beginnen', 'Recommencer', 'Ricomincia'],
  'editar_borrar': ['Editar o borrar', 'Edit or delete', 'Bearbeiten oder löschen', 'Modifier ou supprimer', 'Modifica o elimina'],
  'editar_texto': ['Editar texto', 'Edit text', 'Text bearbeiten', 'Modifier le texte', 'Modifica testo'],
  'borrar_tarea': ['Borrar tarea', 'Delete task', 'Aufgabe löschen', 'Supprimer la tâche', 'Elimina attività'],
  'titulo': ['Checklist', 'Checklist', 'Checkliste', 'Check-list', 'Checklist'],
  'desmarcar': ['Desmarcar todo', 'Uncheck all', 'Alle abwählen', 'Tout décocher', 'Deseleziona tutto'],
  'rest_lista': [
    'Restaurar lista original',
    'Restore original list',
    'Originalliste wiederherstellen',
    "Restaurer la liste d'origine",
    'Ripristina lista originale',
  ],
  'nueva_tarea': ['Nueva tarea', 'New task', 'Neue Aufgabe', 'Nouvelle tâche', 'Nuova attività'],
  'sin_tareas': [
    'No hay tareas. Pulsa «Nueva tarea» para añadir la primera o restaura la lista original desde el menú.',
    'No tasks. Tap "New task" to add the first one or restore the original list from the menu.',
    'Keine Aufgaben. Tippe auf „Neue Aufgabe“, um die erste hinzuzufügen, oder stelle die Originalliste im Menü wieder her.',
    'Aucune tâche. Appuyez sur « Nouvelle tâche » pour ajouter la première ou restaurez la liste d\'origine depuis le menu.',
    'Nessuna attività. Tocca "Nuova attività" per aggiungere la prima o ripristina la lista originale dal menu.',
  ],
  'ayuda': [
    'Toca una tarea para marcarla. Con los tres puntos puedes editarla o borrarla (también deslizándola hacia la izquierda). Tus cambios se guardan solos.',
    'Tap a task to check it. With the three dots you can edit or delete it (or swipe it to the left). Your changes are saved automatically.',
    'Tippe auf eine Aufgabe, um sie abzuhaken. Über die drei Punkte kannst du sie bearbeiten oder löschen (oder nach links wischen). Deine Änderungen werden automatisch gespeichert.',
    'Touchez une tâche pour la cocher. Avec les trois points, vous pouvez la modifier ou la supprimer (ou la glisser vers la gauche). Vos modifications sont enregistrées automatiquement.',
    'Tocca un\'attività per spuntarla. Con i tre puntini puoi modificarla o eliminarla (o scorrerla verso sinistra). Le tue modifiche si salvano da sole.',
  ],
};

class _Tarea {
  _Tarea(this.texto, {this.hecha = false, this.clave});

  String texto;
  bool hecha;

  /// Si no es null, es una tarea de serie y su texto se traduce.
  final String? clave;

  String get etiqueta => clave != null ? tr(_tx, clave!) : texto;
}

// Claves de las tareas que vienen de serie, en orden.
const List<String> _salirInicial = [
  's1', 's2', 's3', 's4', 's5', 's6', 's7', 's8', 's9', 's10', 's11', 's12',
];

const List<String> _llegarInicial = [
  'l1', 'l2', 'l3', 'l4', 'l5', 'l6', 'l7', 'l8', 'l9',
];

/// Textos en español de las tareas de serie de versiones anteriores
/// (se guardaron con su texto): se reconocen para poder traducirlas.
const Map<String, String> _claveDeSerie = {
  'Cerrar claraboyas y ventanas': 's1',
  'Cerrar la llave del gas': 's2',
  'Nevera en modo 12 V (si es trivalente)': 's3',
  'Bombonas bien sujetas': 's4',
  'Moto o bicicletas sujetas (si se llevan)': 's5',
  'Cuñas y calzos recogidos': 's6',
  'Cable de 230 V desconectado y recogido': 's7',
  'Toldo, mesa y sillas recogidos': 's8',
  'Escalón recogido': 's9',
  'Armarios, cajones y nevera cerrados': 's10',
  'Objetos sueltos guardados': 's11',
  'Bomba de agua y calefacción apagadas': 's12',
  'Freno de mano puesto y marcha metida': 'l1',
  'Calzar y nivelar (usa el inclinómetro)': 'l2',
  'Conectar el cable de 230 V (si hay toma)': 'l3',
  'Abrir la llave del gas': 'l4',
  'Nevera: pasar de 12 V a gas o 230 V': 'l5',
  'Abrir claraboyas para ventilar': 'l6',
  'Comprobar el agua limpia y conectar la bomba': 'l7',
  'Sacar el escalón': 'l8',
  'Revisar la batería de servicio': 'l9',
};

/// Icono de cada tarea de serie.
const Map<String, IconData> _iconoSerie = {
  's1': Icons.window,
  's2': Icons.local_fire_department,
  's3': Icons.kitchen,
  's4': Icons.local_fire_department,
  's5': Icons.two_wheeler,
  's6': Icons.straighten,
  's7': Icons.power,
  's8': Icons.deck,
  's9': Icons.stairs,
  's10': Icons.inventory_2,
  's11': Icons.inventory_2,
  's12': Icons.water_drop,
  'l1': Icons.local_parking,
  'l2': Icons.straighten,
  'l3': Icons.power,
  'l4': Icons.local_fire_department,
  'l5': Icons.kitchen,
  'l6': Icons.window,
  'l7': Icons.water_drop,
  'l8': Icons.stairs,
  'l9': Icons.battery_charging_full,
};

List<_Tarea> _porDefecto(List<String> claves) => [
      for (final k in claves) _Tarea(tr(_tx, k), clave: k),
    ];

/// Icono de una tarea escrita por el usuario, según las palabras que contiene
/// (en los cinco idiomas).
IconData _iconoPara(_Tarea tarea) {
  final serie = tarea.clave;

  if (serie != null && _iconoSerie.containsKey(serie)) {
    return _iconoSerie[serie]!;
  }

  final t = tarea.texto.toLowerCase();

  bool tiene(List<String> palabras) => palabras.any(t.contains);

  if (tiene(['armario', 'cajon', 'cajón', 'objeto', 'cupboard', 'drawer',
    'schrank', 'schublade', 'placard', 'tiroir', 'armadi', 'cassett'])) {
    return Icons.inventory_2;
  }
  if (tiene(['nevera', 'frigor', 'fridge', 'kühlschrank', 'réfrigér',
    'frigo'])) {
    return Icons.kitchen;
  }
  if (tiene(['gas', 'gaz', 'bombona', 'bottle', 'flasche', 'bouteille',
    'bombole'])) {
    return Icons.local_fire_department;
  }
  if (tiene(['claraboya', 'ventana', 'ventil', 'window', 'vent', 'fenster',
    'luke', 'fenêtre', 'lanterneau', 'finestr', 'oblò'])) {
    return Icons.window;
  }
  if (tiene(['moto', 'bici', 'bike', 'cycle', 'fahrrad', 'vélo'])) {
    return Icons.two_wheeler;
  }
  if (tiene(['cuña', 'calz', 'nivel', 'level', 'chock', 'keil', 'ausricht',
    'caler', 'cale', 'livell'])) {
    return Icons.straighten;
  }
  if (tiene(['230', 'cable', 'enchuf', 'corriente', 'plug', 'kabel', 'câble',
    'cavo', 'strom', 'prise', 'presa'])) {
    return Icons.power;
  }
  if (tiene(['toldo', 'mesa', 'silla', 'awning', 'table', 'chair', 'markise',
    'tisch', 'stuhl', 'stühle', 'store', 'chaise', 'tavolo', 'sedie'])) {
    return Icons.deck;
  }
  if (tiene(['escal', 'step', 'stufe', 'marchepied', 'gradino'])) {
    return Icons.stairs;
  }
  if (tiene(['agua', 'bomba', 'grifo', 'water', 'pump', 'wasser', 'pumpe',
    'eau', 'pompe', 'acqua', 'pompa'])) {
    return Icons.water_drop;
  }
  if (tiene(['calefac', 'heat', 'heiz', 'chauff', 'riscald'])) {
    return Icons.whatshot;
  }
  if (tiene(['freno', 'marcha', 'brake', 'bremse', 'frein', 'freno'])) {
    return Icons.local_parking;
  }
  if (tiene(['bater', 'solar', 'batter', 'akku', 'batterie', 'solaire',
    'solare'])) {
    return Icons.battery_charging_full;
  }
  if (tiene(['llave', 'cerrar', 'puerta', 'key', 'lock', 'door', 'schlüssel',
    'tür', 'clé', 'porte', 'chiave', 'porta'])) {
    return Icons.lock;
  }

  return Icons.task_alt;
}

class ChecklistPage extends StatefulWidget {
  const ChecklistPage({super.key});

  @override
  State<ChecklistPage> createState() => _ChecklistPageState();
}

class _ChecklistPageState extends State<ChecklistPage> {
  static const String _kKey = 'checklist_v1';

  bool _salir = true;

  List<_Tarea> _listaSalir = _porDefecto(_salirInicial);
  List<_Tarea> _listaLlegar = _porDefecto(_llegarInicial);

  List<_Tarea> get _lista => _salir ? _listaSalir : _listaLlegar;

  void _alCambiarPremium() {
    if (mounted) setState(() {});
  }

  @override
  void initState() {
    super.initState();
    PremiumService.instance.addListener(_alCambiarPremium);
    _cargar();
  }

  @override
  void dispose() {
    PremiumService.instance.removeListener(_alCambiarPremium);
    super.dispose();
  }

  // ------------------------------------------------------
  // Guardado y carga
  // ------------------------------------------------------

  Future<void> _cargar() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_kKey);
      if (raw == null) return;

      final m = jsonDecode(raw);
      if (m is! Map) return;

      List<_Tarea>? leer(dynamic l) {
        if (l is! List) return null;

        final out = <_Tarea>[];

        for (final e in l) {
          if (e is Map && e['t'] is String) {
            final texto = e['t'] as String;
            final k = e['k'];

            out.add(
              _Tarea(
                texto,
                hecha: e['d'] == true,
                clave: k is String ? k : _claveDeSerie[texto],
              ),
            );
          }
        }

        return out;
      }

      final s = leer(m['salir']);
      final l = leer(m['llegar']);

      if (!mounted) return;

      setState(() {
        if (s != null) _listaSalir = s;
        if (l != null) _listaLlegar = l;
      });
    } catch (_) {
      // Si algo falla se quedan las listas de serie.
    }
  }

  Future<void> _guardar() async {
    try {
      final prefs = await SharedPreferences.getInstance();

      List<Map<String, dynamic>> aJson(List<_Tarea> l) => [
            for (final t in l)
              {
                't': t.texto,
                'd': t.hecha,
                if (t.clave != null) 'k': t.clave,
              },
          ];

      await prefs.setString(
        _kKey,
        jsonEncode({
          'salir': aJson(_listaSalir),
          'llegar': aJson(_listaLlegar),
        }),
      );
    } catch (_) {}
  }

  void _cambiar(VoidCallback fn) {
    setState(fn);
    _guardar();
  }

  // ------------------------------------------------------
  // Acciones
  // ------------------------------------------------------

  /// Pide un texto en un cuadro de diálogo. Devuelve null si se cancela.
  Future<String?> _pedirTexto({
    required String titulo,
    required String boton,
    String inicial = '',
  }) async {
    final c = TextEditingController(text: inicial);

    final r = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: _kCard,
        title: Text(titulo),
        content: TextField(
          controller: c,
          autofocus: true,
          textCapitalization: TextCapitalization.sentences,
          textInputAction: TextInputAction.done,
          onSubmitted: (v) => Navigator.pop(ctx, v.trim()),
          decoration: InputDecoration(labelText: tr(_tx, 'tarea')),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(tr(_tx, 'cancelar')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, c.text.trim()),
            child: Text(boton),
          ),
        ],
      ),
    );

    if (r == null || r.isEmpty) return null;

    return r;
  }

  Future<void> _nuevaTarea() async {
    // Función Premium: si no lo es, se abre la pantalla Premium.
    if (!await requirePremium(context)) return;
    if (!mounted) return;

    final texto = await _pedirTexto(
      titulo: _salir ? tr(_tx, 'nueva_salir') : tr(_tx, 'nueva_llegar'),
      boton: tr(_tx, 'anadir'),
    );

    if (texto == null) return;

    _cambiar(() => _lista.add(_Tarea(texto)));
  }

  Future<void> _editar(int i) async {
    // Función Premium: si no lo es, se abre la pantalla Premium.
    if (!await requirePremium(context)) return;
    if (!mounted) return;

    final lista = _lista;
    if (i >= lista.length) return;

    final texto = await _pedirTexto(
      titulo: tr(_tx, 'editar_tarea'),
      boton: tr(_tx, 'guardar'),
      inicial: lista[i].etiqueta,
    );

    if (texto == null || i >= lista.length) return;

    // Al editarla, la tarea pasa a ser del usuario (ya no se traduce).
    final editada = _Tarea(texto, hecha: lista[i].hecha);

    _cambiar(() => lista[i] = editada);
  }

  void _alternar(int i, bool? valor) {
    final lista = _lista;
    if (i >= lista.length) return;

    final nuevo = valor ?? !lista[i].hecha;

    _cambiar(() => lista[i].hecha = nuevo);

    // Pequeña vibración al marcar; más marcada al completar la lista.
    if (nuevo && lista.every((t) => t.hecha)) {
      HapticFeedback.mediumImpact();
    } else {
      HapticFeedback.selectionClick();
    }
  }

  void _desmarcarTodo() {
    _cambiar(() {
      for (final t in _lista) {
        t.hecha = false;
      }
    });
  }

  Future<void> _restaurar() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: _kCard,
        title: Text(
          _salir ? tr(_tx, 'rest_salir') : tr(_tx, 'rest_llegar'),
        ),
        content: Text(tr(_tx, 'rest_aviso')),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(tr(_tx, 'cancelar')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(tr(_tx, 'restaurar')),
          ),
        ],
      ),
    );

    if (ok != true) return;

    _cambiar(() {
      if (_salir) {
        _listaSalir = _porDefecto(_salirInicial);
      } else {
        _listaLlegar = _porDefecto(_llegarInicial);
      }
    });
  }

  void _borrar(int i) {
    final lista = _lista;
    if (i >= lista.length) return;

    final tarea = lista[i];

    _cambiar(() => lista.removeAt(i));

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(tr(_tx, 'borrada', [tarea.etiqueta])),
          action: SnackBarAction(
            label: tr(_tx, 'deshacer'),
            onPressed: () {
              _cambiar(
                () => lista.insert(math.min(i, lista.length), tarea),
              );
            },
          ),
        ),
      );
  }

  // ------------------------------------------------------
  // Piezas de la pantalla
  // ------------------------------------------------------

  /// Botón de cada lista (Al salir / Al llegar) con las tareas pendientes.
  Widget _pestana({
    required bool salir,
    required IconData icono,
    required String texto,
  }) {
    final seleccionada = _salir == salir;
    final lista = salir ? _listaSalir : _listaLlegar;
    final pendientes = lista.where((t) => !t.hecha).length;

    final a = salir ? _kAmbar : _kVerde;
    final b = salir ? _kNaranja : _kAzul;

    final colorTexto = seleccionada ? _kOscuro : Colors.white70;

    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _salir = salir),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 250),
          padding: const EdgeInsets.symmetric(vertical: 13),
          decoration: BoxDecoration(
            gradient: seleccionada ? LinearGradient(colors: [a, b]) : null,
            color: seleccionada ? null : _kCard,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: seleccionada ? Colors.transparent : Colors.white12,
            ),
            boxShadow: seleccionada
                ? [
                    BoxShadow(
                      color: a.withValues(alpha: 0.35),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ]
                : null,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icono, size: 20, color: colorTexto),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  texto,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    color: colorTexto,
                  ),
                ),
              ),
              if (pendientes > 0) ...[
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 7,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: seleccionada
                        ? _kOscuro.withValues(alpha: 0.25)
                        : Colors.white12,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    '$pendientes',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: colorTexto,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  /// Cabecera con el anillo de progreso.
  Widget _cabecera({
    required int hechas,
    required int total,
    required Color acento,
    required Color acento2,
  }) {
    final tt = Theme.of(context).textTheme;
    final completa = total > 0 && hechas == total;

    final colorA = completa ? _kVerde : acento;
    final colorB = completa ? _kAzul : acento2;

    final titulo = completa
        ? tr(_tx, 'todo_listo')
        : (_salir ? tr(_tx, 'a_rodar') : tr(_tx, 'llegamos'));

    final subtitulo = completa
        ? (_salir ? tr(_tx, 'buen_viaje') : tr(_tx, 'disfrutar'))
        : (_salir ? tr(_tx, 'repasa') : tr(_tx, 'deja_punto'));

    return AnimatedContainer(
      duration: const Duration(milliseconds: 400),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            colorA.withValues(alpha: 0.38),
            colorB.withValues(alpha: 0.12),
          ],
        ),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: colorA.withValues(alpha: 0.55)),
      ),
      child: Column(
        children: [
          Row(
            children: [
              SizedBox(
                width: 88,
                height: 88,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    SizedBox.expand(
                      child: TweenAnimationBuilder<double>(
                        tween: Tween<double>(
                          begin: 0,
                          end: total > 0 ? hechas / total : 0,
                        ),
                        duration: const Duration(milliseconds: 500),
                        curve: Curves.easeOutCubic,
                        builder: (context, v, _) => CircularProgressIndicator(
                          value: v,
                          strokeWidth: 9,
                          strokeCap: StrokeCap.round,
                          backgroundColor: Colors.white12,
                          color: colorA,
                        ),
                      ),
                    ),
                    Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          '$hechas/$total',
                          style: tt.titleLarge?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        Text(
                          tr(_tx, 'hechas'),
                          style: tt.labelSmall?.copyWith(
                            color: Colors.white70,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      titulo,
                      style: tt.headlineSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(subtitulo, style: tt.bodyMedium),
                  ],
                ),
              ),
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 350),
                transitionBuilder: (child, anim) =>
                    ScaleTransition(scale: anim, child: child),
                child: Icon(
                  completa
                      ? Icons.celebration
                      : (_salir ? Icons.directions_car : Icons.holiday_village),
                  key: ValueKey('$completa$_salir'),
                  size: 44,
                  color: colorA,
                ),
              ),
            ],
          ),
          if (hechas > 0) ...[
            const SizedBox(height: 10),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                onPressed: _desmarcarTodo,
                icon: const Icon(Icons.refresh, size: 18),
                label: Text(tr(_tx, 'de_nuevo')),
                style: TextButton.styleFrom(foregroundColor: Colors.white),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _casilla(bool hecha, Color acento) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      width: 28,
      height: 28,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: hecha ? acento : Colors.transparent,
        border: Border.all(
          color: hecha ? acento : Colors.white38,
          width: 2,
        ),
      ),
      child: hecha
          ? const Icon(Icons.check, size: 18, color: _kOscuro)
          : null,
    );
  }

  Widget _tarea(int i, List<_Tarea> lista, Color acento) {
    final tt = Theme.of(context).textTheme;
    final t = lista[i];

    return Dismissible(
      key: ObjectKey(t),
      direction: DismissDirection.endToStart,
      background: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.only(right: 22),
        alignment: Alignment.centerRight,
        decoration: BoxDecoration(
          color: Colors.red.shade700,
          borderRadius: BorderRadius.circular(18),
        ),
        child: const Icon(Icons.delete, color: Colors.white),
      ),
      onDismissed: (_) => _borrar(i),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        margin: const EdgeInsets.only(bottom: 10),
        decoration: BoxDecoration(
          color: t.hecha ? acento.withValues(alpha: 0.10) : _kCard,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: t.hecha ? acento.withValues(alpha: 0.5) : Colors.white10,
          ),
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(18),
            onTap: () => _alternar(i, !t.hecha),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 10, 2, 10),
              child: Row(
                children: [
                  _casilla(t.hecha, acento),
                  const SizedBox(width: 12),
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: acento.withValues(alpha: t.hecha ? 0.08 : 0.16),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      _iconoPara(t),
                      size: 22,
                      color: acento.withValues(alpha: t.hecha ? 0.5 : 1),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      t.etiqueta,
                      style: tt.bodyLarge?.copyWith(
                        fontWeight: FontWeight.w600,
                        decoration:
                            t.hecha ? TextDecoration.lineThrough : null,
                        color: t.hecha ? Colors.white38 : null,
                      ),
                    ),
                  ),
                  PopupMenuButton<String>(
                    tooltip: tr(_tx, 'editar_borrar'),
                    icon: const Icon(Icons.more_vert, color: Colors.white54),
                    onSelected: (v) {
                      if (v == 'editar') _editar(i);
                      if (v == 'borrar') _borrar(i);
                    },
                    itemBuilder: (_) => [
                      PopupMenuItem(
                        value: 'editar',
                        child: Text(tr(_tx, 'editar_texto')),
                      ),
                      PopupMenuItem(
                        value: 'borrar',
                        child: Text(tr(_tx, 'borrar_tarea')),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// Banda que anuncia las tareas propias como función Premium.
  Widget _bandaPremium() {
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.fromLTRB(12, 10, 10, 10),
      decoration: BoxDecoration(
        color: _kAmbar.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _kAmbar.withValues(alpha: 0.5)),
      ),
      child: Row(
        children: [
          const Icon(Icons.lock_outline, color: _kAmbar),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              tr(_tx, 'banda_check'),
              style: Theme.of(context)
                  .textTheme
                  .bodySmall
                  ?.copyWith(fontWeight: FontWeight.w600),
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
  }

  // ------------------------------------------------------
  // Pantalla
  // ------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final premium = PremiumService.instance.isPremium;

    final lista = _lista;
    final total = lista.length;
    final hechas = lista.where((t) => t.hecha).length;

    final acento = _salir ? _kAmbar : _kVerde;
    final acento2 = _salir ? _kNaranja : _kAzul;

    return Scaffold(
      appBar: AppBar(
        backgroundColor: _kCard,
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: acento.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(Icons.fact_check, color: acento, size: 24),
            ),
            const SizedBox(width: 12),
            Text(
              tr(_tx, 'titulo'),
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
          ],
        ),
        actions: [
          const IdiomaButton(),
          PopupMenuButton<String>(
            onSelected: (v) {
              if (v == 'desmarcar') _desmarcarTodo();
              if (v == 'restaurar') _restaurar();
            },
            itemBuilder: (_) => [
              PopupMenuItem(
                value: 'desmarcar',
                child: Text(tr(_tx, 'desmarcar')),
              ),
              PopupMenuItem(
                value: 'restaurar',
                child: Text(tr(_tx, 'rest_lista')),
              ),
            ],
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _nuevaTarea,
        backgroundColor: acento,
        foregroundColor: _kOscuro,
        icon: Icon(premium ? Icons.add : Icons.lock_outline),
        label: Text(
          tr(_tx, 'nueva_tarea'),
          style: const TextStyle(fontWeight: FontWeight.w800),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
        children: [
          Row(
            children: [
              _pestana(
                salir: true,
                icono: Icons.directions_car,
                texto: tr(_tx, 'al_salir'),
              ),
              const SizedBox(width: 10),
              _pestana(
                salir: false,
                icono: Icons.local_parking,
                texto: tr(_tx, 'al_llegar'),
              ),
            ],
          ),

          const SizedBox(height: 16),

          _cabecera(
            hechas: hechas,
            total: total,
            acento: acento,
            acento2: acento2,
          ),

          const SizedBox(height: 16),

          if (!premium) _bandaPremium(),

          if (lista.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 24),
              child: Text(
                tr(_tx, 'sin_tareas'),
                style: tt.bodyMedium,
                textAlign: TextAlign.center,
              ),
            ),

          for (var i = 0; i < lista.length; i++) _tarea(i, lista, acento),

          const SizedBox(height: 4),

          Text(
            tr(_tx, 'ayuda'),
            style: tt.bodySmall,
          ),
        ],
      ),
    );
  }
}
