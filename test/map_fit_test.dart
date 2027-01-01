import 'dart:ui';

import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:sunday_tracker_live/features/live/map_fit.dart';

const _screen = Size(390, 844);
final _pin = Rect.fromCircle(center: Offset.zero, radius: 17);

Offset _onScreen(LatLng at, FitResult fit) {
  const crs = Epsg3857();
  final p = crs.latLngToPoint(at, fit.zoom) - crs.latLngToPoint(fit.center, fit.zoom);
  return Offset(p.x, p.y) + _screen.center(Offset.zero);
}

void main() {
  const north = LatLng(42.98, 1.60);
  const south = LatLng(42.92, 1.57);
  const area = Rect.fromLTRB(10, 180, 380, 470);

  test('les marqueurs entiers tiennent dans la zone libre, au plus gros plan', () {
    final fit = fitItems(
      items: [(at: north, extent: _pin), (at: south, extent: _pin)],
      screen: _screen, areas: [area], maxZoom: 18,
    )!;
    final boxes = [for (final p in [north, south]) _pin.shift(_onScreen(p, fit))];
    final all = boxes[0].expandToInclude(boxes[1]);
    expect(all.top, closeTo(area.top, 0.5));
    expect(all.bottom, closeTo(area.bottom, 0.5));
    expect(all.left, greaterThanOrEqualTo(area.left));
    expect(all.right, lessThanOrEqualTo(area.right));
  });

  test('retient la zone qui permet le plus gros plan, ignore les zones vides', () {
    const small = Rect.fromLTRB(10, 180, 100, 260);
    final items = [(at: north, extent: _pin), (at: south, extent: _pin)];
    FitResult? fit(List<Rect> areas) =>
        fitItems(items: items, screen: _screen, areas: areas, maxZoom: 18);
    expect(fit([small, area])!.zoom, fit([area])!.zoom);
    expect(fit([const Rect.fromLTRB(10, 300, 380, 200)]), isNull);
  });

  test('zoom plafonné sur un tracé minuscule', () {
    final fit = fitItems(
      items: [(at: north, extent: _pin)], screen: _screen, areas: [area], maxZoom: 17)!;
    expect(fit.zoom, 17);
    expect((_onScreen(north, fit) - area.center).distance, lessThan(0.5));
  });

  test('centerInArea place le point au milieu de la zone', () {
    final c = centerInArea(north, 15, _screen, area);
    expect((_onScreen(north, (center: c, zoom: 15)) - area.center).distance, lessThan(0.5));
  });
}
