# Mes tâches — HAI912I, TP 2

Application Flutter de gestion de tâches personnelles
connectée à un service REST.

Université de Montpellier — Faculté des Sciences
Année universitaire 2026–2027
Enseignant : Bachar Rima

## Auteur

Lei Huang — 22025417 — GL.

## Fonctionnalités

- Chargement asynchrone des tâches depuis un service REST.
- Quatre états : chargement, vide, données et échec.
- Actualisation de la liste et nouvelle tentative en cas d'erreur.
- Création distante d'une tâche (POST).
- Modification de l'état d'une tâche (PUT).
- Suppression distante d'une tâche (DELETE).
- Filtres, tri et compteur des tâches à faire.
- Synchronisation de la liste et du détail.
- Gestion des erreurs de transport, des refus HTTP,
  des pannes du serveur et des réponses invalides.
- Tests automatisés sans réseau.
- Nouvelle tentative automatique des lectures avec un délai exponentiel.
- Mise à jour optimiste de la coche avec retour arrière en cas d'échec.
- Modification complète d'une tâche par PUT depuis le formulaire pré-rempli.

## Architecture

L'application sépare les responsabilités en quatre couches :

Vue → ViewModel → Dépôt → Service HTTP

Le ViewModel constitue la source de vérité partagée.
Provider assure l'injection des dépendances et la notification
des modifications aux widgets.

## Organisation du projet

- lib/donnees/ : configuration, service HTTP, dépôt et erreurs.
- lib/modele/ : modèle Tache, sérialisation JSON et tri.
- lib/viewmodels/ : état asynchrone et logique applicative.
- lib/ecrans/ : liste, détail et formulaire.
- lib/widgets/ : composants réutilisables.
- test/ : tests unitaires et tests de widgets.
- test/support/ : faux dépôt pour les tests.

## Technologies

- Flutter / Dart
- material_ui : composants de l'interface
- http : communication HTTP
- provider : injection de dépendances et gestion d'état
- flutter_test : tests unitaires et tests de widgets

## Environnement

- Système : Windows 11
- IDE : Visual Studio Code 1.151.1 (x64)
- Extensions : Flutter et Dart
- Flutter : 3.50.4 stable
- Dart : 3.14.4
- DevTools : 2.61.0
- Plateforme testée : Chrome (Web)

## Installation

Cloner le dépôt :

```powershell
git clone -b tp2 https://github.com/LeiHuang25/Flutter-Dart.git
cd Flutter-Dart
```

Si les dossiers de plateforme ne sont pas fournis :

```powershell
flutter create --platforms=web,android .
```

Installer les dépendances :

```powershell
flutter pub get
```

## Lancement du service REST

Le service REST fourni par l'enseignant doit être extrait
dans un dossier distinct du projet Flutter.

Depuis le dossier serveur_taches :

```powershell
dart pub get
dart run bin/serveur_taches.dart
```

L'adresse par défaut est :

http://localhost:8080/

## Lancement de l'application

Depuis le projet Flutter :

```powershell
flutter run -d chrome
```

Pour utiliser un autre port, lancer le serveur :

```powershell
dart run bin/serveur_taches.dart --port 8081
```

Puis lancer Flutter :

```powershell
flutter run -d chrome --dart-define=TACHES_URL=http://localhost:8081/
```

Sur un émulateur Android, l'adresse du service est
http://10.0.2.2:8080/. Une configuration HTTP spécifique
au mode debug peut être nécessaire.

## Tests et qualité

Les tests automatisés ne nécessitent ni serveur réel
ni accès réseau.

```powershell
dart format lib test
flutter analyze
flutter test
flutter build web
```

Les tests couvrent :

- Le modèle Tache et la sérialisation JSON.
- Le service HTTP avec MockClient.
- Les erreurs HTTP et les erreurs de transport.
- Le ViewModel avec un faux dépôt.
- Les transitions d'état.
- Les opérations confirmées par le service.
- Le bouton Réessayer.
- Les interactions des widgets.
- Les nouvelles tentatives automatiques.
- La mise à jour optimiste et le retour arrière.
- La modification complète d'une tâche.

## Limites

- Les données du serveur sont conservées en mémoire.
  Le redémarrage du serveur réinitialise les tâches.
- Les échéances hebdomadaires ne sont pas prises en charge
  par le service REST.
- Android n'a pas été validé dans le cadre du TP 2.

## Liens

- Dépôt Git :
  https://github.com/LeiHuang25/Flutter-Dart/tree/tp2

- Vidéo de démonstration : à compléter.

## Utilisation de l'intelligence artificielle

ChatGPT / OpenAI Codex a été utilisé pour expliquer les notions,
proposer des exemples de code et de tests, analyser les erreurs
et accompagner la rédaction du rapport.

Les propositions ont été adaptées au projet et vérifiées
par l'analyse statique, les tests automatisés et les essais
avec le service REST fourni.