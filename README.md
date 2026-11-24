# Mes tâches — HAI912I, TP 1

Application Flutter de gestion de tâches personnelles. Les données sont chargées depuis les exemples JSON et restent en mémoire.

## Auteur

Lei Huang — 22025417 — GL, travail individuel. Université de Montpellier, Faculté des Sciences, année 2026–2027. Enseignant : Bachar Rima.

## Fonctionnalités et bonus

- Liste avec compteur global, filtres « Toutes », « À faire » et « Faites ».
- Cases à cocher, priorités, échéances et signalement des retards.
- Détail d’une tâche et changement d’état depuis le détail.
- Création par formulaire : titre obligatoire de 60 caractères au plus, note facultative de 200 caractères au plus, date non passée. Les espaces de début et de fin sont retirés.
- G1 : modification depuis le détail, dans le formulaire prérempli.
- G2 : suppression en glissant vers la gauche, puis « Annuler » dans la SnackBar.
- G3 : menu « Trier » par titre, priorité ou échéance ; regroupement par échéance.
- G4 : liste et détail côte à côte au-delà de 840 pixels ; navigation sur les écrans plus étroits.

## Structure

```text
lib/
  main.dart                    application et thème
  donnees/exemples.dart         données JSON fournies
  modele/taches.dart           modèle immuable et fonctions A1–A3
  modele/tri_taches.dart       tris et groupes d’échéance
  ecrans/liste_taches.dart     état principal, liste et navigation
  ecrans/detail_tache.dart     détail et contenu du panneau large
  ecrans/formulaire_tache.dart création, modification et validation
  widgets/tuile_tache.dart     affichage réutilisable d’une tâche
test/
  taches_test.dart             règles du modèle
  tri_taches_test.dart         tri par échéance
  widget_test.dart             démarrage, parcours demandés et bonus
```

La liste complète appartient au `State` de `ListeTaches`. Le compteur, les tâches visibles et le détail sélectionné sont calculés à partir de cette liste. Les modifications remplacent une tâche par son identifiant, même sous un filtre.

## Environnement

- Windows 11, build 26300.9974.
- Flutter 3.50.1 stable ; Dart 3.14.0.
- VS Code, extensions Dart et Flutter 3.146.0 ; version de l’éditeur non relevée.
- Chrome pour le Web ; Android Studio et émulateur Medium Phone API 36.1, x86_64 pour Android.
- Dépendances : Flutter et `material_ui`. Développement : `flutter_test` et `flutter_lints`.

## Installation et lancement

Installer Flutter, Git et Chrome. Pour Android, installer le SDK et les outils dans Android Studio, puis démarrer un émulateur. Vérifier l’installation avec `flutter doctor`.

Extraire le projet dans un chemin simple, sans accents ni virgules sous Windows, et ouvrir le dossier contenant `pubspec.yaml`.

```powershell
# Seulement si les dossiers web/ et android/ ne sont pas fournis :
flutter create --platforms=web,android .
flutter pub get
flutter run -d chrome
```

Pour Android, relever l’identifiant dans `flutter devices`, puis lancer :

```powershell
flutter run -d emulator-5554
```

Remplacer `emulator-5554` par l’identifiant affiché. Dans le terminal : `r` recharge à chaud et conserve l’état, `R` redémarre et recharge les exemples, `q` arrête l’application.

## Vérification

```powershell
dart format lib test
flutter analyze
flutter test
flutter build web
flutter build apk --debug
```

La dernière commande nécessite la chaîne Android. La sortie Web est dans `build/web/`, l’APK dans `build/app/outputs/flutter-apk/app-debug.apk`. Les dossiers générés et les caches ne sont pas des sources à rendre.

## Limites

- Pas de persistance ni de service réseau : les changements sont perdus au redémarrage.
- Le formulaire propose une date ou aucune échéance ; il conserve une échéance hebdomadaire existante si elle n’est pas modifiée.
- En modification, une ancienne date passée peut rester inchangée ; une nouvelle date passée est refusée.
- Le tri utilise `String.compareTo`, sans collation française. Une sélection peut rester visible dans le panneau de détail quand le filtre masque sa ligne.

## Liens et aide utilisée

- Dépôt : https://github.com/LeiHuang25/HAI912I-TP1-flutter
- Vidéo : lien à ajouter après enregistrement.

OpenAI Codex a été utilisé pour les explications, des propositions de code et de tests, le diagnostic des erreurs et la rédaction. Le modèle exact de chaque échange n’a pas été relevé. Les propositions ont été vérifiées avec le sujet, l’analyse statique et les tests.
