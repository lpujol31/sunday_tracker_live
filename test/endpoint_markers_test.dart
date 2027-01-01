import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:sunday_tracker_live/features/live/endpoint_markers.dart';
import 'package:sunday_tracker_live/features/live/live_styles.dart';

void main() {
  // ~100 m d'écart : superposés à z13, bien séparés à z18.
  const start = LatLng(43.0, 1.6);
  const arrival = LatLng(43.0009, 1.6);

  Future<(MapController, List<String>)> pump(WidgetTester tester, {required bool merge}) async {
    final controller = MapController();
    final taps = <String>[];
    await tester.pumpWidget(MaterialApp(
      home: FlutterMap(
        mapController: controller,
        options: const MapOptions(initialCenter: start, initialZoom: 13),
        children: [
          EndpointMarkers(
            start: start, arrival: arrival, merge: merge,
            onStartTap: () => taps.add('start'),
            onArrivalTap: () => taps.add('arrival'),
            onMergedTap: () => taps.add('both'),
          ),
        ],
      ),
    ));
    return (controller, taps);
  }

  Finder mergedPin() => find.bySemanticsLabel('Départ et arrivée');

  testWidgets('fusionne de loin, sépare en zoomant, garde toujours les deux icônes', (tester) async {
    final (controller, taps) = await pump(tester, merge: true);
    expect(mergedPin(), findsOneWidget);
    for (final zoom in [3.0, 10.0, 13.0, 16.0, 18.0]) {
      controller.move(start, zoom);
      await tester.pump();
      final a = tester.getCenter(find.byIcon(LiveMetric.start.icon));
      final b = tester.getCenter(find.byIcon(LiveMetric.arrival.icon));
      expect((a - b).distance, greaterThanOrEqualTo(EndpointMarkers.pinSize), reason: 'zoom $zoom');
    }
    expect(mergedPin(), findsNothing);
    await tester.tap(find.byIcon(LiveMetric.arrival.icon));
    controller.move(start, 13);
    await tester.pump();
    await tester.tap(mergedPin());
    await tester.pump(const Duration(seconds: 1));
    expect(taps, ['arrival', 'both']);
  });

  testWidgets('sans fusion (web), les deux pastilles restent distinctes', (tester) async {
    await pump(tester, merge: false);
    expect(mergedPin(), findsNothing);
    expect(find.byIcon(LiveMetric.start.icon), findsOneWidget);
  });
}
