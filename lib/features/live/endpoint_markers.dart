import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import 'live_styles.dart';

/// Pastilles Départ et Arrivée de la carte.
///
/// Avec [merge], elles fusionnent en une pastille bicolore dès qu'elles se
/// chevaucheraient à l'écran (sortie en boucle), et se séparent en zoomant.
class EndpointMarkers extends StatelessWidget {
  final LatLng start;

  /// Null tant que la sortie n'est pas terminée.
  final LatLng? arrival;
  final bool merge;
  final VoidCallback onStartTap;
  final VoidCallback onArrivalTap;
  final VoidCallback onMergedTap;

  const EndpointMarkers({
    super.key,
    required this.start,
    required this.arrival,
    required this.merge,
    required this.onStartTap,
    required this.onArrivalTap,
    required this.onMergedTap,
  });

  static const double pinSize = 26;

  /// Côté de la boîte cliquable : la pastille seule est une cible trop fine.
  static const double _box = 44;

  /// Place occupée autour d'un bout de trace, pastille fusionnée comprise.
  static final Rect extent =
      Rect.fromCenter(center: Offset.zero, width: pinSize * 2 + 8, height: pinSize + 8);

  @override
  Widget build(BuildContext context) {
    final camera = MapCamera.of(context);
    final end = arrival;
    if (merge && end != null) {
      final a = camera.project(start);
      final b = camera.project(end);
      if (a.distanceTo(b) < pinSize + 4) {
        return MarkerLayer(markers: [
          Marker(
            point: camera.unproject((a + b) / 2),
            width: pinSize * 2 + 12,
            height: 48,
            child: Semantics(
              button: true,
              label: 'Départ et arrivée',
              child: _tappable(onMergedTap, const _MergedPin()),
            ),
          ),
        ]);
      }
    }
    return MarkerLayer(markers: [
      _marker(start, LiveMetric.start, onStartTap),
      // Uniquement sur un ride terminé : tant qu'il tourne, la dernière position
      // n'est pas une arrivée.
      if (end != null) _marker(end, LiveMetric.arrival, onArrivalTap),
    ]);
  }

  Marker _marker(LatLng at, LiveMetric metric, VoidCallback onTap) => Marker(
        point: at,
        width: _box,
        height: _box,
        child: _tappable(
          onTap,
          Container(
            width: pinSize,
            height: pinSize,
            decoration: BoxDecoration(
              color: metric.color,
              shape: BoxShape.circle,
              boxShadow: [BoxShadow(color: metric.color.withValues(alpha: 0.6), blurRadius: 8)],
            ),
            child: Icon(metric.icon, color: Colors.white, size: 16),
          ),
        ),
      );

  // `opaque` : un Container décoré ne se teste pas lui-même, seul le glyphe de
  // l'icône serait cliquable.
  Widget _tappable(VoidCallback onTap, Widget pin) => MouseRegion(
        cursor: SystemMouseCursors.click,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: Center(child: pin),
        ),
      );
}

class _MergedPin extends StatelessWidget {
  const _MergedPin();

  @override
  Widget build(BuildContext context) {
    Widget half(LiveMetric metric) => Expanded(
          child: ColoredBox(
            color: metric.color,
            child: Center(child: Icon(metric.icon, color: Colors.white, size: 16)),
          ),
        );
    return Container(
      width: EndpointMarkers.pinSize * 2,
      height: EndpointMarkers.pinSize,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(EndpointMarkers.pinSize / 2),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.45), blurRadius: 6)],
      ),
      clipBehavior: Clip.antiAlias,
      child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        half(LiveMetric.start),
        half(LiveMetric.arrival),
      ]),
    );
  }
}
