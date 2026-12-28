// « Mes tâches », un gestionnaire de tâches personnel.
// Point d'entrée : runApp() attache la racine de l'arbre de widgets à l'écran.
// Tout le reste est une composition de widgets.
import 'package:material_ui/material_ui.dart';
import 'package:http/http.dart' as http;
import 'package:provider/provider.dart';

import 'donnees/configuration.dart';
import 'donnees/depot_taches.dart';
import 'donnees/service_taches.dart';
import 'ecrans/liste_taches.dart';
import 'viewmodels/taches_view_model.dart';

void main() {
  runApp(
    MultiProvider(
      providers: [
        Provider<http.Client>(
          create: (_) => http.Client(),
          dispose: (_, client) => client.close(),
        ),
        Provider<DepotTaches>(
          create: (context) => DepotTachesDistant(
            ServiceTaches(
              context.read<http.Client>(),
              Uri.parse(adresseTaches),
            ),
          ),
        ),
      ],
      child: const MesTachesApp(),
    ),
  );
}

class MesTachesApp extends StatelessWidget {
  const MesTachesApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (context) =>
          TachesViewModel(context.read<DepotTaches>())..charger(),
      child: MaterialApp(
        title: 'Mes taches',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(colorScheme: .fromSeed(seedColor: Colors.indigo)),
        home: const ListeTaches(),
      ),
    );
  }
}
