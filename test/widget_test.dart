import 'package:flutter_test/flutter_test.dart';
import 'package:mes_taches/main.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mes_taches/widgets/tuile_tache.dart';

import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:mes_taches/donnees/exemples.dart';
import 'package:mes_taches/donnees/service_taches.dart';

import 'package:provider/provider.dart';
import 'package:mes_taches/donnees/depot_taches.dart';

Widget applicationTest() {
  final client = MockClient((requete) async {
    if (requete.method == 'POST') {
      final document = Map<String, Object?>.from(
        jsonDecode(requete.body) as Map,
      );

      expect(document.containsKey('id'), isFalse);

      document['id'] = 't7';

      return http.Response.bytes(
        utf8.encode(jsonEncode(document)),
        201,
        headers: {'content-type': 'application/json; charset=utf-8'},
      );
    }

    if (requete.method == 'PUT') {
      final document = Map<String, Object?>.from(
        jsonDecode(requete.body) as Map,
      );

      expect(requete.url.pathSegments.last, document['id']);

      return http.Response.bytes(
        utf8.encode(jsonEncode(document)),
        200,
        headers: {'content-type': 'application/json; charset=utf-8'},
      );
    }

    if (requete.method == 'DELETE') {
      return http.Response('', 204);
    }

    return http.Response.bytes(
      utf8.encode(tachesExempleJson),
      200,
      headers: {'content-type': 'application/json; charset=utf-8'},
    );
  });

  addTearDown(client.close);

  final depot = DepotTachesDistant(
    ServiceTaches(client, Uri.parse('http://test.invalid/')),
  );

  return Provider<DepotTaches>.value(value: depot, child: const MesTachesApp());
}

void main() {
  testWidgets("l'application démarre et affiche son titre", (tester) async {
    await tester.pumpWidget(applicationTest());
    await tester.pumpAndSettle();

    expect(find.text('Mes tâches'), findsOneWidget);
  });

  testWidgets('cocher puis décocher une tâche met à jour le compteur', (
    tester,
  ) async {
    await tester.pumpWidget(applicationTest());
    await tester.pumpAndSettle();

    expect(find.text('5 à faire'), findsOneWidget);

    final caseTache = find.byKey(const ValueKey('faite-t2'));

    expect(caseTache, findsOneWidget);
    expect(tester.widget<Checkbox>(caseTache).value, isFalse);

    await tester.tap(caseTache);
    await tester.pumpAndSettle();

    expect(find.text('4 à faire'), findsOneWidget);
    expect(tester.widget<Checkbox>(caseTache).value, isTrue);

    await tester.tap(caseTache);
    await tester.pump();

    expect(find.text('5 à faire'), findsOneWidget);
    expect(tester.widget<Checkbox>(caseTache).value, isFalse);
  });

  testWidgets('les filtres changent la liste sans changer le compteur global', (
    tester,
  ) async {
    await tester.pumpWidget(applicationTest());
    await tester.pumpAndSettle();

    expect(find.byType(Checkbox), findsNWidgets(6));
    expect(find.text('5 à faire'), findsOneWidget);

    await tester.tap(find.text('Faites'));
    await tester.pumpAndSettle();

    expect(find.byType(Checkbox), findsOneWidget);
    expect(find.text('Installer Flutter'), findsOneWidget);
    expect(find.text('Relire le CM 01'), findsNothing);
    expect(find.text('5 à faire'), findsOneWidget);

    await tester.tap(find.text('À faire'));
    await tester.pumpAndSettle();

    expect(find.byType(Checkbox), findsNWidgets(5));
    expect(find.text('Installer Flutter'), findsNothing);
    expect(find.text('Relire le CM 01'), findsOneWidget);
    expect(find.text('5 à faire'), findsOneWidget);

    await tester.tap(find.text('Toutes'));
    await tester.pumpAndSettle();

    expect(find.byType(Checkbox), findsNWidgets(6));
    expect(find.text('5 à faire'), findsOneWidget);
  });

  testWidgets('ouvre le détail puis revient sans modifier la tâche', (
    tester,
  ) async {
    await tester.pumpWidget(applicationTest());
    await tester.pumpAndSettle();

    await tester.tap(find.text('Relire le CM 01'));
    await tester.pumpAndSettle();

    expect(find.text('Détail de la tâche'), findsOneWidget);
    expect(find.text('Relire le CM 01'), findsOneWidget);
    expect(find.text('Priorité : Normale'), findsOneWidget);
    expect(find.text('Échéance : sans échéance'), findsOneWidget);
    expect(find.text('État : à faire'), findsOneWidget);
    expect(find.text('records, patterns, classes scellées'), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();

    expect(find.text('Détail de la tâche'), findsNothing);
    expect(find.text('5 à faire'), findsOneWidget);
    expect(
      tester.widget<Checkbox>(find.byKey(const ValueKey('faite-t2'))).value,
      isFalse,
    );
  });

  testWidgets(
    'agir depuis le détail met à jour la bonne tâche sous un filtre',
    (tester) async {
      await tester.pumpWidget(applicationTest());
      await tester.pumpAndSettle();

      await tester.tap(find.text('À faire'));
      await tester.pumpAndSettle();

      // Deuxième tâche affichée sous le filtre « À faire ».
      await tester.tap(find.text('Faire les courses'));
      await tester.pumpAndSettle();

      expect(find.text('Détail de la tâche'), findsOneWidget);
      expect(find.text('État : à faire'), findsOneWidget);

      final bouton = find.widgetWithText(FilledButton, 'Marquer comme faite');

      await tester.ensureVisible(bouton);
      await tester.tap(bouton);
      await tester.pumpAndSettle();

      expect(find.text('Détail de la tâche'), findsNothing);
      expect(find.text('Faire les courses'), findsNothing);
      expect(find.text('Relire le CM 01'), findsOneWidget);
      expect(find.text('4 à faire'), findsOneWidget);

      await tester.tap(find.text('Faites'));
      await tester.pumpAndSettle();

      expect(find.text('Faire les courses'), findsOneWidget);
      expect(find.text('Installer Flutter'), findsOneWidget);
      expect(find.text('Relire le CM 01'), findsNothing);

      await tester.tap(find.text('Faire les courses'));
      await tester.pumpAndSettle();

      expect(find.text('État : faite'), findsOneWidget);

      final boutonRetour = find.widgetWithText(FilledButton, 'Marquer à faire');

      await tester.ensureVisible(boutonRetour);
      await tester.tap(boutonRetour);
      await tester.pumpAndSettle();

      expect(find.text('Faire les courses'), findsNothing);
      expect(find.text('5 à faire'), findsOneWidget);

      await tester.tap(find.text('À faire'));
      await tester.pumpAndSettle();

      expect(find.text('Faire les courses'), findsOneWidget);
    },
  );

  testWidgets('crée une tâche et la rend visible dans la liste', (
    tester,
  ) async {
    await tester.pumpWidget(applicationTest());
    await tester.pumpAndSettle();

    await tester.tap(find.text('Ajouter'));
    await tester.pumpAndSettle();

    expect(find.text('Nouvelle tâche'), findsOneWidget);

    await tester.enterText(
      find.byKey(const ValueKey('champ-titre')),
      '  Préparer le rapport  ',
    );

    await tester.enterText(
      find.byKey(const ValueKey('champ-note')),
      '  Vérifier les captures  ',
    );

    final enregistrer = find.widgetWithText(FilledButton, 'Enregistrer');

    await tester.ensureVisible(enregistrer);
    await tester.tap(enregistrer);
    await tester.pumpAndSettle();

    expect(find.text('Nouvelle tâche'), findsNothing);
    expect(find.text('6 à faire'), findsOneWidget);

    final nouveauTitre = find.text('Préparer le rapport');

    await tester.scrollUntilVisible(
      nouveauTitre,
      150,
      scrollable: find.byType(Scrollable),
    );

    await tester.tap(nouveauTitre);
    await tester.pumpAndSettle();

    expect(find.text('Priorité : Normale'), findsOneWidget);
    expect(find.text('Échéance : sans échéance'), findsOneWidget);
    expect(find.text('État : à faire'), findsOneWidget);
    expect(find.text('Vérifier les captures'), findsOneWidget);
  });

  testWidgets('un titre vide ou composé d’espaces garde le formulaire ouvert', (
    tester,
  ) async {
    await tester.pumpWidget(applicationTest());
    await tester.pumpAndSettle();

    await tester.tap(find.text('Ajouter'));
    await tester.pumpAndSettle();

    final enregistrer = find.widgetWithText(FilledButton, 'Enregistrer');

    await tester.ensureVisible(enregistrer);
    await tester.tap(enregistrer);
    await tester.pumpAndSettle();

    expect(find.text('Nouvelle tâche'), findsOneWidget);
    expect(find.text('Le titre est obligatoire'), findsOneWidget);

    await tester.enterText(find.byKey(const ValueKey('champ-titre')), '   ');

    await tester.ensureVisible(enregistrer);
    await tester.tap(enregistrer);
    await tester.pumpAndSettle();

    expect(find.text('Nouvelle tâche'), findsOneWidget);
    expect(find.text('Le titre est obligatoire'), findsOneWidget);
  });

  testWidgets(
    'refuse les champs trop longs puis accepte les limites de 60 et 200',
    (tester) async {
      await tester.pumpWidget(applicationTest());
      await tester.pumpAndSettle();

      await tester.tap(find.text('Ajouter'));
      await tester.pumpAndSettle();

      final titre61 = List.filled(61, 'a').join();
      final titre60 = List.filled(60, 'a').join();
      final champTitre = find.byKey(const ValueKey('champ-titre'));
      final enregistrer = find.widgetWithText(FilledButton, 'Enregistrer');

      await tester.enterText(champTitre, titre61);
      await tester.ensureVisible(enregistrer);
      await tester.tap(enregistrer);
      await tester.pumpAndSettle();

      expect(find.text('Nouvelle tâche'), findsOneWidget);
      expect(
        find.text('Le titre ne doit pas dépasser 60 caractères'),
        findsOneWidget,
      );

      await tester.enterText(champTitre, titre60);
      final champNote = find.byKey(const ValueKey('champ-note'));
      await tester.enterText(champNote, List.filled(201, 'a').join());
      await tester.ensureVisible(enregistrer);
      await tester.tap(enregistrer);
      await tester.pumpAndSettle();
      expect(
        find.text('La note ne doit pas dépasser 200 caractères'),
        findsOneWidget,
      );
      expect(find.text('Nouvelle tâche'), findsOneWidget);
      await tester.enterText(champNote, List.filled(200, 'a').join());
      await tester.ensureVisible(enregistrer);
      await tester.tap(enregistrer);
      await tester.pumpAndSettle();

      expect(find.text('Nouvelle tâche'), findsNothing);
      expect(find.text('6 à faire'), findsOneWidget);
    },
  );

  testWidgets('crée une tâche avec une échéance choisie dans le calendrier', (
    tester,
  ) async {
    await tester.pumpWidget(applicationTest());
    await tester.pumpAndSettle();

    await tester.tap(find.text('Ajouter'));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byKey(const ValueKey('champ-titre')),
      'Tâche avec date',
    );

    await tester.tap(find.text('Choisir une date'));
    await tester.pumpAndSettle();

    final dialogue = find.byType(DatePickerDialog);
    expect(dialogue, findsOneWidget);

    final calendrier = tester.widget<DatePickerDialog>(dialogue);
    final dateChoisie = calendrier.initialDate!;

    final maintenant = DateTime.now();
    final aujourdHui = DateTime(
      maintenant.year,
      maintenant.month,
      maintenant.day,
    );

    // Les dates antérieures à aujourd’hui sont exclues.
    expect(calendrier.firstDate, aujourdHui);

    final libelleConfirmer = MaterialLocalizations.of(tester.element(dialogue))
        .okButtonLabel;

    await tester.tap(
      find.descendant(of: dialogue, matching: find.text(libelleConfirmer)),
    );
    await tester.pumpAndSettle();

    final libelle = 'pour le ${dateChoisie.day}/${dateChoisie.month}';

    expect(find.text(libelle), findsOneWidget);

    final enregistrer = find.widgetWithText(FilledButton, 'Enregistrer');

    await tester.ensureVisible(enregistrer);
    await tester.tap(enregistrer);
    await tester.pumpAndSettle();

    expect(find.text('6 à faire'), findsOneWidget);

    final titre = find.text('Tâche avec date');

    await tester.scrollUntilVisible(
      titre,
      150,
      scrollable: find.byType(Scrollable),
    );
    await tester.tap(titre);
    await tester.pumpAndSettle();

    expect(find.text('Échéance : $libelle'), findsOneWidget);
  });

  testWidgets('G1 modifier conserve l’identité et l’état de la tâche', (
    tester,
  ) async {
    await tester.pumpWidget(applicationTest());
    await tester.pumpAndSettle();

    // t1 est déjà faite et de priorité haute.
    await tester.tap(find.text('Installer Flutter'));
    await tester.pumpAndSettle();

    final modifier = find.widgetWithText(OutlinedButton, 'Modifier');

    await tester.ensureVisible(modifier);
    await tester.tap(modifier);
    await tester.pumpAndSettle();

    expect(find.text('Modifier la tâche'), findsOneWidget);

    final champTitre = find.byKey(const ValueKey('champ-titre'));

    expect(
      tester.widget<TextFormField>(champTitre).controller!.text,
      'Installer Flutter',
    );

    await tester.enterText(champTitre, 'Installation vérifiée');

    final enregistrer = find.widgetWithText(FilledButton, 'Enregistrer');

    await tester.ensureVisible(enregistrer);
    await tester.tap(enregistrer);
    await tester.pumpAndSettle();

    expect(find.text('Modifier la tâche'), findsNothing);
    expect(find.text('Détail de la tâche'), findsNothing);
    expect(find.text('Installation vérifiée'), findsOneWidget);
    expect(find.text('Installer Flutter'), findsNothing);

    final tuile = tester.widget<TuileTache>(find.byKey(const ValueKey('t1')));

    expect(tuile.tache.id, 't1');
    expect(tuile.tache.faite, isTrue);
    expect(tuile.tache.priorite.libelle, 'Haute');

    // La modification ne crée pas une tâche supplémentaire.
    expect(find.byType(TuileTache), findsNWidgets(6));
    expect(find.text('5 à faire'), findsOneWidget);
  });

  testWidgets('G2 supprimer sous un filtre cible la bonne tâche', (
    tester,
  ) async {
    await tester.pumpWidget(applicationTest());
    await tester.pumpAndSettle();

    await tester.tap(find.text('À faire'));
    await tester.pumpAndSettle();

    // t3 est la deuxième tâche affichée dans ce filtre.
    await tester.tap(find.byKey(const ValueKey('suppression-t3')));
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('t3')), findsNothing);
    expect(find.byKey(const ValueKey('t2')), findsOneWidget);
    expect(find.text('4 à faire'), findsOneWidget);

    expect(find.text('Annuler'), findsNothing);
    expect(find.byKey(const ValueKey('t3')), findsNothing);
    expect(find.text('4 à faire'), findsOneWidget);

    final ids = tester
        .widgetList<TuileTache>(find.byType(TuileTache))
        .map((tuile) => tuile.tache.id)
        .toList();

    expect(ids, orderedEquals(['t4', 't2', 't6', 't5']));
  });

  testWidgets('G3 trie par priorité et affiche les groupes d’échéance', (
    tester,
  ) async {
    await tester.pumpWidget(applicationTest());
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Trier'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Par priorité'));
    await tester.pumpAndSettle();

    final priorites = tester
        .widgetList<TuileTache>(find.byType(TuileTache))
        .map((tuile) => tuile.tache.priorite.index)
        .toList();

    expect(priorites, orderedEquals([2, 2, 1, 1, 1, 0]));
    expect(find.text('5 à faire'), findsOneWidget);

    await tester.tap(find.byTooltip('Trier'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Par échéance'));
    await tester.pumpAndSettle();

    // Cette tâche d’exemple est échue depuis le 2 novembre 2026.
    expect(find.text('En retard'), findsOneWidget);
    expect(find.text('Datées'), findsOneWidget);

    final sansEcheance = find.text('Sans échéance');

    await tester.scrollUntilVisible(
      sansEcheance,
      150,
      scrollable: find.byType(Scrollable),
    );

    expect(sansEcheance, findsOneWidget);
    expect(find.text('5 à faire'), findsOneWidget);
  });

  testWidgets('G4 affiche le détail à côté de la liste sur grand écran', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(1280, 800);

    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    await tester.pumpWidget(applicationTest());
    await tester.pumpAndSettle();

    expect(find.text('Sélectionnez une tâche'), findsOneWidget);

    await tester.tap(find.text('Relire le CM 01'));
    await tester.pumpAndSettle();

    final panneau = find.byKey(const ValueKey('panneau-detail'));

    expect(panneau, findsOneWidget);
    expect(find.byType(TuileTache), findsWidgets);
    expect(find.text('Détail de la tâche'), findsNothing);

    final bouton = find.descendant(
      of: panneau,
      matching: find.widgetWithText(FilledButton, 'Marquer comme faite'),
    );

    await tester.ensureVisible(bouton);
    await tester.tap(bouton);
    await tester.pumpAndSettle();

    expect(find.text('4 à faire'), findsOneWidget);
    expect(find.text('État : faite'), findsOneWidget);
    expect(panneau, findsOneWidget);

    final tuile = tester.widget<TuileTache>(find.byKey(const ValueKey('t2')));

    expect(tuile.tache.faite, isTrue);
    expect(tester.takeException(), isNull);
  });

  testWidgets('G4 conserve la navigation à 840 pixels', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(840, 800);

    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    await tester.pumpWidget(applicationTest());
    await tester.pumpAndSettle();

    await tester.tap(find.text('Relire le CM 01'));
    await tester.pumpAndSettle();

    expect(find.text('Détail de la tâche'), findsOneWidget);
    expect(find.byKey(const ValueKey('panneau-detail')), findsNothing);

    await tester.pageBack();
    await tester.pumpAndSettle();

    expect(find.text('5 à faire'), findsOneWidget);
  });
}
