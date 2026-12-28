import '../modele/taches.dart';
import 'service_taches.dart';

abstract interface class DepotTaches {
  Future<List<Tache>> lireTaches();

  Future<Tache> creerTache(Tache tache);

  Future<Tache> remplacerTache(Tache tache);

  Future<void> supprimerTache(String id);
}

class DepotTachesDistant implements DepotTaches {
  DepotTachesDistant(this._service);

  final ServiceTaches _service;

  @override
  Future<List<Tache>> lireTaches() {
    return _service.lireTaches();
  }

  @override
  Future<Tache> creerTache(Tache tache) {
    return _service.creerTache(tache);
  }

  @override
  Future<Tache> remplacerTache(Tache tache) {
    return _service.remplacerTache(tache);
  }

  @override
  Future<void> supprimerTache(String id) {
    return _service.supprimerTache(id);
  }
}
