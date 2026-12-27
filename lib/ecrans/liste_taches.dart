import 'package:material_ui/material_ui.dart';

import '../donnees/service_taches.dart';
import '../donnees/erreurs_taches.dart';
import '../modele/taches.dart';
import '../modele/tri_taches.dart';
import '../widgets/tuile_tache.dart';
import 'detail_tache.dart';
import 'formulaire_tache.dart';

enum FiltreTaches { toutes, aFaire, faites }

class ListeTaches extends StatefulWidget {
  const ListeTaches({super.key, required this.service});

  final ServiceTaches service;

  @override
  State<ListeTaches> createState() => _ListeTachesState();
}

class _ListeTachesState extends State<ListeTaches> {
  List<Tache> _taches = [];
  bool _chargement = true;
  String? _erreur;

  int _prochainNumero = 1;
  FiltreTaches _filtre = FiltreTaches.toutes;
  TriTaches _tri = TriTaches.titre;
  String? _selectionId;

  @override
  void initState() {
    super.initState();
    _chargerTaches();
  }

  Future<void> _chargerTaches() async {
    try {
      final taches = await widget.service.lireTaches();

      if (!mounted) return;

      setState(() {
        _taches = taches;
        _chargement = false;
        _erreur = null;
      });
    } on ErreurTaches catch (e) {
      if (!mounted) return;

      setState(() {
        _chargement = false;
        _erreur = messagePour(e);
      });
    }
  }

  Future<void> _ajouterTache() async {
    final id = 'ajout-${_prochainNumero++}';

    final nouvelle = await Navigator.of(context).push<Tache>(
      MaterialPageRoute<Tache>(builder: (_) => FormulaireTache(id: id)),
    );

    if (!mounted || nouvelle == null) return;

    setState(() {
      _taches.add(nouvelle);
    });
  }

  void _basculerTache(Tache tache) {
    _remplacerTache(tache.copyWith(faite: !tache.faite));
  }

  Future<void> _ouvrirTache(Tache tache, {required bool large}) async {
    if (large) {
      setState(() {
        _selectionId = tache.id;
      });
      return;
    }

    final modifiee = await Navigator.of(context).push<Tache>(
      MaterialPageRoute<Tache>(
        builder: (_) => DetailTache(tache: tache, aujourdhui: DateTime.now()),
      ),
    );
    if (!mounted || modifiee == null) return;

    _remplacerTache(modifiee);
  }

  void _supprimerTache(Tache tache) {
    final index = _taches.indexWhere((element) => element.id == tache.id);

    if (index == -1) return;

    final supprimee = _taches[index];

    setState(() {
      _taches.removeAt(index);

      if (_selectionId == supprimee.id) {
        _selectionId = null;
      }
    });

    final messenger = ScaffoldMessenger.of(context);

    messenger.clearSnackBars();
    messenger.showSnackBar(
      SnackBar(
        content: Text('Tâche supprimée : ${supprimee.titre}'),
        duration: const Duration(seconds: 6),
        action: SnackBarAction(
          label: 'Annuler',
          onPressed: () {
            if (!mounted) return;

            setState(() {
              final position = index > _taches.length ? _taches.length : index;

              _taches.insert(position, supprimee);
            });
          },
        ),
      ),
    );
  }

  void _remplacerTache(Tache modifiee) {
    final index = _taches.indexWhere((element) => element.id == modifiee.id);

    if (index == -1) return;

    setState(() {
      _taches[index] = modifiee;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_chargement) {
      return Scaffold(
        appBar: AppBar(title: const Text('Mes taches')),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    if (_erreur != null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Mes taches')),
        body: Center(child: Text(_erreur!)),
      );
    }

    final statistiques = bilan(_taches);
    final restantes = statistiques.total - statistiques.faites;
    final filtrees = _taches.where((tache) {
      return switch (_filtre) {
        FiltreTaches.toutes => true,
        FiltreTaches.aFaire => !tache.faite,
        FiltreTaches.faites => tache.faite,
      };
    });
    final aujourdhui = DateTime.now();
    final visibles = trierTaches(filtrees, tri: _tri, aujourdhui: aujourdhui);
    final messageVide = switch (_filtre) {
      FiltreTaches.toutes => 'Aucune tâche',
      FiltreTaches.aFaire => 'Aucune tâche à faire',
      FiltreTaches.faites => 'Aucune tâche faite',
    };

    final tacheSelectionnee = _taches
        .where((tache) => tache.id == _selectionId)
        .firstOrNull;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Mes tâches'),
        actions: [
          PopupMenuButton<TriTaches>(
            tooltip: 'Trier',
            icon: const Icon(Icons.sort),
            initialValue: _tri,
            onSelected: (valeur) {
              setState(() {
                _tri = valeur;
              });
            },
            itemBuilder: (_) => const [
              PopupMenuItem(
                value: TriTaches.priorite,
                child: Text('Par priorité'),
              ),
              PopupMenuItem(
                value: TriTaches.echeance,
                child: Text('Par échéance'),
              ),
              PopupMenuItem(value: TriTaches.titre, child: Text('Par titre')),
            ],
          ),
        ],
      ),
      body: LayoutBuilder(
        builder: (context, contraintes) {
          final large = contraintes.maxWidth > 840;

          final panneauListe = Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(16),
                child: Text('$restantes à faire'),
              ),
              Padding(
                padding: const EdgeInsets.all(16),
                child: SegmentedButton<FiltreTaches>(
                  segments: const [
                    ButtonSegment(
                      value: FiltreTaches.toutes,
                      label: Text('Toutes'),
                    ),
                    ButtonSegment(
                      value: FiltreTaches.aFaire,
                      label: Text('À faire'),
                    ),
                    ButtonSegment(
                      value: FiltreTaches.faites,
                      label: Text('Faites'),
                    ),
                  ],
                  selected: {_filtre},
                  showSelectedIcon: false,
                  onSelectionChanged: (selection) {
                    setState(() {
                      _filtre = selection.single;
                    });
                  },
                ),
              ),
              Expanded(
                child: visibles.isEmpty
                    ? Center(child: Text(messageVide))
                    : ListView.builder(
                        padding: const EdgeInsets.only(bottom: 88),
                        itemCount: visibles.length,
                        itemBuilder: (context, index) {
                          final tache = visibles[index];
                          final groupe = groupeEcheance(
                            tache,
                            aujourdhui: aujourdhui,
                          );
                          final afficherEntete =
                              _tri == TriTaches.echeance &&
                              (index == 0 ||
                                  groupe !=
                                      groupeEcheance(
                                        visibles[index - 1],
                                        aujourdhui: aujourdhui,
                                      ));

                          return Column(
                            key: ValueKey('ligne-${tache.id}'),
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              if (afficherEntete)
                                Padding(
                                  padding: const EdgeInsets.fromLTRB(
                                    16,
                                    20,
                                    16,
                                    8,
                                  ),
                                  child: Text(
                                    libelleGroupeEcheance(groupe),
                                    style: Theme.of(context)
                                        .textTheme
                                        .titleMedium,
                                  ),
                                ),
                              Dismissible(
                                key: ValueKey('suppression-${tache.id}'),
                                direction: DismissDirection.endToStart,
                                background: Container(
                                  color: Theme.of(context)
                                      .colorScheme
                                      .errorContainer,
                                  alignment: Alignment.centerRight,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 24,
                                  ),
                                  child: Icon(
                                    Icons.delete,
                                    color: Theme.of(context)
                                        .colorScheme
                                        .onErrorContainer,
                                    semanticLabel: 'Supprimer',
                                  ),
                                ),
                                onDismissed: (_) => _supprimerTache(tache),
                                child: TuileTache(
                                  key: ValueKey(tache.id),
                                  tache: tache,
                                  aujourdhui: aujourdhui,
                                  onBasculer: () => _basculerTache(tache),
                                  onOuvrir: () =>
                                      _ouvrirTache(tache, large: large),
                                ),
                              ),
                            ],
                          );
                        },
                      ),
              ),
            ],
          );

          if (!large) {
            return panneauListe;
          }

          return Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(flex: 5, child: panneauListe),
              const VerticalDivider(width: 1),
              Expanded(
                flex: 5,
                child: tacheSelectionnee == null
                    ? const Center(child: Text('Sélectionnez une tâche'))
                    : ContenuDetailTache(
                        key: const ValueKey('panneau-detail'),
                        tache: tacheSelectionnee,
                        aujourdhui: aujourdhui,
                        onModifiee: _remplacerTache,
                      ),
              ),
            ],
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _ajouterTache,
        icon: const Icon(Icons.add),
        label: const Text('Ajouter'),
      ),
    );
  }
}
