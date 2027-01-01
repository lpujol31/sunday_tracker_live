import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:sunday_tracker_live/features/live/profile_chart.dart';
import 'package:sunday_tracker_live/features/live/ride_stats.dart';
import 'package:sunday_tracker_live/features/live/trace_overlay.dart';

void main() {
  final points = [
    for (var i = 0; i <= 100; i++)
      ProfilePoint(
          at: LatLng(42 + i / 1000, 1.6), distanceMeters: i * 100,
          time: DateTime(2026, 12, 28, 12, i % 60)),
  ];
  const cursor = Key('profile-cursor');

  Future<(ValueNotifier<LatLng?>, ScrollController)> pump(WidgetTester tester) async {
    final probe = ValueNotifier<LatLng?>(null);
    final scroll = ScrollController();
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: SingleChildScrollView(
          controller: scroll,
          child: Column(children: [
            SizedBox(
              height: 180,
              child: ProfileChart(
                painter: AltitudeProfilePainter([for (var i = 0; i <= 100; i++) i * 1.0]),
                points: points, valueLabel: (i) => '$i m', color: Colors.orange, probe: probe),
            ),
            const SizedBox(height: 2000),
          ]),
        ),
      ),
    ));
    return (probe, scroll);
  }

  testWidgets('la souris désigne un point, sa sortie l\'efface', (tester) async {
    final (probe, _) = await pump(tester);
    final box = tester.getRect(find.byType(ProfileChart));
    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await mouse.addPointer(location: const Offset(400, 500));
    await mouse.moveTo(box.center);
    await tester.pump();
    expect(probe.value, points[50].at);
    expect(find.byKey(cursor), findsOneWidget);
    await mouse.moveTo(const Offset(400, 500));
    await tester.pump();
    expect(probe.value, isNull);
    expect(find.byKey(cursor), findsNothing);
  });

  testWidgets('au doigt : l\'horizontale interroge, la verticale défile', (tester) async {
    final (probe, scroll) = await pump(tester);
    final box = tester.getRect(find.byType(ProfileChart));
    final drag = await tester.startGesture(box.centerLeft + const Offset(20, 0));
    await drag.moveBy(const Offset(40, 0));
    await drag.moveTo(box.center);
    await tester.pump();
    expect(probe.value, points[50].at);
    expect(scroll.offset, 0);
    await drag.up();
    await tester.pump();
    expect(probe.value, isNull);

    await tester.drag(find.byType(ProfileChart), const Offset(0, -120));
    await tester.pump();
    expect(scroll.offset, greaterThan(50));
    expect(probe.value, isNull);
  });

  testWidgets('graphique fermé pendant le survol : le repère disparaît', (tester) async {
    final (probe, _) = await pump(tester);
    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await mouse.addPointer(location: const Offset(400, 500));
    await mouse.moveTo(tester.getCenter(find.byType(ProfileChart)));
    expect(probe.value, isNotNull);
    await tester.pumpWidget(const MaterialApp(home: SizedBox()));
    await tester.pump();
    expect(probe.value, isNull);
    expect(tester.takeException(), isNull);
  });

  test('flèches : même écart à l\'écran à tous les zooms, bouts dégagés', () {
    const length = 0.02;
    for (final zoom in [12.0, 14.0, 16.0]) {
      final scale = 1 << zoom.toInt();
      final at = arrowPositions(length, zoom);
      expect(at, isNotEmpty);
      for (var i = 1; i < at.length; i++) {
        expect((at[i] - at[i - 1]) * scale, closeTo(90, 0.01));
      }
      expect(at.first * scale, greaterThan(28));
      expect((length - at.last) * scale, greaterThan(28));
    }
    expect(arrowPositions(0, 14), isEmpty);
  });
}
