import 'taches.dart';

enum TriTaches { priorite, echeance, titre }

int groupeEcheance(Tache tache, {required DateTime aujourdhui}) {
  if (estEnRetard(tache, aujourdhui: aujourdhui)) {
    return 0;
  }

  return switch (tache.echeance) {
    EcheanceDate() => 1,
    EcheanceHebdomadaire() => 2,
    SansEcheance() => 3,
  };
}

String libelleGroupeEcheance(int groupe) => switch (groupe) {
  0 => 'En retard',
  1 => 'Datées',
  2 => 'Hebdomadaires',
  3 => 'Sans échéance',
  _ => throw ArgumentError.value(groupe, 'groupe'),
};

List<Tache> trierTaches(
  Iterable<Tache> taches, {
  required TriTaches tri,
  required DateTime aujourdhui,
}) {
  final resultat = taches.toList();

  resultat.sort((a, b) {
    final int comparaison;

    switch (tri) {
      case TriTaches.priorite:
        comparaison = b.priorite.index.compareTo(a.priorite.index);

      case TriTaches.titre:
        comparaison = a.titre.compareTo(b.titre);

      case TriTaches.echeance:
        comparaison = _comparerEcheances(a, b, aujourdhui: aujourdhui);
    }

    if (comparaison != 0) return comparaison;

    return a.titre.compareTo(b.titre);
  });

  return resultat;
}

int _comparerEcheances(Tache a, Tache b, {required DateTime aujourdhui}) {
  final groupeA = groupeEcheance(a, aujourdhui: aujourdhui);
  final groupeB = groupeEcheance(b, aujourdhui: aujourdhui);
  final groupes = groupeA.compareTo(groupeB);

  if (groupes != 0) return groupes;

  return switch ((a.echeance, b.echeance)) {
    (EcheanceDate(date: final da), EcheanceDate(date: final db)) =>
      da.compareTo(db),
    (
      EcheanceHebdomadaire(jour: final ja),
      EcheanceHebdomadaire(jour: final jb),
    ) =>
      ja.compareTo(jb),
    _ => 0,
  };
}
