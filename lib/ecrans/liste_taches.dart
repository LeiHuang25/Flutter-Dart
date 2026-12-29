import 'package:material_ui/material_ui.dart';

import 'package:provider/provider.dart';

import '../viewmodels/taches_view_model.dart';
import '../viewmodels/etat_taches.dart';
import '../modele/taches.dart';
import '../modele/tri_taches.dart';
import '../widgets/tuile_tache.dart';
import 'detail_tache.dart';
import 'formulaire_tache.dart';

enum FiltreTaches { toutes, aFaire, faites }

class ListeTaches extends StatefulWidget {
  const ListeTaches({super.key});

  @override
  State<ListeTaches> createState() => _ListeTachesState();
}

class _ListeTachesState extends State<ListeTaches> {
  FiltreTaches _filtre = FiltreTaches.toutes;
  TriTaches _tri = TriTaches.titre;
  String? _selectionId;

  Future<void> _ajouterTache() async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => const FormulaireTache(id: 'nouvelle'),
      ),
    );
  }

  Future<void> _basculerTache(Tache tache) async {
    final erreur = await context.read<TachesViewModel>().basculerTache(
      tache.id,
    );

    if (!mounted || erreur == null) return;

    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(erreur)));
  }

  Future<void> _ouvrirTache(Tache tache, {required bool large}) async {
    if (large) {
      setState(() {
        _selectionId = tache.id;
      });

      return;
    }

    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) =>
            DetailTache(tacheId: tache.id, aujourdhui: DateTime.now()),
      ),
    );
  }

  Future<void> _supprimerTache(Tache tache) async {
    final erreur = await context.read<TachesViewModel>().supprimerTache(
      tache.id,
    );

    if (!mounted) return;

    if (erreur == null) {
      if (_selectionId == tache.id) {
        setState(() {
          _selectionId = null;
        });
      }
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(erreur ?? 'Tâche supprimée : ${tache.titre}')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<TachesViewModel>();

    switch (vm.etat) {
      case Chargement(:final tentative):
        return Scaffold(
          appBar: AppBar(title: const Text('Mes taches')),
          body: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const CircularProgressIndicator(),

                if (tentative > 0) ...[
                  const SizedBox(height: 16),
                  Text(
                    'Nouvelle tentative '
                    '$tentative/'
                    '${TachesViewModel.nombreMaxTentatives}...',
                  ),
                ],
              ],
            ),
          ),
        );

      case Echec(:final message):
        return Scaffold(
          appBar: AppBar(title: const Text('Mes taches')),
          body: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.error_outline, size: 48),
                const SizedBox(height: 16),
                Text(message),
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: () {
                    context.read<TachesViewModel>().charger();
                  },
                  child: const Text('Réessayer'),
                ),
              ],
            ),
          ),
        );

      case Vide():
      case Donnees():
        break;
    }

    final taches = vm.taches;

    final restantes = vm.nombreAFaire;
    final filtrees = taches.where((tache) {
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

    final tacheSelectionnee = taches
        .where((tache) => tache.id == _selectionId)
        .firstOrNull;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Mes tâches'),
        actions: [
          IconButton(
            tooltip: 'Actualiser',
            icon: const Icon(Icons.refresh),
            onPressed: vm.operationEnCours
                ? null
                : () {
                    context.read<TachesViewModel>().charger();
                  },
          ),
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
                              TuileTache(
                                key: ValueKey(tache.id),
                                tache: tache,
                                aujourdhui: aujourdhui,
                                onBasculer: vm.estEnCours(tache.id)
                                    ? null
                                    : () => _basculerTache(tache),
                                onOuvrir: () =>
                                    _ouvrirTache(tache, large: large),
                                onSupprimer: vm.estEnCours(tache.id)
                                    ? null
                                    : () => _supprimerTache(tache),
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
                        tacheId: tacheSelectionnee.id,
                        aujourdhui: aujourdhui,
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
