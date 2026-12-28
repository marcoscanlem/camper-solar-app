import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'cabecera.dart';
import 'idiomas.dart';
import 'mantenimiento.dart';
import 'premium.dart';

const Color _card = Color(0xFF1E293B);
const Color _amber = Color(0xFFFBBF24);
const int _gratis = 1; // vehículos en la versión gratis

const Map<String, List<String>> _tx = {
  'mant': ['Revisiones', 'Service', 'Wartung', 'Entretien', 'Scadenze'],
  'ficha': ['Ficha', 'Details', 'Daten', 'Fiche', 'Scheda'],
  'hist': ['Historial', 'History', 'Verlauf', 'Historique', 'Storico'],
  'titulo': ['Mi vehículo', 'My vehicle', 'Mein Fahrzeug', 'Mon véhicule', 'Il mio veicolo'],
  'anadir': ['Añadir vehículo', 'Add vehicle', 'Fahrzeug hinzufügen', 'Ajouter un véhicule', 'Aggiungi veicolo'],
  'editar': ['Editar ficha', 'Edit details', 'Daten bearbeiten', 'Modifier la fiche', 'Modifica scheda'],
  'vacio': ['Añade tu primer vehículo.', 'Add your first vehicle.', 'Füge dein erstes Fahrzeug hinzu.', 'Ajoutez votre premier véhicule.', 'Aggiungi il tuo primo veicolo.'],
  'guardar': ['Guardar', 'Save', 'Speichern', 'Enregistrer', 'Salva'],
  'borrar': ['Borrar vehículo', 'Delete vehicle', 'Fahrzeug löschen', 'Supprimer le véhicule', 'Elimina veicolo'],
  'seguro_borrar': ['¿Borrar este vehículo?', 'Delete this vehicle?', 'Dieses Fahrzeug löschen?', 'Supprimer ce véhicule ?', 'Eliminare questo veicolo?'],
  'cancelar': ['Cancelar', 'Cancel', 'Abbrechen', 'Annuler', 'Annulla'],
  'autocaravana': ['Autocaravana', 'Motorhome', 'Wohnmobil', 'Camping-car', 'Camper'],
  'coche': ['Coche', 'Car', 'Auto', 'Voiture', 'Auto'],
  'moto': ['Moto', 'Motorbike', 'Motorrad', 'Moto', 'Moto'],
  'scooter': ['Scooter', 'Scooter', 'Roller', 'Scooter', 'Scooter'],
  'nombre': ['Nombre', 'Name', 'Name', 'Nom', 'Nome'],
  'marca': ['Marca', 'Make', 'Marke', 'Marque', 'Marca'],
  'modelo': ['Modelo', 'Model', 'Modell', 'Modèle', 'Modello'],
  'motor': ['Motorización', 'Engine', 'Motorisierung', 'Motorisation', 'Motorizzazione'],
  'matricula': ['Matrícula', 'Number plate', 'Kennzeichen', 'Immatriculation', 'Targa'],
  'km': ['Km actuales', 'Current km', 'Aktueller km-Stand', 'Km actuels', 'Km attuali'],
  'rueda': ['Medida neumáticos', 'Tyre size', 'Reifengröße', 'Dimension des pneus', 'Misura pneumatici'],
  'pdel': ['Presión delante (bar)', 'Front pressure (bar)', 'Druck vorne (bar)', 'Pression avant (bar)', 'Pressione anteriore (bar)'],
  'pdet': ['Presión detrás (bar)', 'Rear pressure (bar)', 'Druck hinten (bar)', 'Pression arrière (bar)', 'Pressione posteriore (bar)'],
  'dot': ['Código DOT', 'DOT code', 'DOT-Code', 'Code DOT', 'Codice DOT'],
  'alto': ['Altura (m)', 'Height (m)', 'Höhe (m)', 'Hauteur (m)', 'Altezza (m)'],
  'ancho': ['Anchura (m)', 'Width (m)', 'Breite (m)', 'Largeur (m)', 'Larghezza (m)'],
  'mma': ['Peso máximo (kg)', 'Maximum weight (kg)', 'Zul. Gesamtgewicht (kg)', 'Poids maximal (kg)', 'Peso massimo (kg)'],
  'poliza': ['Póliza del seguro', 'Insurance policy', 'Versicherungsnummer', "Police d'assurance", 'Polizza assicurativa'],
  'asistencia': ['Teléfono asistencia', 'Assistance phone', 'Pannendienst-Telefon', 'Téléphone assistance', 'Telefono assistenza'],
};

const Map<String, IconData> _tipos = {
  'autocaravana': Icons.rv_hookup,
  'coche': Icons.directions_car,
  'moto': Icons.two_wheeler,
  'scooter': Icons.moped,
};

const List<String> _campos = [
  'nombre', 'marca', 'modelo', 'motor', 'matricula', 'km', 'rueda',
  'pdel', 'pdet', 'dot', 'alto', 'ancho', 'mma', 'poliza', 'asistencia',
];
const Set<String> _soloCamper = {'alto', 'ancho', 'mma'};

List<String> _camposDe(String tipo) => [
      for (final c in _campos)
        if (tipo == 'autocaravana' || !_soloCamper.contains(c)) c
    ];

String _nombreDe(Map<String, String> v) {
  final n = v['nombre'] ?? '';
  if (n.isNotEmpty) return n;
  final mm = '${v['marca'] ?? ''} ${v['modelo'] ?? ''}'.trim();
  return mm.isEmpty ? tr(_tx, v['tipo'] ?? 'coche') : mm;
}

class VehiculosPage extends StatefulWidget {
  const VehiculosPage({super.key});

  @override
  State<VehiculosPage> createState() => _VehiculosPageState();
}

class _VehiculosPageState extends State<VehiculosPage> {
  static const String _key = 'vehiculos_v1';
  final List<Map<String, String>> _lista = [];
  int _sel = 0;
  int _vista = 0; // 0 revisiones, 1 ficha, 2 historial
  bool _cargado = false; // evita sobrescribir datos si la carga falla

  @override
  void initState() {
    super.initState();
    _cargar();
  }

  Future<void> _cargar() async {
    try {
      final p = await SharedPreferences.getInstance();
      final raw = p.getString(_key);
      final datos = <Map<String, String>>[
        if (raw != null)
          for (final e in jsonDecode(raw) as List)
            Map<String, String>.from(e as Map)
      ];
      if (!mounted) return;
      setState(() {
        _lista.addAll(datos);
        _cargado = true;
      });
    } catch (_) {}
  }

  Future<void> _guardar() async {
    final p = await SharedPreferences.getInstance();
    await p.setString(_key, jsonEncode(_lista));
  }

  Future<void> _anadir() async {
    if (!_cargado) return;
    if (_lista.length >= _gratis && !await requirePremium(context)) return;
    if (!mounted) return;
    final tipo = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: _card,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final t in _tipos.entries)
              ListTile(
                leading: Icon(t.value, color: _amber),
                title: Text(tr(_tx, t.key)),
                onTap: () => Navigator.pop(ctx, t.key),
              ),
          ],
        ),
      ),
    );
    if (tipo == null || !mounted) return;
    final nuevo = await _abrirFicha({'tipo': tipo});
    if (nuevo == null || !mounted) return;
    setState(() {
      _lista.add(nuevo);
      _sel = _lista.length - 1;
    });
    _guardar();
  }

  Future<Map<String, String>?> _abrirFicha(Map<String, String> v) {
    return Navigator.of(context).push<Map<String, String>>(
      MaterialPageRoute(builder: (_) => _EditarFicha(v)),
    );
  }

  Future<void> _editar() async {
    final i = _sel;
    final r = await _abrirFicha(_lista[i]);
    if (r == null || !mounted) return;
    setState(() => _lista[i] = {..._lista[i], ...r});
    _guardar();
  }

  Future<void> _borrar() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(tr(_tx, 'seguro_borrar')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(tr(_tx, 'cancelar'))),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: Text(tr(_tx, 'borrar'))),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    setState(() {
      _lista.removeAt(_sel);
      _sel = 0;
    });
    _guardar();
  }

  @override
  Widget build(BuildContext context) {
    final v = _lista.isEmpty ? null : _lista[_sel];
    return Scaffold(
      appBar: CamperAppBar(icono: Icons.directions_car, titulo: tr(_tx, 'titulo')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Wrap(
            spacing: 8,
            children: [
              for (int i = 0; i < _lista.length; i++)
                ChoiceChip(
                  avatar: Icon(_tipos[_lista[i]['tipo']] ?? Icons.directions_car, size: 18),
                  label: Text(_nombreDe(_lista[i])),
                  showCheckmark: false,
                  selected: i == _sel,
                  onSelected: (_) => setState(() => _sel = i),
                ),
              ActionChip(
                avatar: const Icon(Icons.add, size: 18, color: _amber),
                label: Text(tr(_tx, 'anadir')),
                onPressed: _anadir,
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (v == null)
            Text(tr(_tx, 'vacio'), textAlign: TextAlign.center)
          else ...[
            SegmentedButton<int>(
              showSelectedIcon: false,
              segments: [
                ButtonSegment(value: 0, label: Text(tr(_tx, 'mant'))),
                ButtonSegment(value: 1, label: Text(tr(_tx, 'ficha'))),
                ButtonSegment(value: 2, label: Text(tr(_tx, 'hist'))),
              ],
              selected: {_vista},
              onSelectionChanged: (s) => setState(() => _vista = s.first),
            ),
            const SizedBox(height: 12),
            if (_vista != 1)
              Mantenimiento(
                v: v,
                historial: _vista == 2,
                onCambio: () {
                  setState(() {});
                  _guardar();
                },
              )
            else ...[
            Card(
              color: _card,
              child: Column(
                children: [
                  for (final c in _camposDe(v['tipo'] ?? 'coche'))
                    if (c != 'nombre' && (v[c] ?? '').isNotEmpty)
                      ListTile(
                        dense: true,
                        title: Text(tr(_tx, c), style: const TextStyle(color: Colors.white60)),
                        subtitle: Text(v[c]!, style: const TextStyle(fontSize: 16)),
                      ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            FilledButton.icon(
              style: FilledButton.styleFrom(backgroundColor: _amber, foregroundColor: Colors.black),
              onPressed: _editar,
              icon: const Icon(Icons.edit),
              label: Text(tr(_tx, 'editar')),
            ),
            TextButton(onPressed: _borrar, child: Text(tr(_tx, 'borrar'))),
            ],
          ],
        ],
      ),
    );
  }
}

class _EditarFicha extends StatefulWidget {
  const _EditarFicha(this.datos);
  final Map<String, String> datos;

  @override
  State<_EditarFicha> createState() => _EditarFichaState();
}

class _EditarFichaState extends State<_EditarFicha> {
  late final Map<String, TextEditingController> _c = {
    for (final k in _campos) k: TextEditingController(text: widget.datos[k] ?? '')
  };

  @override
  void dispose() {
    for (final c in _c.values) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tipo = widget.datos['tipo'] ?? 'coche';
    return Scaffold(
      appBar: AppBar(title: Text(tr(_tx, tipo))),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              for (final k in _camposDe(tipo))
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: TextField(
                    controller: _c[k],
                    decoration: InputDecoration(labelText: tr(_tx, k), border: const OutlineInputBorder()),
                  ),
                ),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: () => Navigator.pop(context, {
                    'tipo': tipo,
                    for (final k in _camposDe(tipo)) k: _c[k]!.text.trim(),
                  }),
                  child: Text(tr(_tx, 'guardar')),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
