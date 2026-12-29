import '../modele/taches.dart';

sealed class EtatTaches {
  const EtatTaches();
}

final class Chargement extends EtatTaches {
  const Chargement({this.tentative = 0});

  final int tentative;
}

final class Vide extends EtatTaches {
  const Vide();
}

final class Donnees extends EtatTaches {
  Donnees(Iterable<Tache> taches) : taches = List.unmodifiable(taches);

  final List<Tache> taches;
}

final class Echec extends EtatTaches {
  const Echec(this.message);

  final String message;
}
