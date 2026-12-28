import 'package:flutter/foundation.dart';

import '../donnees/depot_taches.dart';
import '../donnees/erreurs_taches.dart';
import '../modele/taches.dart';
import 'etat_taches.dart';

class TachesViewModel extends ChangeNotifier {
  TachesViewModel(this._depot);

  final DepotTaches _depot;

  EtatTaches _etat = const Chargement();

  bool _dispose = false;
  bool _enCours = false;

  EtatTaches get etat => _etat;

  List<Tache> get taches => switch (_etat) {
    Donnees(:final taches) => taches,
    _ => const [],
  };

  final Set<String> _operationsEnCours = {};

  bool estEnCours(String id) {
    return _operationsEnCours.contains(id);
  }

  bool get operationEnCours {
    return _operationsEnCours.isNotEmpty;
  }

  Future<void> charger() async {
    if (_enCours || _dispose || operationEnCours) return;

    _enCours = true;
    _etat = const Chargement();
    notifyListeners();

    try {
      final resultat = await _depot.lireTaches();

      if (_dispose) return;

      _etat = resultat.isEmpty ? const Vide() : Donnees(resultat);
    } on ErreurTaches catch (e) {
      if (_dispose) return;

      _etat = Echec(messagePour(e));
    } finally {
      _enCours = false;
    }

    notifyListeners();
  }

  void _mettreAJour(List<Tache> nouvelles) {
    _etat = nouvelles.isEmpty ? const Vide() : Donnees(nouvelles);

    notifyListeners();
  }

  Future<String?> creerTache(Tache tache) async {
    try {
      final creee = await _depot.creerTache(tache);

      if (!_dispose) {
        _mettreAJour([...taches, creee]);
      }

      return null;
    } on ErreurTaches catch (e) {
      return messagePour(e);
    }
  }

  void remplacerLocalement(Tache tache) {
    final nouvelles = [...taches];

    final index = nouvelles.indexWhere((element) => element.id == tache.id);

    if (index == -1) return;

    nouvelles[index] = tache;
    _mettreAJour(nouvelles);
  }

  Future<String?> basculerTache(String id) async {
    if (estEnCours(id) || _enCours) {
      return 'Une opération est déjà en cours.';
    }

    final actuelle = tacheParId(id);

    if (actuelle == null) {
      return 'Tâche introuvable.';
    }

    _operationsEnCours.add(id);
    notifyListeners();

    try {
      final modifiee = actuelle.copyWith(faite: !actuelle.faite);

      final confirmee = await _depot.remplacerTache(modifiee);

      if (!_dispose) {
        remplacerLocalement(confirmee);
      }

      return null;
    } on ErreurTaches catch (e) {
      return messagePour(e);
    } finally {
      _operationsEnCours.remove(id);

      if (!_dispose) {
        notifyListeners();
      }
    }
  }

  Future<String?> supprimerTache(String id) async {
    if (estEnCours(id) || _enCours) {
      return 'Une opération est déjà en cours.';
    }

    if (tacheParId(id) == null) {
      return 'Tâche introuvable.';
    }

    _operationsEnCours.add(id);
    notifyListeners();

    try {
      await _depot.supprimerTache(id);

      if (!_dispose) {
        _mettreAJour([
          for (final tache in taches)
            if (tache.id != id) tache,
        ]);
      }

      return null;
    } on ErreurTaches catch (e) {
      return messagePour(e);
    } finally {
      _operationsEnCours.remove(id);

      if (!_dispose) {
        notifyListeners();
      }
    }
  }

  Tache? tacheParId(String id) {
    return taches.where((tache) => tache.id == id).firstOrNull;
  }

  int get nombreAFaire {
    return taches.where((tache) => !tache.faite).length;
  }

  @override
  void dispose() {
    _dispose = true;
    super.dispose();
  }
}
