import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:mes_taches/donnees/erreurs_taches.dart';
import 'package:mes_taches/donnees/service_taches.dart';
import 'package:mes_taches/modele/taches.dart';

ServiceTaches creerService(
  Future<http.Response> Function(http.Request) handler,
) {
  final client = MockClient(handler);

  addTearDown(client.close);

  return ServiceTaches(client, Uri.parse('http://test.invalid/'));
}

http.Response reponseJson(Object? contenu, int code) {
  return http.Response.bytes(
    utf8.encode(jsonEncode(contenu)),
    code,
    headers: {'content-type': 'application/json; charset=utf-8'},
  );
}

Tache exemple() =>
    Tache(id: 't1', titre: 'Réviser le CM 02', priorite: Priorite.haute);

void main() {
  group('Service HTTP', () {
    test('GET retourne une liste de tâches typées', () async {
      final service = creerService((requete) async {
        expect(requete.method, 'GET');
        expect(requete.url.path, '/taches');

        return reponseJson([
          {
            'id': 't1',
            'title': 'Réviser le CM 02',
            'priority': 'high',
            'done': false,
          },
        ], 200);
      });

      final taches = await service.lireTaches();

      expect(taches, hasLength(1));
      expect(taches.first.id, 't1');
      expect(taches.first.titre, 'Réviser le CM 02');
      expect(taches.first.priorite, Priorite.haute);
      expect(taches.first.faite, isFalse);
    });

    test('GET accepte une liste vide', () async {
      final service = creerService((_) async => reponseJson([], 200));

      expect(await service.lireTaches(), isEmpty);
    });

    test('404 produit un RefusService avec son message', () async {
      final service = creerService(
        (_) async => reponseJson({'erreur': 'Tâche introuvable'}, 404),
      );

      await expectLater(
        service.remplacerTache(exemple()),
        throwsA(
          isA<RefusService>()
              .having((e) => e.code, 'code', 404)
              .having((e) => e.message, 'message', 'Tâche introuvable'),
        ),
      );
    });

    test('500 produit une PanneService avec son message', () async {
      final service = creerService(
        (_) async => reponseJson({'erreur': 'Panne simulée'}, 500),
      );

      await expectLater(
        service.lireTaches(),
        throwsA(
          isA<PanneService>()
              .having((e) => e.code, 'code', 500)
              .having((e) => e.message, 'message', 'Panne simulée'),
        ),
      );
    });

    test('Un JSON tronqué produit une ReponseInvalide', () async {
      final service = creerService((_) async => http.Response('[{"id":', 200));

      await expectLater(service.lireTaches(), throwsA(isA<ReponseInvalide>()));
    });

    test('Un objet à la place de la liste est refusé', () async {
      final service = creerService((_) async => reponseJson({'id': 't1'}, 200));

      await expectLater(service.lireTaches(), throwsA(isA<ReponseInvalide>()));
    });

    test('Une priorité hors contrat est refusée', () async {
      final service = creerService(
        (_) async => reponseJson([
          {'id': 't1', 'title': 'Réviser', 'priority': 'urgent', 'done': false},
        ], 200),
      );

      await expectLater(service.lireTaches(), throwsA(isA<ReponseInvalide>()));
    });

    test('ClientException devient ErreurTransport', () async {
      final service = creerService((_) async {
        throw http.ClientException('Connexion impossible');
      });

      await expectLater(
        service.lireTaches(),
        throwsA(
          isA<ErreurTransport>().having(
            (e) => e.message,
            'message',
            'Connexion impossible',
          ),
        ),
      );
    });

    test('POST envoie la tâche sans identifiant', () async {
      final service = creerService((requete) async {
        expect(requete.method, 'POST');
        expect(requete.url.path, '/taches');

        final document = Map<String, Object?>.from(
          jsonDecode(utf8.decode(requete.bodyBytes)) as Map,
        );

        expect(document.containsKey('id'), isFalse);
        expect(document['title'], 'Réviser le CM 02');
        expect(document['priority'], 'high');
        expect(document['done'], isFalse);

        return reponseJson({...document, 'id': 't7'}, 201);
      });

      final resultat = await service.creerTache(exemple());

      expect(resultat.id, 't7');
      expect(resultat.titre, 'Réviser le CM 02');
      expect(resultat.priorite, Priorite.haute);
    });

    test('POST 400 produit un RefusService', () async {
      final service = creerService(
        (_) async => reponseJson({'erreur': 'Titre refusé'}, 400),
      );

      await expectLater(
        service.creerTache(exemple()),
        throwsA(
          isA<RefusService>()
              .having((e) => e.code, 'code', 400)
              .having((e) => e.message, 'message', 'Titre refusé'),
        ),
      );
    });

    test('PUT envoie et retourne la tâche modifiée', () async {
      final service = creerService((requete) async {
        expect(requete.method, 'PUT');
        expect(requete.url.path, '/taches/t1');

        final document =
            jsonDecode(utf8.decode(requete.bodyBytes)) as Map<String, dynamic>;

        expect(document['id'], 't1');
        expect(document['done'], isTrue);

        return reponseJson(document, 200);
      });

      final resultat = await service.remplacerTache(
        exemple().copyWith(faite: true),
      );

      expect(resultat.faite, isTrue);
    });

    test('DELETE accepte une réponse 204 sans corps', () async {
      final service = creerService((requete) async {
        expect(requete.method, 'DELETE');
        expect(requete.url.path, '/taches/t1');

        return http.Response('', 204);
      });

      await expectLater(service.supprimerTache('t1'), completes);
    });
  });
}
