import 'package:flutter/foundation.dart';

import '../donnees/depot_taches.dart';
import '../donnees/erreurs_taches.dart';
import '../modele/taches.dart';
import 'etat_taches.dart';

class TachesViewModel extends ChangeNotifier {
  TachesViewModel(this._depot, {Future<void> Function(Duration)? attendre})
    : _attendre = attendre ?? ((duree) => Future<void>.delayed(duree));

  final DepotTaches _depot;
  final Future<void> Function(Duration) _attendre;

  static const nombreMaxTentatives = 3;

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

    var tentatives = 0;

    try {
      while (true) {
        try {
          final resultat = await _depot.lireTaches();

          if (_dispose) return;

          _etat = resultat.isEmpty ? const Vide() : Donnees(resultat);

          break;
        } on ErreurTaches catch (e) {
          if (_dispose) return;

          final peutReessayer = e is ErreurTransport || e is PanneService;

          if (peutReessayer && tentatives < nombreMaxTentatives) {
            final delai = Duration(milliseconds: 500 * (1 << tentatives));

            tentatives++;

            _etat = Chargement(tentative: tentatives);

            notifyListeners();

            await _attendre(delai);

            if (_dispose) return;

            continue;
          }

          _etat = Echec(messagePour(e));
          break;
        }
      }
    } finally {
      _enCours = false;
    }

    if (!_dispose) {
      notifyListeners();
    }
  }

  void _mettreAJour(List<Tache> nouvelles) {
    _etat = nouvelles.isEmpty ? const Vide() : Donnees(nouvelles);

    notifyListeners();
  }

  Future<String?> creerTache(Tache tache) async {
    final id = tache.id;

    if (estEnCours(id) || _enCours) {
      return 'Une opération est déjà en cours.';
    }

    _operationsEnCours.add(id);
    notifyListeners();

    try {
      final creee = await _depot.creerTache(tache);

      if (!_dispose) {
        _mettreAJour([...taches, creee]);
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

  void _remplacerLocalement(Tache tache) {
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

    // Mise à jour optimiste.
    final modifiee = actuelle.copyWith(faite: !actuelle.faite);

    _remplacerLocalement(modifiee);

    try {
      final confirmee = await _depot.remplacerTache(modifiee);

      if (!_dispose) {
        _remplacerLocalement(confirmee);
      }

      return null;
    } on ErreurTaches catch (e) {
      // Retour à l'état initial en cas d'échec.
      if (!_dispose) {
        _remplacerLocalement(actuelle);
      }

      return messagePour(e);
    } finally {
      _operationsEnCours.remove(id);

      if (!_dispose) {
        notifyListeners();
      }
    }
  }

  Future<String?> modifierTache(Tache tache) async {
    final id = tache.id;

    if (estEnCours(id) || _enCours) {
      return 'Une opération est déjà en cours.';
    }

    final actuelle = tacheParId(id);

    if (actuelle == null) {
      return 'Tache introuvable.';
    }

    _operationsEnCours.add(id);
    notifyListeners();

    try {
      final modifiee = tache.copyWith(faite: actuelle.faite);

      final confirmee = await _depot.remplacerTache(modifiee);

      if (!_dispose) {
        _remplacerLocalement(confirmee);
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
