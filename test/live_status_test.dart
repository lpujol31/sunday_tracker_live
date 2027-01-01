import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:sunday_tracker_live/features/live/live_status.dart';

const _m = Duration(minutes: 1);
final _now = DateTime.utc(2027, 1, 1, 12);
DateTime _ago(num minutes) => _now.subtract(_m * minutes);

/// Point à [meters] au nord du lieu d'arrêt.
LatLng _at(double meters) => LatLng(42.9 + meters / 111195, 1.6);

/// Roule jusqu'à [until] (minutes avant maintenant), un point toutes les 15 s,
/// 60 m entre deux points, et finit au lieu d'arrêt.
List<(DateTime, LatLng)> _ride({num until = 0, int points = 40}) => [
  for (var i = 0; i < points; i++) (_ago(until + i * .25), _at(-60.0 * i)),
];

LiveState _state(
  List<(DateTime, LatLng)> fixes, {
  String status = 'in_progress',
  num? reported,
  List<num> pauseEvents = const [],
  num loaded = 0,
}) => liveStateOf(
  status: status,
  lastContact: lastContactOf(
      lastFix: fixes.firstOrNull?.$1,
      pauseEvents: pauseEvents.map(_ago),
      reported: reported == null ? null : _ago(reported),
      now: _now),
  reportsContact: reported != null,
  standstill: standstillOf(fixes),
  loadedAt: _ago(loaded),
  now: _now,
);

void main() {
  for (final reported in [null, .5]) {
    group(reported == null ? 'sans last_contact_at' : 'avec last_contact_at', () {
      test('en mouvement', () {
        expect(_state(_ride(until: .5), reported: reported), LiveState.moving);
      });
      test('à l\'arrêt après 2 min sans déplacement', () {
        expect(_state(_ride(until: 1.9), reported: reported), LiveState.moving);
        expect(_state(_ride(until: 2), reported: reported), LiveState.stopped);
        expect(_state(_ride(until: 4), reported: reported), LiveState.stopped);
      });
      test('en cours au départ, avant tout déplacement', () {
        expect(_state([(_ago(.2), _at(4)), (_ago(1), _at(0))], reported: reported),
            LiveState.inProgress);
      });
      test('en pause', () {
        expect(_state(_ride(until: 3), status: 'paused', pauseEvents: [3], reported: reported),
            LiveState.paused);
      });
      test('terminé, même sans contact depuis longtemps', () {
        expect(_state(_ride(until: 300), status: 'finished', reported: reported),
            LiveState.finished);
        expect(_state(const [], status: 'finished', reported: reported), LiveState.finished);
      });
      test('statut inconnu', () {
        expect(_state(_ride(), status: 'unknown', reported: reported), LiveState.unknown);
      });
    });
  }

  group('silence du téléphone', () {
    test('5 min : rouge si le téléphone transmet ses contacts, orange sinon', () {
      for (final status in ['in_progress', 'paused']) {
        expect(_state(_ride(until: 6), status: status, reported: 5), LiveState.noSignal);
        expect(_state(_ride(until: 5), status: status), LiveState.noNews);
      }
      expect(_state(_ride(until: 6), reported: 4.9), LiveState.stopped);
    });

    test('immobile et connecté 10 min', () {
      expect(_state(_ride(until: 10), reported: 1), LiveState.stopped);
      expect(_state(_ride(until: 10)), LiveState.noNews);
    });

    test('pause longue', () {
      expect(_state(_ride(until: 40), status: 'paused', pauseEvents: [40], reported: 1),
          LiveState.paused);
      expect(_state(_ride(until: 40), status: 'paused', pauseEvents: [40]), LiveState.noNews);
    });

    test('pause récente après 10 min d\'immobilité : le contact est la pause', () {
      expect(_state(_ride(until: 10), status: 'paused', pauseEvents: [1]), LiveState.paused);
    });

    test('reprise sans bouger', () {
      for (final reported in [null, .5]) {
        expect(_state(_ride(until: 20), pauseEvents: [19, 1], reported: reported),
            LiveState.stopped);
      }
      expect(_state(_ride(until: 20), pauseEvents: [19, 6]), LiveState.noNews);
      expect(_state(_ride(until: 20), pauseEvents: [19, 6], reported: 6), LiveState.noSignal);
    });

    test('coupure puis retour du réseau', () {
      final before = _ride(until: 8);
      expect(_state(before, reported: 8), LiveState.noSignal);
      // Le téléphone répond de nouveau avant l'envoi des points en attente…
      expect(_state(before, reported: 0), LiveState.stopped);
      // … puis ceux-ci arrivent, avec leur heure GPS.
      expect(_state(_ride(points: 80), reported: 0), LiveState.moving);
      expect(_state(before), LiveState.noNews);
      expect(_state(_ride(points: 80)), LiveState.moving);
    });
  });

  test('page non actualisée : le silence n\'est pas imputé au téléphone', () {
    for (final reported in [null, 6]) {
      for (final status in ['in_progress', 'paused']) {
        expect(_state(_ride(until: 6), status: status, reported: reported, loaded: 3),
            LiveState.outdated);
      }
    }
    // L'intervalle le plus long (60 s) ne suffit pas à la déclarer périmée.
    expect(_state(_ride(until: 1), reported: 1, loaded: 1), LiveState.moving);
    expect(_state(_ride(until: 6), status: 'finished', loaded: 60), LiveState.finished);
    expect(signalLevelOf(LiveState.outdated, _m * 6), SignalLevel.undetermined);
  });

  group('déplacement réel', () {
    test('les petits écarts du GPS ne comptent pas', () {
      final drift = [for (var i = 0; i < 20; i++) (_ago(i * .5), _at(i.isEven ? 12 : -8))];
      final fixes = [...drift, ..._ride(until: 10)];
      expect(_state(fixes), LiveState.stopped);
      expect(standstillOf(fixes)!.since, _ago(10));
    });

    test('un point aberrant isolé non plus', () {
      final fixes = [(_ago(.5), _at(3)), (_ago(1), _at(80)), (_ago(1.5), _at(0)),
                     ..._ride(until: 6)];
      expect(_state(fixes), LiveState.stopped);
    });

    test('une marche lente compte', () {
      // 2 km/h, un point tous les 5 m.
      final fixes = [for (var i = 0; i < 40; i++) (_ago(i * .15), _at(-5.0 * i))];
      expect(_state(fixes), LiveState.moving);
    });
  });

  group('dernier contact', () {
    DateTime? contact({num? fix, List<num> pauses = const [], num? reported}) => lastContactOf(
        lastFix: fix == null ? null : _ago(fix), pauseEvents: pauses.map(_ago),
        reported: reported == null ? null : _ago(reported), now: _now);

    test('le plus récent l\'emporte', () {
      expect(contact(fix: 3, pauses: [9, 2], reported: 4), _ago(2));
      expect(contact(fix: 3, pauses: [9], reported: 1), _ago(1));
      expect(contact(fix: 1, pauses: [9], reported: 4), _ago(1));
      expect(contact(), isNull);
    });

    test('une pause écrite dans un autre fuseau ne masque pas une coupure', () {
      expect(contact(fix: 7, pauses: [-60]), _ago(7));
    });
  });

  test('l\'indicateur de signal ne contredit jamais le statut', () {
    expect(signalLevelOf(LiveState.noSignal, _m * 6), SignalLevel.lost);
    expect(signalLevelOf(LiveState.noNews, _m * 6), SignalLevel.undetermined);
    // Un contact toutes les 2 min, lu avec 30 s de retard, reste un bon signal.
    expect(signalLevelOf(LiveState.stopped, const Duration(seconds: 150)), SignalLevel.good);
    expect(signalLevelOf(LiveState.paused, _m * 4), SignalLevel.weak);
  });

  test('batterie faible sous 15 %', () {
    expect(isLowBattery(7), isTrue);
    expect(isLowBattery(14), isTrue);
    expect(isLowBattery(15), isFalse);
    expect(isLowBattery(null), isFalse);
  });

  test('âge de la position', () {
    expect(positionAgeLabel(const Duration(seconds: -20)), 'à l\'instant');
    expect(positionAgeLabel(const Duration(seconds: 45)), 'il y a 45 s');
    expect(positionAgeLabel(const Duration(minutes: 2, seconds: 50)), 'il y a 2 min');
    expect(positionAgeLabel(const Duration(hours: 1, minutes: 5)), 'il y a 1 h 05');
    expect(positionAgeLabel(const Duration(days: 2, hours: 3)), 'il y a 2 j');
  });
}
