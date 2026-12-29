import 'dart:async';

import 'package:flutter_test/flutter_test.dart';

import 'package:mes_taches/donnees/erreurs_taches.dart';
import 'package:mes_taches/modele/taches.dart';
import 'package:mes_taches/viewmodels/etat_taches.dart';
import 'package:mes_taches/viewmodels/taches_view_model.dart';

import 'support/faux_depot_taches.dart';

Tache exemple() =>
    Tache(id: 't1', titre: 'Réviser le cours', priorite: Priorite.haute);

void main() {
  group('TachesViewModel', () {
    test('Chargement puis Donnees', () async {
      final attente = Completer<List<Tache>>();

      final depot = FauxDepotTaches(initiales: [exemple()]);

      depot.lectureSimulee = () => attente.future;

      final vm = TachesViewModel(depot, attendre: (_) async {});
      addTearDown(vm.dispose);

      final etats = <EtatTaches>[];

      vm.addListener(() {
        etats.add(vm.etat);
      });

      final chargement = vm.charger();

      expect(vm.etat, isA<Chargement>());

      attente.complete([exemple()]);
      await chargement;

      expect(vm.etat, isA<Donnees>());
      expect(vm.taches, hasLength(1));

      expect(etats, [isA<Chargement>(), isA<Donnees>()]);
    });

    test('Chargement puis Vide', () async {
      final depot = FauxDepotTaches();
      final vm = TachesViewModel(depot);

      addTearDown(vm.dispose);

      final etats = <EtatTaches>[];

      vm.addListener(() {
        etats.add(vm.etat);
      });

      await vm.charger();

      expect(vm.etat, isA<Vide>());
      expect(vm.taches, isEmpty);

      expect(etats, [isA<Chargement>(), isA<Vide>()]);
    });

    test('Chargement puis Echec', () async {
      final depot = FauxDepotTaches();

      depot.erreurLecture = const PanneService(500, 'Panne simulée');

      final vm = TachesViewModel(depot, attendre: (_) async {});
      addTearDown(vm.dispose);

      final etats = <EtatTaches>[];

      vm.addListener(() {
        etats.add(vm.etat);
      });

      await vm.charger();

      expect(
        vm.etat,
        isA<Echec>().having((etat) => etat.message, 'message', contains('500')),
      );

      expect(etats, [
        isA<Chargement>(),
        isA<Chargement>(),
        isA<Chargement>(),
        isA<Chargement>(),
        isA<Echec>(),
      ]);
    });

    test('Une coche optimiste modifie immédiatement la tâche', () async {
      final initiale = exemple();

      final depot = FauxDepotTaches(initiales: [initiale]);

      final attente = Completer<Tache>();

      depot.remplacementSimule = (tache) {
        expect(tache.faite, isTrue);
        return attente.future;
      };

      final vm = TachesViewModel(depot);
      addTearDown(vm.dispose);

      await vm.charger();

      final operation = vm.basculerTache('t1');

      // La tâche change avant la confirmation du dépôt.
      expect(vm.tacheParId('t1')!.faite, isTrue);
      expect(vm.nombreAFaire, 0);
      expect(vm.estEnCours('t1'), isTrue);

      // Une deuxième modification reste interdite.
      expect(await vm.basculerTache('t1'), isNotNull);
      expect(depot.nombreRemplacements, 1);

      final confirmee = initiale.copyWith(faite: true);

      attente.complete(confirmee);

      expect(await operation, isNull);
      expect(vm.tacheParId('t1'), same(confirmee));
      expect(vm.nombreAFaire, 0);
      expect(vm.estEnCours('t1'), isFalse);
    });

    test('Une coche optimiste est annulée en cas d\'échec', () async {
      final initiale = exemple();

      final depot = FauxDepotTaches(initiales: [initiale]);

      final attente = Completer<Tache>();

      depot.remplacementSimule = (_) => attente.future;

      final vm = TachesViewModel(depot);
      addTearDown(vm.dispose);

      await vm.charger();

      final operation = vm.basculerTache('t1');

      // La modification optimiste est visible.
      expect(vm.tacheParId('t1')!.faite, isTrue);
      expect(vm.nombreAFaire, 0);

      attente.completeError(const RefusService(404, 'Tâche introuvable'));

      final erreur = await operation;

      // L'état initial est restauré après le refus.
      expect(erreur, contains('404'));
      expect(vm.tacheParId('t1'), same(initiale));
      expect(vm.tacheParId('t1')!.faite, isFalse);
      expect(vm.nombreAFaire, 1);
      expect(vm.estEnCours('t1'), isFalse);
    });

    test('Une modification attend la confirmation du serveur', () async {
      final initiale = exemple().copyWith(faite: true);
      final depot = FauxDepotTaches(initiales: [initiale]);
      final attente = Completer<Tache>();

      depot.remplacementSimule = (tache) {
        expect(tache.id, initiale.id);
        expect(tache.faite, isTrue);
        expect(tache.titre, 'Titre modifié');

        return attente.future;
      };

      final vm = TachesViewModel(depot);
      addTearDown(vm.dispose);

      await vm.charger();

      final modifiee = initiale.copyWith(
        titre: 'Titre modifié',
        priorite: Priorite.normale,
        note: 'Nouvelle note',
      );

      final operation = vm.modifierTache(modifiee);

      expect(vm.tacheParId('t1'), same(initiale));
      expect(vm.estEnCours('t1'), isTrue);

      attente.complete(modifiee);

      expect(await operation, isNull);
      expect(vm.tacheParId('t1'), same(modifiee));
      expect(vm.nombreAFaire, 0);
      expect(vm.estEnCours('t1'), isFalse);
    });

    test('Une modification refusée conserve la tâche initiale', () async {
      final initiale = exemple();
      final depot = FauxDepotTaches(initiales: [initiale]);

      depot.erreurRemplacement = const RefusService(
        400,
        'Modification refusée',
      );

      final vm = TachesViewModel(depot);
      addTearDown(vm.dispose);

      await vm.charger();

      final erreur = await vm.modifierTache(
        initiale.copyWith(titre: 'Nouveau titre'),
      );

      expect(erreur, contains('400'));
      expect(vm.tacheParId('t1'), same(initiale));
      expect(vm.estEnCours('t1'), isFalse);
    });

    test('Une création ajoute la tâche confirmée', () async {
      final depot = FauxDepotTaches(initiales: [exemple()]);

      final vm = TachesViewModel(depot);
      addTearDown(vm.dispose);

      await vm.charger();

      final nouvelle = Tache(id: 'nouvelle', titre: 'Préparer le rapport');

      final erreur = await vm.creerTache(nouvelle);

      expect(erreur, isNull);
      expect(vm.taches, hasLength(2));
      expect(vm.tacheParId('t7'), isNotNull);
      expect(vm.tacheParId('nouvelle'), isNull);
      expect(vm.nombreAFaire, 2);
    });

    test('Une création refusée conserve les données', () async {
      final depot = FauxDepotTaches(initiales: [exemple()]);

      depot.erreurCreation = const RefusService(400, 'Titre refusé');

      final vm = TachesViewModel(depot);
      addTearDown(vm.dispose);

      await vm.charger();

      final erreur = await vm.creerTache(
        Tache(id: 'nouvelle', titre: 'Nouvelle tâche'),
      );

      expect(erreur, contains('400'));
      expect(vm.taches, hasLength(1));
      expect(vm.nombreAFaire, 1);
    });

    test('Une suppression confirmée retire la tâche', () async {
      final depot = FauxDepotTaches(initiales: [exemple()]);

      final vm = TachesViewModel(depot);
      addTearDown(vm.dispose);

      await vm.charger();

      final erreur = await vm.supprimerTache('t1');

      expect(erreur, isNull);
      expect(vm.taches, isEmpty);
      expect(vm.etat, isA<Vide>());
      expect(vm.nombreAFaire, 0);
    });

    test('Une suppression refusée conserve la tâche', () async {
      final initiale = exemple();

      final depot = FauxDepotTaches(initiales: [initiale]);

      depot.erreurSuppression = const PanneService(500, 'Panne simulée');

      final vm = TachesViewModel(depot);
      addTearDown(vm.dispose);

      await vm.charger();

      final erreur = await vm.supprimerTache('t1');

      expect(erreur, contains('500'));
      expect(vm.tacheParId('t1'), same(initiale));
      expect(vm.taches, hasLength(1));
      expect(vm.estEnCours('t1'), isFalse);
    });
  });
}
