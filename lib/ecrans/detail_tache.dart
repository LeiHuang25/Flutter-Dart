import 'package:material_ui/material_ui.dart';

import '../modele/taches.dart';
import 'formulaire_tache.dart';

import 'package:provider/provider.dart';

import '../viewmodels/taches_view_model.dart';

class DetailTache extends StatelessWidget {
  const DetailTache({
    super.key,
    required this.tacheId,
    required this.aujourdhui,
  });

  final String tacheId;
  final DateTime aujourdhui;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Détail de la tâche')),
      body: ContenuDetailTache(
        tacheId: tacheId,
        aujourdhui: aujourdhui,
        onActionTerminee: () {
          Navigator.of(context).pop();
        },
      ),
    );
  }
}

class ContenuDetailTache extends StatelessWidget {
  const ContenuDetailTache({
    super.key,
    required this.tacheId,
    required this.aujourdhui,
    this.onActionTerminee,
  });

  final String tacheId;
  final DateTime aujourdhui;
  final VoidCallback? onActionTerminee;

  Future<void> _modifier(BuildContext context, Tache tache) async {
    final modifiee = await Navigator.of(context).push<Tache>(
      MaterialPageRoute<Tache>(
        builder: (_) => FormulaireTache(id: tache.id, initiale: tache),
      ),
    );

    if (!context.mounted || modifiee == null) return;

    context.read<TachesViewModel>().remplacerLocalement(modifiee);

    onActionTerminee?.call();
  }

  Future<void> _basculer(BuildContext context) async {
    final erreur = await context.read<TachesViewModel>().basculerTache(tacheId);

    if (!context.mounted) return;

    if (erreur == null) {
      onActionTerminee?.call();
    } else {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(erreur)));
    }
  }

  Future<void> _supprimer(BuildContext context) async {
    final erreur = await context.read<TachesViewModel>().supprimerTache(
      tacheId,
    );

    if (!context.mounted) return;

    if (erreur == null) {
      onActionTerminee?.call();
    } else {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(erreur)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final tache = context.select<TachesViewModel, Tache?>(
      (vm) => vm.tacheParId(tacheId),
    );

    if (tache == null) {
      return const Center(child: Text('Tache introuvable'));
    }

    final enRetard = estEnRetard(tache, aujourdhui: aujourdhui);
    final couleurs = Theme.of(context).colorScheme;

    final enCours = context.select<TachesViewModel, bool>(
      (vm) => vm.estEnCours(tacheId),
    );

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(tache.titre, style: Theme.of(context).textTheme.headlineSmall),
          const SizedBox(height: 24),
          Text('Priorité : ${tache.priorite.libelle}'),
          const SizedBox(height: 16),
          Text(
            'Échéance : ${libelleEcheance(tache.echeance)}',
            style: TextStyle(color: enRetard ? couleurs.error : null),
          ),
          if (enRetard) ...[
            const SizedBox(height: 8),
            Text('En retard', style: TextStyle(color: couleurs.error)),
          ],
          const SizedBox(height: 16),
          Text(tache.faite ? 'État : faite' : 'État : à faire'),
          const SizedBox(height: 24),
          Text('Note', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          Text(tache.note ?? 'Aucune note'),
          const SizedBox(height: 24),
          FilledButton.icon(
            onPressed: enCours ? null : () => _basculer(context),
            icon: enCours
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : Icon(tache.faite ? Icons.undo : Icons.check),
            label: Text(
              enCours
                  ? 'Enregistrement...'
                  : tache.faite
                  ? 'Marquer à faire'
                  : 'Marquer comme faite',
            ),
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: enCours ? null : () => _modifier(context, tache),
            icon: const Icon(Icons.edit),
            label: const Text('Modifier'),
          ),
          const SizedBox(height: 12),

          OutlinedButton.icon(
            onPressed: enCours ? null : () => _supprimer(context),
            icon: const Icon(Icons.delete_outline),
            label: const Text('supprimer'),
          ),
        ],
      ),
    );
  }
}
