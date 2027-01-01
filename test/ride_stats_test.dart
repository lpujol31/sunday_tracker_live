import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:sunday_tracker_live/features/live/ride_stats.dart';

/// Sortie synthétique : [segments] = (vitesse en km/h, durée en secondes), un
/// point toutes les 10 s, plein nord.
List<RideSample> _ride(List<(double, int)> segments) {
  var time = DateTime.utc(2026, 12, 28, 10);
  var lat = 42.9;
  final samples = [RideSample(lat: lat, lng: 1.6, altitude: 400, time: time)];
  for (final (kmh, seconds) in segments) {
    for (var s = 0; s < seconds; s += 10) {
      time = time.add(const Duration(seconds: 10));
      lat += kmh / 3.6 * 10 / 111195;
      samples.add(RideSample(lat: lat, lng: 1.6, altitude: 400, time: time));
    }
  }
  return samples;
}

void main() {
  group('temps en mouvement', () {
    // 30 min de roulage, 10 min d'arrêt, 20 min de roulage.
    final samples = _ride([(18, 1800), (0, 600), (12, 1200)]);
    const chrono = Duration(hours: 1);

    test('exclut les arrêts et se recompose avec eux en la durée', () {
      final s = RideStats.fromSamples(samples,
          distanceMeters: 13000, duration: chrono, elapsed: chrono);
      expect(s.movingTime, const Duration(minutes: 50));
      expect(s.stoppedTime, const Duration(minutes: 10));
    });

    test('ne dépasse jamais la durée totale, même si le chrono la dépasse', () {
      // Cas du 3 octobre : chrono 2:08:47 pour 2:08:44 écoulées.
      const elapsed = Duration(minutes: 49, seconds: 57);
      final s = RideStats.fromSamples(samples,
          distanceMeters: 13000, duration: chrono, elapsed: elapsed);
      expect(s.movingTime, elapsed);
      expect(s.stoppedTime, Duration.zero);
    });

    test('ignore les coupures du suivi (pauses)', () {
      final paused = [
        ...samples,
        RideSample(
            lat: samples.last.lat + 0.01, lng: 1.6,
            time: samples.last.time!.add(const Duration(minutes: 30))),
      ];
      final s = RideStats.fromSamples(paused,
          distanceMeters: 13000, duration: chrono, elapsed: const Duration(minutes: 90));
      expect(s.movingTime, const Duration(minutes: 50));
    });

    test('la vitesse moyenne reste calculée sur le chrono, arrêts compris', () {
      final s = RideStats.fromSamples(samples,
          distanceMeters: 13000, duration: chrono, elapsed: const Duration(minutes: 55));
      expect(s.avgSpeedKmh, closeTo(13, 0.001));
    });
  });

  group('étiquette ALT MAX', () {
    const corner = Size(50, 32);
    const badge = 62.0;
    ({double left, double curveShift}) place(double peakX, double width) => placeMaxBadge(
        peakX: peakX, badgeWidth: badge, chartWidth: width,
        startBadge: corner, arrivalBadge: corner);

    test('centrée sur le sommet quand rien ne gêne', () {
      expect(place(150, 300), (left: 150 - badge / 2, curveShift: 0.0));
    });

    test('ne touche ni le départ ni l\'arrivée, où que soit le sommet', () {
      for (final width in [180.0, 240.0, 300.0]) {
        for (var x = 0.0; x <= width; x += 5) {
          final p = place(x, width);
          expect(p.curveShift, 0);
          expect(p.left, greaterThan(2 + corner.width));
          expect(p.left + badge, lessThan(width - 2 - corner.width));
        }
      }
    });

    test('passe sous les coins quand le graphique est trop étroit', () {
      final p = place(150, 150);
      expect(p.curveShift, greaterThan(corner.height));
      expect(p.left + badge, lessThanOrEqualTo(150));
    });
  });
}
