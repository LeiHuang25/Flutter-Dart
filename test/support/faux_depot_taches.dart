import 'package:mes_taches/donnees/depot_taches.dart';
import 'package:mes_taches/donnees/erreurs_taches.dart';
import 'package:mes_taches/modele/taches.dart';

class FauxDepotTaches implements DepotTaches {
  FauxDepotTaches({Iterable<Tache> initiales = const []})
    : _taches = [...initiales];

  final List<Tache> _taches;

  ErreurTaches? erreurLecture;
  ErreurTaches? erreurCreation;
  ErreurTaches? erreurRemplacement;
  ErreurTaches? erreurSuppression;

  Future<List<Tache>> Function()? lectureSimulee;

  Future<Tache> Function(Tache)? remplacementSimule;

  int nombreLectures = 0;
  int nombreRemplacements = 0;

  int _prochainId = 7;

  @override
  Future<List<Tache>> lireTaches() async {
    nombreLectures++;

    final erreur = erreurLecture;
    if (erreur != null) throw erreur;

    final lecture = lectureSimulee;

    if (lecture != null) {
      return lecture();
    }

    return [..._taches];
  }

  @override
  Future<Tache> creerTache(Tache tache) async {
    final erreur = erreurCreation;
    if (erreur != null) throw erreur;

    final creee = Tache(
      id: 't${_prochainId++}',
      titre: tache.titre,
      priorite: tache.priorite,
      echeance: tache.echeance,
      note: tache.note,
      faite: tache.faite,
    );

    _taches.add(creee);

    return creee;
  }

  @override
  Future<Tache> remplacerTache(Tache tache) async {
    nombreRemplacements++;

    final erreur = erreurRemplacement;
    if (erreur != null) throw erreur;

    final index = _taches.indexWhere((element) => element.id == tache.id);

    if (index == -1) {
      throw const RefusService(404, 'Tâche introuvable');
    }

    final remplacement = remplacementSimule;

    final resultat = remplacement == null ? tache : await remplacement(tache);

    _taches[index] = resultat;

    return resultat;
  }

  @override
  Future<void> supprimerTache(String id) async {
    final erreur = erreurSuppression;
    if (erreur != null) throw erreur;

    if (!_taches.any((tache) => tache.id == id)) {
      throw const RefusService(404, 'Tâche introuvable');
    }

    _taches.removeWhere((tache) => tache.id == id);
  }
}
