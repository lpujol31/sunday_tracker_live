import 'package:flutter_test/flutter_test.dart';
import 'package:sunday_tracker_live/features/live/live_status.dart';

void main() {
  final now = DateTime.utc(2027, 1, 1, 12);
  LiveState state(String status, Duration? age) => liveStateOf(
      status: status, lastFix: age == null ? null : now.subtract(age), now: now);

  group('statut du direct', () {
    test('position récente', () {
      expect(state('in_progress', const Duration(seconds: 40)), LiveState.moving);
      expect(state('in_progress', const Duration(minutes: 3)), LiveState.inProgress);
      expect(state('paused', const Duration(minutes: 2)), LiveState.paused);
    });

    test('sans position récente : plus de signal, jamais « en pause »', () {
      for (final status in ['in_progress', 'paused']) {
        expect(state(status, kSignalLostAfter), LiveState.noSignal);
        expect(state(status, const Duration(minutes: 10)), LiveState.noSignal);
      }
      expect(state('paused', kSignalLostAfter - const Duration(seconds: 1)), LiveState.paused);
    });

    test('sortie terminée, quel que soit l\'âge de la position', () {
      expect(state('finished', const Duration(seconds: 5)), LiveState.finished);
      expect(state('finished', const Duration(days: 3)), LiveState.finished);
      expect(state('finished', null), LiveState.finished);
    });

    test('statut ou position inconnus', () {
      expect(state('unknown', Duration.zero), LiveState.unknown);
      expect(state('in_progress', null), LiveState.unknown);
    });

    test('téléphone en avance sur le navigateur', () {
      expect(state('in_progress', const Duration(seconds: -20)), LiveState.moving);
      expect(positionAgeLabel(const Duration(seconds: -20)), 'à l\'instant');
    });
  });

  test('batterie faible sous 15 %', () {
    expect(isLowBattery(7), isTrue);
    expect(isLowBattery(14), isTrue);
    expect(isLowBattery(15), isFalse);
    expect(isLowBattery(null), isFalse);
  });

  test('âge de la position', () {
    expect(positionAgeLabel(const Duration(seconds: 45)), 'il y a 45 s');
    expect(positionAgeLabel(const Duration(minutes: 2, seconds: 50)), 'il y a 2 min');
    expect(positionAgeLabel(const Duration(hours: 1, minutes: 5)), 'il y a 1 h 05');
    expect(positionAgeLabel(const Duration(days: 2, hours: 3)), 'il y a 2 j');
  });
}
