import 'package:flutter_test/flutter_test.dart';

import 'package:mes_taches/donnees/erreurs_taches.dart';
import 'package:mes_taches/modele/taches.dart';
import 'package:mes_taches/viewmodels/etat_taches.dart';
import 'package:mes_taches/viewmodels/taches_view_model.dart';

import 'support/faux_depot_taches.dart';

void main() {
  test('Deux échecs puis une lecture réussie', () async {
    final depot = FauxDepotTaches();

    final delais = <Duration>[];

    depot.lectureSimulee = () async {
      if (depot.nombreLectures <= 2) {
        throw const PanneService(500, 'Panne simulée');
      }

      return [Tache(id: 't1', titre: 'Réviser')];
    };

    final vm = TachesViewModel(
      depot,
      attendre: (duree) async {
        delais.add(duree);
      },
    );

    addTearDown(vm.dispose);

    await vm.charger();

    expect(vm.etat, isA<Donnees>());
    expect(depot.nombreLectures, 3);

    expect(delais, [
      const Duration(milliseconds: 500),
      const Duration(milliseconds: 1000),
    ]);
  });

  test('Trois nouvelles tentatives au maximum', () async {
    final depot = FauxDepotTaches();

    depot.erreurLecture = const ErreurTransport('Connexion impossible');

    final delais = <Duration>[];

    final vm = TachesViewModel(
      depot,
      attendre: (duree) async {
        delais.add(duree);
      },
    );

    addTearDown(vm.dispose);

    await vm.charger();

    expect(depot.nombreLectures, 4);
    expect(vm.etat, isA<Echec>());

    expect(delais, [
      const Duration(milliseconds: 500),
      const Duration(milliseconds: 1000),
      const Duration(milliseconds: 2000),
    ]);
  });

  test('Un refus HTTP 404 ne déclenche aucun réessai', () async {
    final depot = FauxDepotTaches();

    depot.erreurLecture = const RefusService(404, 'Introuvable');

    final delais = <Duration>[];

    final vm = TachesViewModel(
      depot,
      attendre: (duree) async {
        delais.add(duree);
      },
    );

    addTearDown(vm.dispose);

    await vm.charger();

    expect(depot.nombreLectures, 1);
    expect(delais, isEmpty);
    expect(vm.etat, isA<Echec>());
  });

  test('Une réponse invalide ne déclenche aucun réessai', () async {
    final depot = FauxDepotTaches();

    depot.erreurLecture = const ReponseInvalide('JSON invalide');

    final delais = <Duration>[];

    final vm = TachesViewModel(
      depot,
      attendre: (duree) async {
        delais.add(duree);
      },
    );

    addTearDown(vm.dispose);

    await vm.charger();

    expect(depot.nombreLectures, 1);
    expect(delais, isEmpty);
    expect(vm.etat, isA<Echec>());
  });

  test('Une écriture en échec ne déclenche aucun réessai', () async {
    final depot = FauxDepotTaches(
      initiales: [Tache(id: 't1', titre: 'Réviser')],
    );

    final vm = TachesViewModel(depot);
    addTearDown(vm.dispose);

    await vm.charger();

    depot.erreurRemplacement = const PanneService(500, 'Panne simulée');

    final erreur = await vm.basculerTache('t1');

    expect(erreur, isNotNull);
    expect(depot.nombreRemplacements, 1);
    expect(vm.tacheParId('t1')!.faite, isFalse);
  });
}
