import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

/// Un point à garder visible, avec la place que son marqueur occupe autour de
/// lui, en pixels (constante quel que soit le zoom).
typedef FitItem = ({LatLng at, Rect extent});

typedef FitResult = ({LatLng center, double zoom});

const Crs _crs = Epsg3857();

Offset _project(LatLng at, double zoom) {
  final p = _crs.latLngToPoint(at, zoom);
  return Offset(p.x, p.y);
}

/// Centre de carte qui place [at] au milieu de [area] (repère écran).
LatLng centerInArea(LatLng at, double zoom, Size screen, Rect area) {
  final c = _project(at, zoom) + (screen.center(Offset.zero) - area.center);
  return _crs.pointToLatLng(math.Point(c.dx, c.dy), zoom);
}

/// Plus gros plan où tous les [items], marqueurs compris, tiennent dans une des
/// zones libres [areas]. Null si aucune zone n'est exploitable.
///
/// `CameraFit.bounds` ne convient pas ici : il ne connaît que des points, alors
/// que les pastilles débordent d'une distance fixe à l'écran.
FitResult? fitItems({
  required List<FitItem> items,
  required Size screen,
  required List<Rect> areas,
  required double maxZoom,
}) {
  if (items.isEmpty) return null;
  final origin = [for (final i in items) _project(i.at, 0)];

  Rect boxAt(double zoom) {
    final scale = math.pow(2, zoom).toDouble();
    var box = items.first.extent.shift(origin.first * scale);
    for (var i = 1; i < items.length; i++) {
      box = box.expandToInclude(items[i].extent.shift(origin[i] * scale));
    }
    return box;
  }

  FitResult? best;
  for (final area in areas) {
    bool fits(double zoom) {
      final box = boxAt(zoom);
      return box.width <= area.width && box.height <= area.height;
    }

    if (area.width <= 0 || area.height <= 0 || !fits(0)) continue;
    var low = 0.0, high = maxZoom;
    if (fits(high)) {
      low = high;
    } else {
      for (var i = 0; i < 24; i++) {
        final mid = (low + high) / 2;
        if (fits(mid)) { low = mid; } else { high = mid; }
      }
    }
    if (best != null && low <= best.zoom) continue;
    final c = boxAt(low).center + (screen.center(Offset.zero) - area.center);
    best = (center: _crs.pointToLatLng(math.Point(c.dx, c.dy), low), zoom: low);
  }
  return best;
}
