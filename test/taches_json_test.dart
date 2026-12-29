import 'package:flutter_test/flutter_test.dart';
import 'package:mes_taches/modele/taches.dart';

void main() {
  group('Sérialisation JSON', () {
    test('Aller-retour avec échéance et note', () {
      final originale = Tache(
        id: 't1',
        titre: 'Préparer le rapport',
        priorite: Priorite.haute,
        faite: true,
        echeance: EcheanceDate(DateTime(2027, 1, 15)),
        note: 'Vérifier les captures',
      );

      final document = tacheVersJson(originale);

      expect(document, {
        'id': 't1',
        'title': 'Préparer le rapport',
        'priority': 'high',
        'done': true,
        'due': '2027-01-15',
        'note': 'Vérifier les captures',
      });

      final lue = tacheDepuisJson(document);

      expect(lue.id, originale.id);
      expect(lue.titre, originale.titre);
      expect(lue.priorite, originale.priorite);
      expect(lue.faite, originale.faite);
      expect(lue.note, originale.note);
      expect(lue.echeance, isA<EcheanceDate>());

      final echeance = lue.echeance as EcheanceDate;

      expect(echeance.date, DateTime(2027, 1, 15));
    });

    test('Aller-retour sans échéance ni note', () {
      final originale = Tache(
        id: 't2',
        titre: 'Lire le cours',
        priorite: Priorite.normale,
      );

      final document = tacheVersJson(originale);

      expect(document.containsKey('due'), isFalse);
      expect(document.containsKey('note'), isFalse);

      final lue = tacheDepuisJson(document);

      expect(lue.id, originale.id);
      expect(lue.titre, originale.titre);
      expect(lue.priorite, originale.priorite);
      expect(lue.faite, originale.faite);
      expect(lue.echeance, isA<SansEcheance>());
      expect(lue.note, isNull);
    });

    test('Une échéance hebdomadaire est refusée', () {
      final tache = Tache(
        id: 't3',
        titre: 'Réunion hebdomadaire',
        echeance: EcheanceHebdomadaire(DateTime.monday),
      );

      expect(() => tacheVersJson(tache), throwsArgumentError);
    });
  });
}
