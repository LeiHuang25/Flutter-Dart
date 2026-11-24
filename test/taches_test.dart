import 'package:flutter_test/flutter_test.dart';
import 'package:mes_taches/modele/taches.dart';

void main() {
  test('convertit les priorités reconnues et refuse les autres codes', () {
    expect(prioriteDepuisCode('low'), Priorite.basse);
    expect(prioriteDepuisCode('normal'), Priorite.normale);
    expect(prioriteDepuisCode('high'), Priorite.haute);
    expect(prioriteDepuisCode('urgent'), isNull);
    expect(prioriteDepuisCode('High'), isNull);
    expect(prioriteDepuisCode(''), isNull);
  });

  test('une tâche utilise les valeurs par défaut du sujet', () {
    final tache = Tache(id: 't1', titre: 'Lire');
    expect(tache.priorite, Priorite.normale);
    expect(tache.echeance, isA<SansEcheance>());
    expect(tache.note, isNull);
    expect(tache.faite, isFalse);
  });

  test('refuse un identifiant, un titre ou un jour hebdomadaire invalide', () {
    expect(() => Tache(id: '', titre: 'Lire'), throwsArgumentError);
    expect(() => Tache(id: 't1', titre: '   '), throwsArgumentError);
    expect(() => EcheanceHebdomadaire(0), throwsArgumentError);
    expect(() => EcheanceHebdomadaire(8), throwsArgumentError);
  });

  test('une échéance datée ne conserve que la date civile', () {
    expect(
      EcheanceDate(DateTime(2026, 12, 1, 15, 30)).date,
      DateTime(2026, 12, 1),
    );
  });

  test('copyWith conserve l’identité et ne modifie pas l’originale', () {
    final originale = Tache(id: 't1', titre: 'Lire', note: 'Chapitre 1');
    final date = EcheanceDate(DateTime(2026, 12, 1));
    final modifiee = originale.copyWith(
      titre: 'Lire Dart',
      priorite: Priorite.haute,
      echeance: date,
      note: 'Chapitre 2',
      faite: true,
    );
    expect(modifiee.id, originale.id);
    expect(modifiee.titre, 'Lire Dart');
    expect(modifiee.priorite, Priorite.haute);
    expect(modifiee.echeance, same(date));
    expect(modifiee.note, 'Chapitre 2');
    expect(modifiee.faite, isTrue);
    expect(originale.titre, 'Lire');
    expect(originale.priorite, Priorite.normale);
    expect(originale.echeance, isA<SansEcheance>());
    expect(originale.note, 'Chapitre 1');
    expect(originale.faite, isFalse);
    final sansNote = modifiee.copyWith(supprimerNote: true);
    expect(sansNote.note, isNull);
    expect(sansNote.titre, modifiee.titre);
    expect(sansNote.priorite, modifiee.priorite);
    expect(sansNote.echeance, same(date));
    expect(sansNote.faite, isTrue);
    expect(modifiee.note, 'Chapitre 2');
    expect(
      modifiee.copyWith(echeance: const SansEcheance()).echeance,
      isA<SansEcheance>(),
    );
  });

  group('tacheDepuisJson', () {
    Map<String, Object?> document() => {
      'id': 't1',
      'title': 'Lire Dart',
      'priority': 'high',
      'done': false,
    };

    test('lit un document sans échéance ni note', () {
      final tache = tacheDepuisJson(document());
      expect(tache.id, 't1');
      expect(tache.titre, 'Lire Dart');
      expect(tache.priorite, Priorite.haute);
      expect(tache.faite, isFalse);
      expect(tache.echeance, isA<SansEcheance>());
      expect(tache.note, isNull);
    });

    test('lit un document avec une échéance et une note', () {
      final tache = tacheDepuisJson(
        document()
          ..['due'] = '2026-12-01'
          ..['note'] = 'Chapitre 1'
          ..['done'] = true,
      );
      expect((tache.echeance as EcheanceDate).date, DateTime(2026, 12, 1));
      expect(tache.note, 'Chapitre 1');
      expect(tache.faite, isTrue);
    });

    test('accepte les champs facultatifs nuls et ignore les autres clés', () {
      final tache = tacheDepuisJson(
        document()
          ..['due'] = null
          ..['note'] = null
          ..['autre'] = 42,
      );
      expect(tache.id, 't1');
      expect(tache.echeance, isA<SansEcheance>());
      expect(tache.note, isNull);
    });

    test('refuse une clé obligatoire absente', () {
      for (final cle in ['id', 'title', 'priority', 'done']) {
        expect(
          () => tacheDepuisJson(document()..remove(cle)),
          throwsFormatException,
          reason: cle,
        );
      }
    });

    test('refuse un mauvais type pour chaque champ obligatoire', () {
      for (final cle in ['id', 'title', 'priority', 'done']) {
        expect(
          () => tacheDepuisJson(document()..[cle] = 42),
          throwsFormatException,
          reason: cle,
        );
      }
    });

    test('refuse un identifiant ou un titre vide', () {
      for (final cle in ['id', 'title']) {
        expect(
          () => tacheDepuisJson(document()..[cle] = ''),
          throwsFormatException,
          reason: cle,
        );
      }
    });

    test('refuse une priorité inconnue', () {
      expect(
        () => tacheDepuisJson(document()..['priority'] = 'urgent'),
        throwsFormatException,
      );
    });

    test('refuse une échéance mal typée, illisible ou inexistante', () {
      for (final valeur in [42, 'demain', '2026-02-30']) {
        expect(
          () => tacheDepuisJson(document()..['due'] = valeur),
          throwsFormatException,
          reason: '$valeur',
        );
      }
    });

    test('refuse une note qui n’est pas une chaîne', () {
      expect(
        () => tacheDepuisJson(document()..['note'] = 42),
        throwsFormatException,
      );
    });
  });

  test('décrit les trois formes d’échéance', () {
    expect(libelleEcheance(const SansEcheance()), 'sans échéance');
    expect(
      libelleEcheance(EcheanceDate(DateTime(2026, 12, 1))),
      'pour le 1/12',
    );
    expect(libelleEcheance(EcheanceHebdomadaire(6)), 'chaque samedi');
  });

  test('le retard dépend de la date civile et de l’état de la tâche', () {
    final aujourdHui = DateTime(2026, 12, 2, 18);
    final veille = Tache(
      id: 't1',
      titre: 'Lire',
      echeance: EcheanceDate(DateTime(2026, 12, 1)),
    );
    final memeJour = veille.copyWith(
      echeance: EcheanceDate(DateTime(2026, 12, 2, 8)),
    );
    expect(estEnRetard(veille, aujourdhui: aujourdHui), isTrue);
    expect(estEnRetard(memeJour, aujourdhui: aujourdHui), isFalse);
    expect(
      estEnRetard(veille.copyWith(faite: true), aujourdhui: aujourdHui),
      isFalse,
    );
    expect(
      estEnRetard(
        veille.copyWith(echeance: const SansEcheance()),
        aujourdhui: aujourdHui,
      ),
      isFalse,
    );
    expect(
      estEnRetard(
        veille.copyWith(echeance: EcheanceHebdomadaire(1)),
        aujourdhui: aujourdHui,
      ),
      isFalse,
    );
  });

  test('bilan compte les tâches faites et accepte une collection vide', () {
    expect(bilan([]), (faites: 0, total: 0));
    expect(
      bilan([
        Tache(id: 't1', titre: 'Lire', faite: true),
        Tache(id: 't2', titre: 'Écrire'),
      ]),
      (faites: 1, total: 2),
    );
  });

  test('aFaire filtre, trie et laisse la collection reçue intacte', () {
    final taches = [
      Tache(id: 'courses', titre: 'Courses', priorite: Priorite.basse),
      Tache(id: 'dentiste', titre: 'Dentiste'),
      Tache(id: 'passeport', titre: 'Passeport', priorite: Priorite.haute),
      Tache(
        id: 'installer',
        titre: 'Installer',
        priorite: Priorite.haute,
        faite: true,
      ),
      Tache(id: 'banque', titre: 'Banque'),
    ];
    final avant = List<Tache>.of(taches);
    final resultat = aFaire(taches);
    expect(resultat.map((t) => t.id), [
      'passeport',
      'banque',
      'dentiste',
      'courses',
    ]);
    expect(aFaire(taches, auMoins: Priorite.normale).map((t) => t.id), [
      'passeport',
      'banque',
      'dentiste',
    ]);
    expect(taches, orderedEquals(avant));
    expect(resultat, isNot(same(taches)));
  });
}
