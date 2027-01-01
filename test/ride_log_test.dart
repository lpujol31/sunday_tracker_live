import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sunday_tracker_live/features/live/ride_log.dart';

Map<String, dynamic> _point(String at, {String? kind, String? note, String? resumedAt}) =>
    {'created_at': at, 'kind': kind, 'comment': note, 'resumedAt': resumedAt};

final _checkpoints = [
  _point('2027-01-01T10:10:00', kind: 'memo', note: 'Point de vue'),
  _point('2027-01-01T10:30:00', kind: 'pause', note: 'Pause 10:30', resumedAt: '2027-01-01T10:42:00'),
];
String _utc(int h, int m) => DateTime(2027, 1, 1, h, m).toUtc().toIso8601String();

List<String> _titles(List<JournalEntry> journal) => [for (final e in journal) e.title];

void main() {
  test('ancienne sortie : points, pause et reprise, dans l\'ordre', () {
    final journal = liveJournalOf(checkpoints: _checkpoints);
    expect(journal.map((e) => e.kind),
        [JournalKind.memo, JournalKind.pause, JournalKind.resume]);
    expect(journal.map((e) => e.number), [1, 2, null]);
  });

  test('événements mêlés aux points, sans inquiéter pour le réseau', () {
    final journal = liveJournalOf(
      checkpoints: _checkpoints,
      guardianLog: [
        {'state': 'answered', 'answer': 'ok', 'askedAt': _utc(11, 0), 'answeredAt': _utc(11, 2)},
        {'state': 'alerted', 'askedAt': _utc(12, 0), 'alertedAt': _utc(12, 5), 'smsSent': 2, 'smsFailed': 0},
      ],
      events: [
        {'type': 'offline', 'from': _utc(10, 15), 'to': _utc(10, 25)},
        {'type': 'offline', 'from': _utc(13, 0)},
      ],
    );
    expect(_titles(journal).sublist(1, 2), ['De nouveau connecté']);
    expect(_titles(journal).sublist(4), ['A confirmé que tout va bien', 'Alerte : aucune réponse']);
    expect(journal[4].detail, 'Demandé à 11:00');
    expect(journal.last.detail, isNull, reason: 'l\'alerte ne change pas');
    expect(journal.where((e) => e.tone == JournalTone.alert).length, 1);
    expect(journal.any((e) => '${e.detail}'.contains('SMS')), isFalse);
  });

  test('dernière position rangée à son heure, pas toujours en bas', () {
    final journal = liveJournalOf(checkpoints: const [], guardianLog: [
      {'state': 'asking', 'askedAt': _utc(11, 31)},
    ]);
    expect(lastPositionRank(journal, DateTime(2027, 1, 1, 11, 29)), 0);
    expect(lastPositionRank(journal, DateTime(2027, 1, 1, 11, 40).toUtc()), 1);
    expect(lastPositionRank(journal, null), 1);
  });

  test('heure de la question sous la réponse, rien si elle manque', () {
    String? detail(Map<String, dynamic> g) =>
        liveJournalOf(checkpoints: const [], guardianLog: [g]).last.detail;
    expect(detail({'state': 'cleared', 'askedAt': _utc(12, 0), 'alertedAt': _utc(12, 5),
                   'clearedAt': _utc(12, 9)}), 'Demandé à 12:00');
    expect(detail({'state': 'answered', 'answer': 'moved', 'askedAt': _utc(12, 0),
                   'answeredAt': _utc(12, 2)}), 'Demandé à 12:00');
    expect(detail({'state': 'answered', 'answer': 'ok', 'answeredAt': _utc(12, 2)}), isNull);
  });

  test('une pause pendant la question ne confirme rien', () {
    final journal = liveJournalOf(checkpoints: const [], guardianLog: [
      {'state': 'answered', 'answer': 'paused', 'askedAt': _utc(11, 0), 'answeredAt': _utc(11, 2)},
    ]);
    expect(journal, isEmpty);
  });

  test('filtres : une pause est un événement', () {
    final journal = liveJournalOf(checkpoints: _checkpoints);
    expect(journal.where(JournalFilter.points.accepts).length, 1);
    expect(journal.where(JournalFilter.events.accepts).length, 2);
    expect(JournalFilterBar.isUseful(journal), isTrue);
    expect(JournalFilterBar.isUseful(journal.take(1).toList()), isFalse);
  });

  testWidgets('barre de filtres : tient à 320 px', (tester) async {
    tester.view
      ..physicalSize = const Size(320, 568)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    JournalFilter? chosen;
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: JournalFilterBar(
                selected: JournalFilter.all, onSelect: (f) => chosen = f))));
    await tester.tap(find.text('Événements'));
    expect(chosen, JournalFilter.events);
    expect(tester.takeException(), isNull);
  });
}
