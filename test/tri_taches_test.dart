import 'package:flutter_test/flutter_test.dart';
import 'package:mes_taches/modele/taches.dart';
import 'package:mes_taches/modele/tri_taches.dart';

void main() {
  final aujourdhui = DateTime(2026, 12, 2);

  test('G3 classe toutes les formes d’échéance sans modifier l’entrée', () {
    final sans = Tache(id: 'sans', titre: 'Sans date');
    final dimanche = Tache(
      id: 'dimanche',
      titre: 'Chaque dimanche',
      echeance: EcheanceHebdomadaire(7),
    );
    final lundi = Tache(
      id: 'lundi',
      titre: 'Chaque lundi',
      echeance: EcheanceHebdomadaire(1),
    );
    final future = Tache(
      id: 'future',
      titre: 'Date future',
      echeance: EcheanceDate(DateTime(2026, 12, 5)),
    );
    final retard = Tache(
      id: 'retard',
      titre: 'En retard',
      echeance: EcheanceDate(DateTime(2026, 12, 1)),
    );
    final faite = Tache(
      id: 'faite',
      titre: 'Ancienne tâche terminée',
      echeance: EcheanceDate(DateTime(2026, 11, 30)),
      faite: true,
    );

    final originales = [sans, dimanche, future, lundi, retard, faite];
    final avant = List<Tache>.of(originales);

    final resultat = trierTaches(
      originales,
      tri: TriTaches.echeance,
      aujourdhui: aujourdhui,
    );

    expect(
      resultat.map((tache) => tache.id),
      orderedEquals(['retard', 'faite', 'future', 'lundi', 'dimanche', 'sans']),
    );

    expect(
      resultat.map((tache) => groupeEcheance(tache, aujourdhui: aujourdhui)),
      orderedEquals([0, 1, 1, 2, 2, 3]),
    );

    expect(
      [0, 1, 2, 3].map(libelleGroupeEcheance),
      orderedEquals(['En retard', 'Datées', 'Hebdomadaires', 'Sans échéance']),
    );

    expect(originales, orderedEquals(avant));
    expect(identical(resultat, originales), isFalse);
  });
}
