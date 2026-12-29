import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:mes_taches/donnees/depot_taches.dart';
import 'package:mes_taches/donnees/erreurs_taches.dart';
import 'package:mes_taches/main.dart';
import 'package:mes_taches/modele/taches.dart';

import 'support/faux_depot_taches.dart';

void main() {
  testWidgets('Réessayer recharge la liste après un échec', (tester) async {
    final depot = FauxDepotTaches(
      initiales: [Tache(id: 't1', titre: 'Réviser le cours')],
    );

    depot.erreurLecture = const ErreurTransport('Connexion impossible');

    await tester.pumpWidget(
      Provider<DepotTaches>.value(value: depot, child: const MesTachesApp()),
    );

    await tester.pumpAndSettle();

    // Le service simulé est indisponible.
    expect(find.text('Réessayer'), findsOneWidget);

    expect(find.textContaining('Serveur injoignable'), findsOneWidget);

    expect(find.text('Réviser le cours'), findsNothing);

    expect(depot.nombreLectures, 1);

    // Le service simulé redevient disponible.
    depot.erreurLecture = null;

    await tester.tap(find.text('Réessayer'));
    await tester.pumpAndSettle();

    // La liste est de nouveau affichée.
    expect(find.text('Réessayer'), findsNothing);

    expect(find.text('Réviser le cours'), findsOneWidget);

    expect(depot.nombreLectures, 2);
  });
}
