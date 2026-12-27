// « Mes tâches », un gestionnaire de tâches personnel.
// Point d'entrée : runApp() attache la racine de l'arbre de widgets à l'écran.
// Tout le reste est une composition de widgets.
import 'package:material_ui/material_ui.dart';
import 'package:http/http.dart' as http;

import 'donnees/configuration.dart';
import 'donnees/service_taches.dart';
import 'ecrans/liste_taches.dart';

void main() {
  final service = ServiceTaches(http.Client(), Uri.parse(adresseTaches));

  runApp(MesTachesApp(service: service));
}

class MesTachesApp extends StatelessWidget {
  const MesTachesApp({super.key, required this.service});

  final ServiceTaches service;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Mes tâches',
      debugShowCheckedModeBanner: false,
      // Material 3 est le défaut et tout le thème dérive d'une couleur.
      theme: ThemeData(colorScheme: .fromSeed(seedColor: Colors.indigo)),
      // Écran principal : liste, filtres et navigation.
      home: ListeTaches(service: service),
    );
  }
}
