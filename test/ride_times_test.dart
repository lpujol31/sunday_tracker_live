import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:sunday_tracker_live/features/live/live_guardian.dart';
import 'package:sunday_tracker_live/features/live/live_status.dart';
import 'package:sunday_tracker_live/features/live/ride_log.dart';
import 'package:sunday_tracker_live/features/live/shared_rides.dart';

/// Test réel du 1er janvier 2027, téléphone immobile.
DateTime _at(int h, int m, int s) => DateTime(2027, 1, 1, h, m, s);
final _start = _at(21, 26, 9), _pause = _at(21, 41, 55), _resume = _at(21, 48, 34);
final _lastFix = _at(21, 48, 55), _asked = _at(21, 53, 34), _alerted = _at(21, 58, 34);
final _answered = _at(22, 0, 44), _end = _at(22, 1, 26);
final _paused = _resume.difference(_pause);
final _chrono = _end.difference(_start) - _paused;

String _utc(DateTime at) => at.toUtc().toIso8601String();
final _guardian = {
  'state': 'cleared', 'since': _utc(_resume), 'askedAt': _utc(_asked),
  'alertedAt': _utc(_alerted), 'clearedAt': _utc(_answered),
};
final _journal = liveJournalOf(
  checkpoints: [
    {'created_at': _pause.toIso8601String(), 'resumedAt': _resume.toIso8601String(), 'kind': 'pause'},
  ],
  guardianLog: [_guardian],
);
DateTime? _endWith(Map? rideJson) => rideEndOf(
    start: _start, rideJson: rideJson, events: [_lastFix, for (final e in _journal) e.at]);

void main() {
  group('heure d\'arrivée', () {
    test('fin réelle, et non le dernier point GPS', () {
      final end = _endWith({'durationSeconds': _chrono.inSeconds, 'pausedSeconds': _paused.inSeconds});
      expect(end, _end);
      expect(end!.difference(_start), const Duration(minutes: 35, seconds: 17));
      expect(_chrono.inMinutes, 28, reason: 'l\'en-tête affiche le chrono sans les pauses');
    });

    test('endTime l\'emporte s\'il est envoyé', () {
      expect(_endWith({'endTime': _utc(_end), 'durationSeconds': 60})!.isAtSameMomentAs(_end), isTrue);
    });

    test('à défaut, le dernier événement connu, jamais avant lui', () {
      for (final json in [null, <String, dynamic>{}, {'durationSeconds': _chrono.inSeconds},
                          {'endTime': _utc(_lastFix)}]) {
        expect(_endWith(json), _answered);
      }
    });

    test('ancienne sortie sans pausedSeconds : toujours le dernier point', () {
      final start = DateTime.utc(2026, 5, 2, 9), last = DateTime.utc(2026, 5, 2, 11, 30);
      expect(rideEndOf(start: start, rideJson: {'durationSeconds': 7200}, events: [last]), last);
      expect(rideEndOf(start: null, rideJson: null, events: [last]), last);
      expect(rideEndOf(start: null, rideJson: null, events: []), isNull);
    });

    test('journal dans l\'ordre, arrivée en dernier', () {
      final times = [_start, for (final e in _journal) e.at,
          _endWith({'durationSeconds': _chrono.inSeconds, 'pausedSeconds': _paused.inSeconds})!];
      expect(times, [_start, _pause, _resume, _alerted, _answered, _end]);
    });
  });

  group('immobilité', () {
    final gps = standstillOf([
      for (final at in [_lastFix, _pause, _start]) (at, const LatLng(42.9, 1.6)),
    ]);
    final since = stillSinceOf(standstill: gps, resumes: [_resume], now: _at(22, 0, 0));

    test('la reprise relance le décompte', () {
      expect(gps!.since, _start);
      expect(since, _resume);
      expect(durationLabel(_at(22, 0, 0).difference(since!)), '11 min');
    });

    test('reprise dans le futur ignorée, et rien sans position', () {
      expect(stillSinceOf(standstill: gps, resumes: [_at(23, 48, 34)], now: _at(22, 0, 0)), _start);
      expect(stillSinceOf(standstill: null, resumes: [_resume], now: _at(22, 0, 0)), isNull);
    });

    test('alerte : même heure que le statut, rien si la personne a bougé depuis', () {
      final alert = GuardianNotice.parse(
          {'state': 'alerted', 'since': _utc(_at(21, 50, 0)), 'alertedAt': _utc(_alerted)}, _alerted)!;
      expect(alert.stillSinceWith(since), _resume);
      expect(alert.stillSinceWith(null)!.isAtSameMomentAs(_at(21, 50, 0)), isTrue);
      expect(alert.stillSinceWith(_at(22, 5, 0)), isNull);
    });

    testWidgets('bandeau rouge', (tester) async {
      await tester.pumpWidget(MaterialApp(home: Scaffold(body: GuardianBanner(
        notice: GuardianNotice.parse(
            {'state': 'alerted', 'since': _utc(_at(21, 50, 0)), 'alertedAt': _utc(_alerted)}, _alerted)!,
        position: null, positionAt: null, stillSince: since, onOpenPosition: () {},
      ))));
      expect(find.textContaining('Immobile depuis 21:48'), findsOneWidget);
    });
  });

  test('heure de la question sous l\'alerte et sous la réponse', () {
    expect([for (final e in _journal) (e.kind, e.detail)], [
      (JournalKind.pause, null),
      (JournalKind.resume, 'Après 6 min'),
      (JournalKind.alert, 'Demandé à 21:53'),
      (JournalKind.cleared, 'Demandé à 21:53'),
    ]);
  });

  testWidgets('en-tête : « hors pauses » seulement si demandé, à 290 px', (tester) async {
    for (final without in [true, false]) {
      await tester.pumpWidget(MaterialApp(
        builder: (_, child) => MediaQuery(
            data: const MediaQueryData(textScaler: TextScaler.linear(0.5)), child: child!),
        home: Scaffold(body: Center(child: SizedBox(width: 290, child: RideNavigatorBar(
          history: SharedHistory(rides: [
            SharedRide(id: 'x', startedAt: _start, status: 'finished', name: 'Sortie · soir',
                distanceMeters: 10, duration: _chrono),
          ]),
          selectedId: 'x', withoutPauses: without, onSelect: (_) {}, onToggleList: () {}))))));
      expect(find.text('10 m · 28 min hors pauses'), without ? findsOneWidget : findsNothing);
      expect(tester.takeException(), isNull);
    }
  });
}
