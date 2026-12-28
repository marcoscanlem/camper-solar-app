import 'dart:convert';
import 'package:flutter/material.dart';
import 'idiomas.dart';

const Color _card = Color(0xFF1E293B);

const Textos _tx = {
  'aceite': ['Cambio de aceite', 'Oil change', 'Ölwechsel', 'Vidange', 'Cambio olio'],
  'itv': ['ITV', 'Roadworthiness test', 'Hauptuntersuchung', 'Contrôle technique', 'Revisione'],
  'seguro': ['Seguro', 'Insurance', 'Versicherung', 'Assurance', 'Assicurazione'],
  'gas': ['Revisión de gas', 'Gas check', 'Gasprüfung', 'Contrôle du gaz', 'Controllo gas'],
  'estanq': ['Estanqueidad', 'Damp check', 'Dichtigkeitsprüfung', "Contrôle d'étanchéité", 'Controllo infiltrazioni'],
  'presion': ['Presión de neumáticos', 'Tyre pressure', 'Reifendruck', 'Pression des pneus', 'Pressione pneumatici'],
  'nueva': ['Nueva tarea', 'New task', 'Neue Aufgabe', 'Nouvelle tâche', 'Nuova attività'],
  'nombre': ['Nombre', 'Name', 'Name', 'Nom', 'Nome'],
  'ckm': ['Cada (km)', 'Every (km)', 'Alle (km)', 'Tous les (km)', 'Ogni (km)'],
  'cm': ['Cada (meses)', 'Every (months)', 'Alle (Monate)', 'Tous les (mois)', 'Ogni (mesi)'],
  'ukm': ['Km la última vez', 'Km last time', 'Km beim letzten Mal', 'Km la dernière fois', "Km l'ultima volta"],
  'uf': ['Última vez', 'Last done', 'Zuletzt', 'Dernière fois', 'Ultima volta'],
  'pf': ['Vence el (si lo sabes)', 'Due on (if known)', 'Fällig am (falls bekannt)', 'Échéance (si connue)', 'Scade il (se noto)'],
  'fecha': ['Fecha', 'Date', 'Datum', 'Date', 'Data'],
  'km': ['Km', 'Km', 'Km', 'Km', 'Km'],
  'coste': ['Coste (€)', 'Cost (€)', 'Kosten (€)', 'Coût (€)', 'Costo (€)'],
  'guardar': ['Guardar', 'Save', 'Speichern', 'Enregistrer', 'Salva'],
  'borrar': ['Borrar', 'Delete', 'Löschen', 'Supprimer', 'Elimina'],
  'hecho': ['Hecho', 'Done', 'Erledigt', 'Fait', 'Fatto'],
  'actual': ['Km actuales: {0}', 'Current km: {0}', 'Aktuelle km: {0}', 'Km actuels : {0}', 'Km attuali: {0}'],
  'prox': ['Próximo: {0}', 'Next: {0}', 'Nächster: {0}', 'Prochain : {0}', 'Prossimo: {0}'],
  'dias': ['quedan {0} días', '{0} days left', 'noch {0} Tage', 'reste {0} jours', 'mancano {0} giorni'],
  'fkm': ['faltan {0} km', '{0} km left', 'noch {0} km', 'reste {0} km', 'mancano {0} km'],
  'vencido': ['Vencido', 'Overdue', 'Überfällig', 'En retard', 'Scaduto'],
  'sin': ['Toca para poner los datos', 'Tap to add details', 'Tippen, um Daten einzugeben', 'Touchez pour saisir', 'Tocca per inserire i dati'],
  'vacio': ['Todavía no hay nada en el historial.', 'No history yet.', 'Noch kein Verlauf.', 'Aucun historique.', 'Nessuno storico.'],
};

const Map<String, List<int>> _intervalos = {
  // clave: [km, meses]
  'aceite': [15000, 12],
  'itv': [0, 12],
  'seguro': [0, 12],
  'gas': [0, 12],
  'estanq': [0, 12],
  'presion': [0, 1],
};

List<Map<String, dynamic>> _leer(String? s) => s == null
    ? []
    : [for (final e in jsonDecode(s) as List) Map<String, dynamic>.from(e as Map)];

List<Map<String, dynamic>> _tareas(Map<String, String> v) {
  if (v['tareas'] != null) return _leer(v['tareas']);
  final tipo = v['tipo'];
  final dos = tipo == 'moto' || tipo == 'scooter';
  return [
    for (final e in _intervalos.entries)
      if (tipo == 'autocaravana' || (e.key != 'gas' && e.key != 'estanq'))
        {
          'k': e.key,
          'km': dos && e.key == 'aceite' ? 4000 : e.value[0],
          'm': dos && e.key == 'itv' ? 24 : e.value[1],
        }
  ];
}

int? _num(String? s) => int.tryParse((s ?? '').replaceAll(RegExp(r'[^0-9]'), ''));
String _f(DateTime d) => '${d.day}/${d.month}/${d.year}';
DateTime? _d(Object? s) => DateTime.tryParse('${s ?? ''}');
String _iso(DateTime d) => d.toIso8601String().substring(0, 10);
String _titulo(Map t) => t['k'] != null ? tr(_tx, t['k'] as String) : '${t['n'] ?? ''}';

/// Formulario común. Devuelve 'ok', 'borrar' o null.
Future<String?> _form(BuildContext context, String titulo,
    Map<String, TextEditingController> campos, Map<String, DateTime?> fechas,
    {bool borrable = false}) {
  return showDialog<String>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, set) => AlertDialog(
        backgroundColor: _card,
        title: Text(titulo),
        content: SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            for (final c in campos.entries)
              TextField(
                controller: c.value,
                keyboardType: c.key == 'nombre' ? TextInputType.text : TextInputType.number,
                decoration: InputDecoration(labelText: tr(_tx, c.key)),
              ),
            for (final k in fechas.keys.toList())
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(tr(_tx, k)),
                subtitle: Text(fechas[k] == null ? '—' : _f(fechas[k]!)),
                trailing: const Icon(Icons.calendar_today),
                onTap: () async {
                  final d = await showDatePicker(
                    context: ctx,
                    initialDate: fechas[k] ?? DateTime.now(),
                    firstDate: DateTime(1990),
                    lastDate: DateTime(2100),
                  );
                  if (d != null) set(() => fechas[k] = d);
                },
              ),
          ]),
        ),
        actions: [
          if (borrable)
            TextButton(onPressed: () => Navigator.pop(ctx, 'borrar'), child: Text(tr(_tx, 'borrar'))),
          FilledButton(onPressed: () => Navigator.pop(ctx, 'ok'), child: Text(tr(_tx, 'guardar'))),
        ],
      ),
    ),
  );
}

class Mantenimiento extends StatelessWidget {
  const Mantenimiento({super.key, required this.v, required this.historial, required this.onCambio});

  final Map<String, String> v;
  final bool historial;
  final VoidCallback onCambio;

  void _poner(String clave, List<Map<String, dynamic>> l) {
    v[clave] = jsonEncode(l);
    onCambio();
  }

  Future<void> _editar(BuildContext context, int? i) async {
    final l = _tareas(v);
    final t = i == null ? <String, dynamic>{} : l[i];
    TextEditingController c(Object? x) => TextEditingController(text: x == null || x == 0 ? '' : '$x');
    final campos = {
      if (t['k'] == null) 'nombre': c(t['n']),
      'ckm': c(t['km']),
      'cm': c(t['m']),
      'ukm': c(t['uk']),
    };
    final fechas = <String, DateTime?>{'uf': _d(t['uf']), 'pf': _d(t['pf'])};
    final r = await _form(context, i == null ? tr(_tx, 'nueva') : _titulo(t), campos, fechas,
        borrable: i != null);
    if (r == null) return;
    if (r == 'borrar') {
      l.removeAt(i!);
    } else {
      if (t['k'] == null) {
        t['n'] = campos['nombre']!.text.trim();
        if ((t['n'] as String).isEmpty) return;
      }
      t['km'] = _num(campos['ckm']!.text) ?? 0;
      t['m'] = _num(campos['cm']!.text) ?? 0;
      t['uk'] = _num(campos['ukm']!.text);
      t['uf'] = fechas['uf'] == null ? null : _iso(fechas['uf']!);
      t['pf'] = fechas['pf'] == null ? null : _iso(fechas['pf']!);
      if (i == null) l.add(t);
    }
    _poner('tareas', l);
  }

  Future<void> _hecho(BuildContext context, int i) async {
    final l = _tareas(v);
    final km = TextEditingController(text: v['km'] ?? '');
    final coste = TextEditingController();
    final fechas = <String, DateTime?>{'fecha': DateTime.now()};
    final r = await _form(context, _titulo(l[i]), {'km': km, 'coste': coste}, fechas);
    if (r != 'ok') return;
    final f = _iso(fechas['fecha']!);
    final n = _num(km.text);
    l[i]['uf'] = f;
    l[i]['pf'] = null;
    if (n != null) {
      l[i]['uk'] = n;
      if (n > (_num(v['km']) ?? 0)) v['km'] = '$n';
    }
    final h = _leer(v['historial'])
      ..add({'t': _titulo(l[i]), 'f': f, 'km': n, 'c': coste.text.trim()});
    h.sort((a, b) => '${b['f']}'.compareTo('${a['f']}'));
    v['historial'] = jsonEncode(h);
    _poner('tareas', l);
  }

  Future<void> _km(BuildContext context) async {
    final km = TextEditingController(text: v['km'] ?? '');
    if (await _form(context, tr(_tx, 'km'), {'km': km}, {}) != 'ok') return;
    v['km'] = km.text.trim();
    onCambio();
  }

  Widget _tarea(BuildContext context, int i, Map<String, dynamic> t) {
    final hoy = DateTime.now();
    final uf = _d(t['uf']);
    final meses = (t['m'] ?? 0) as int;
    final fecha = _d(t['pf']) ??
        (uf != null && meses > 0 ? DateTime(uf.year, uf.month + meses, uf.day) : null);
    final cada = (t['km'] ?? 0) as int;
    final uk = t['uk'] as int?;
    final proxKm = uk != null && cada > 0 ? uk + cada : null;
    final dias = fecha == null
        ? null
        : DateTime.utc(fecha.year, fecha.month, fecha.day)
            .difference(DateTime.utc(hoy.year, hoy.month, hoy.day))
            .inDays;
    final actual = _num(v['km']);
    final faltan = proxKm != null && actual != null ? proxKm - actual : null;

    var color = Colors.white38;
    if (dias != null || faltan != null) color = const Color(0xFF4ADE80);
    if ((dias != null && dias <= (meses == 1 ? 5 : 30)) || (faltan != null && faltan <= 1000)) {
      color = const Color(0xFFFBBF24);
    }
    final vencido = (dias != null && dias < 0) || (faltan != null && faltan < 0);
    if (vencido) color = const Color(0xFFF87171);

    final lineas = [
      if (vencido) tr(_tx, 'vencido'),
      if (fecha != null || proxKm != null)
        tr(_tx, 'prox', [
          [if (proxKm != null) '$proxKm km', if (fecha != null) _f(fecha)].join(' · ')
        ]),
      if (dias != null && dias >= 0) tr(_tx, 'dias', [dias]),
      if (faltan != null && faltan >= 0) tr(_tx, 'fkm', [faltan]),
      if (t['k'] == 'presion' && ((v['pdel'] ?? '') + (v['pdet'] ?? '')).isNotEmpty)
        '${v['pdel'] ?? '—'} / ${v['pdet'] ?? '—'} bar',
    ];

    return Card(
      color: _card,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: color),
      ),
      child: ListTile(
        title: Text(_titulo(t), style: const TextStyle(fontWeight: FontWeight.bold)),
        subtitle: Text(lineas.isEmpty ? tr(_tx, 'sin') : lineas.join('\n')),
        trailing: TextButton(onPressed: () => _hecho(context, i), child: Text(tr(_tx, 'hecho'))),
        onTap: () => _editar(context, i),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (historial) {
      final h = _leer(v['historial']);
      if (h.isEmpty) return Text(tr(_tx, 'vacio'), textAlign: TextAlign.center);
      return Column(children: [
        for (int i = 0; i < h.length; i++)
          Card(
            color: _card,
            child: ListTile(
              title: Text('${h[i]['t']}'),
              subtitle: Text([
                if (_d(h[i]['f']) != null) _f(_d(h[i]['f'])!),
                if (h[i]['km'] != null) '${h[i]['km']} km',
                if ('${h[i]['c']}'.isNotEmpty) '${h[i]['c']} €',
              ].join(' · ')),
              trailing: IconButton(
                icon: const Icon(Icons.delete_outline),
                onPressed: () => _poner('historial', h..removeAt(i)),
              ),
            ),
          ),
      ]);
    }
    final l = _tareas(v);
    return Column(children: [
      OutlinedButton.icon(
        onPressed: () => _km(context),
        icon: const Icon(Icons.speed),
        label: Text(tr(_tx, 'actual', [(v['km'] ?? '').isEmpty ? '—' : v['km']!])),
      ),
      for (int i = 0; i < l.length; i++) _tarea(context, i, l[i]),
      TextButton.icon(
        onPressed: () => _editar(context, null),
        icon: const Icon(Icons.add),
        label: Text(tr(_tx, 'nueva')),
      ),
    ]);
  }
}
