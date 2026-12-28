import 'package:flutter/material.dart';

import 'checklist.dart';
import 'idiomas.dart';
import 'inclinometro.dart';
import 'lugares.dart';
import 'main.dart';
import 'orientacion_solar.dart';
import 'vehiculos.dart';

const Map<String, List<String>> _tx = {
  'energia': ['Energía', 'Energy', 'Energie', 'Énergie', 'Energia'],
  'nivel': ['Nivel', 'Level', 'Niveau', 'Niveau', 'Livella'],
  'lugares': ['Lugares', 'Places', 'Orte', 'Lieux', 'Luoghi'],
  'sol': ['Sol', 'Sun', 'Sonne', 'Soleil', 'Sole'],
  'check': ['Checklist', 'Checklist', 'Checkliste', 'Check-list', 'Checklist'],
  'vehiculo': ['Vehículo', 'Vehicle', 'Fahrzeug', 'Véhicule', 'Veicolo'],
};

/// Estructura principal con la barra inferior de seis pestañas.
class Principal extends StatefulWidget {
  const Principal({super.key});

  @override
  State<Principal> createState() => _PrincipalState();
}

class _PrincipalState extends State<Principal> {
  int _tab = 0;

  NavigationDestination _destino(IconData icono, IconData activo, String clave) {
    return NavigationDestination(
      icon: Icon(icono),
      selectedIcon: Icon(activo),
      label: tr(_tx, clave),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _tab,
        children: [
          // Energía se mantiene viva, con la animación en pausa si no se ve.
          TickerMode(
            enabled: _tab == 0,
            child: CamperHomePage(
              onOpenInclinometro: () => setState(() => _tab = 1),
            ),
          ),
          // El inclinómetro y el sol solo existen mientras están abiertos.
          _tab == 1 ? const InclinometroPage() : const SizedBox.shrink(),
          const LugaresPage(),
          _tab == 3 ? const OrientacionSolarPage() : const SizedBox.shrink(),
          const ChecklistPage(),
          const VehiculosPage(),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        backgroundColor: kCard,
        selectedIndex: _tab,
        onDestinationSelected: (i) {
          ScaffoldMessenger.of(context).hideCurrentSnackBar();
          setState(() => _tab = i);
        },
        destinations: [
          _destino(Icons.solar_power_outlined, Icons.solar_power, 'energia'),
          _destino(Icons.straighten, Icons.straighten, 'nivel'),
          _destino(Icons.place_outlined, Icons.place, 'lugares'),
          _destino(Icons.wb_sunny_outlined, Icons.wb_sunny, 'sol'),
          _destino(Icons.fact_check_outlined, Icons.fact_check, 'check'),
          _destino(Icons.directions_car_outlined, Icons.directions_car, 'vehiculo'),
        ],
      ),
    );
  }
}
