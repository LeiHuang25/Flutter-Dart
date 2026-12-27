import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../modele/taches.dart';
import 'erreurs_taches.dart';

class ServiceTaches {
  ServiceTaches(this._client, this._base);

  final http.Client _client;
  final Uri _base;

  static const delai = Duration(seconds: 5);

  static const _headers = {'Content-Type': 'application/json; charset=utf-8'};

  // Gestion commune des requêtes HTTP.
  Future<http.Response> _envoyer(
    Future<http.Response> Function() requete,
    int statutAttendu,
  ) async {
    final http.Response reponse;

    try {
      reponse = await requete().timeout(delai);
    } on TimeoutException {
      throw const ErreurTransport('Délai dépassé');
    } on http.ClientException catch (e) {
      throw ErreurTransport(e.message);
    }

    final code = reponse.statusCode;

    if (code == statutAttendu) {
      return reponse;
    }

    final message = _messageErreur(reponse);

    if (code >= 400 && code < 500) {
      throw RefusService(code, message);
    }

    if (code >= 500 && code < 600) {
      throw PanneService(code, message);
    }

    throw ReponseInvalide('Statut HTTP inattendu : $code');
  }

  // Extraction du message d'erreur renvoyé par le serveur.
  String _messageErreur(http.Response reponse) {
    try {
      final Object? json = jsonDecode(utf8.decode(reponse.bodyBytes));

      if (json case {'erreur': String message}) {
        return message;
      }
    } on FormatException {
      // Un message de secours est utilisé.
    }

    return 'Erreur HTTP ${reponse.statusCode}';
  }

  // Décodage du corps HTTP.
  Object? _decoder(http.Response reponse) {
    try {
      return jsonDecode(utf8.decode(reponse.bodyBytes));
    } on FormatException {
      throw const ReponseInvalide('JSON illisible');
    }
  }

  // Conversion du JSON en objet Tache.
  Tache _lireTache(Object? json) {
    if (json is! Map<String, Object?>) {
      throw const ReponseInvalide('Document de tâche attendu');
    }

    try {
      return tacheDepuisJson(json);
    } on FormatException catch (e) {
      throw ReponseInvalide(e.message);
    } on ArgumentError {
      throw const ReponseInvalide('Valeur de tâche invalide');
    } on TypeError {
      throw const ReponseInvalide('Type de champ invalide');
    }
  }

  // GET : lire les tâches.
  Future<List<Tache>> lireTaches() async {
    final reponse = await _envoyer(
      () => _client.get(_base.resolve('taches')),
      200,
    );

    final json = _decoder(reponse);

    if (json is! List<Object?>) {
      throw const ReponseInvalide('Liste de tâches attendue');
    }

    return [for (final element in json) _lireTache(element)];
  }

  // POST : créer une tâche.
  Future<Tache> creerTache(Tache tache) async {
    final document = tacheVersJson(tache)..remove('id');

    final reponse = await _envoyer(
      () => _client.post(
        _base.resolve('taches'),
        headers: _headers,
        body: jsonEncode(document),
      ),
      201,
    );

    return _lireTache(_decoder(reponse));
  }

  // PUT : remplacer une tâche.
  Future<Tache> remplacerTache(Tache tache) async {
    final reponse = await _envoyer(
      () => _client.put(
        _base.resolve('taches/${Uri.encodeComponent(tache.id)}'),
        headers: _headers,
        body: jsonEncode(tacheVersJson(tache)),
      ),
      200,
    );

    return _lireTache(_decoder(reponse));
  }

  // DELETE : supprimer une tâche.
  Future<void> supprimerTache(String id) async {
    await _envoyer(
      () => _client.delete(_base.resolve('taches/${Uri.encodeComponent(id)}')),
      204,
    );
  }
}
