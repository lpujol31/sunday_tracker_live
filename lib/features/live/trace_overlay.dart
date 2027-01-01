import 'dart:ui' as ui;

import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

/// Dégradé du tracé : l'avancement dans la sortie, du départ (orange) à
/// l'arrivée ou à la dernière position (violet). Ni la vitesse, ni l'altitude.
const List<Color> kTraceGradient = [
  Color(0xFFFF8A00),
  Color(0xFFD946EF),
  Color(0xFF6D28D9),
];

/// Petits chevrons blancs posés sur le tracé, dans le sens de la marche.
/// L'écart à l'écran reste proche de [_spacing] quel que soit le zoom.
class DirectionArrows extends StatefulWidget {
  final List<LatLng> points;
  const DirectionArrows({super.key, required this.points});

  @override
  State<DirectionArrows> createState() => _DirectionArrowsState();
}

class _DirectionArrowsState extends State<DirectionArrows> {
  late List<Offset> _projected;
  late List<double> _cumulated;

  @override
  void initState() {
    super.initState();
    _project();
  }

  @override
  void didUpdateWidget(DirectionArrows old) {
    super.didUpdateWidget(old);
    if (!listEquals(old.points, widget.points)) _project();
  }

  /// Projection faite une fois, au zoom 0 : déplacer ou zoomer la carte ne
  /// demande plus qu'une mise à l'échelle.
  void _project() {
    const crs = Epsg3857();
    _projected = [
      for (final p in widget.points)
        () {
          final xy = crs.latLngToPoint(p, 0);
          return Offset(xy.x, xy.y);
        }(),
    ];
    var total = 0.0;
    _cumulated = [
      for (var i = 0; i < _projected.length; i++)
        i == 0 ? 0 : total += (_projected[i] - _projected[i - 1]).distance,
    ];
  }

  @override
  Widget build(BuildContext context) {
    final camera = MapCamera.of(context);
    return MobileLayerTransformer(
      child: IgnorePointer(
        child: CustomPaint(
          size: Size(camera.size.x, camera.size.y),
          painter: _ArrowsPainter(
            projected: _projected,
            cumulated: _cumulated,
            zoom: camera.zoom,
            origin: Offset(camera.pixelOrigin.x, camera.pixelOrigin.y),
          ),
        ),
      ),
    );
  }
}

const double _spacing = 90;

/// Marge aux deux bouts du tracé, occupés par les pastilles Départ et Arrivée.
const double _endMargin = 28;

/// Abscisses des flèches le long d'un tracé de [length] unités au zoom 0. Le pas
/// suit le zoom entier : les flèches ne glissent pas pendant un zoom continu.
@visibleForTesting
List<double> arrowPositions(double length, double zoom) {
  final step = _spacing / math.pow(2, zoom.round());
  final margin = _endMargin / math.pow(2, zoom);
  return [
    for (var d = step / 2; d < length - margin; d += step)
      if (d > margin) d,
  ];
}

class _ArrowsPainter extends CustomPainter {
  final List<Offset> projected;
  final List<double> cumulated;
  final double zoom;
  final Offset origin;

  const _ArrowsPainter({
    required this.projected,
    required this.cumulated,
    required this.zoom,
    required this.origin,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (projected.length < 2 || !zoom.isFinite) return;
    final scale = math.pow(2, zoom).toDouble();
    final visible = (Offset.zero & size).inflate(10);
    final outline = Paint()
      ..color = Colors.black.withValues(alpha: 0.35)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.4
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final stroke = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.8
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    var i = 0;
    Offset at(double d) {
      while (i < cumulated.length - 2 && cumulated[i + 1] < d) {
        i++;
      }
      while (i > 0 && cumulated[i] > d) {
        i--;
      }
      final span = cumulated[i + 1] - cumulated[i];
      final t = span <= 0 ? 0.0 : ((d - cumulated[i]) / span).clamp(0.0, 1.0);
      return Offset.lerp(projected[i], projected[i + 1], t)! * scale - origin;
    }

    // Le sens se lit sur quelques pixels de tracé, pas sur un seul segment : le
    // bruit GPS ferait pointer la flèche n'importe où.
    final reach = 5 / scale;
    for (final d in arrowPositions(cumulated.last, zoom)) {
      final center = at(d);
      if (!visible.contains(center)) continue;
      final direction = at(d + reach) - at(d - reach);
      if (direction.distance < 2) continue; // demi-tour sur place
      canvas
        ..save()
        ..translate(center.dx, center.dy)
        ..rotate(direction.direction);
      final chevron = ui.Path()
        ..moveTo(-2.2, -3.6)
        ..lineTo(2.2, 0)
        ..lineTo(-2.2, 3.6);
      canvas
        ..drawPath(chevron, outline)
        ..drawPath(chevron, stroke)
        ..restore();
    }
  }

  @override
  bool shouldRepaint(_ArrowsPainter old) =>
      old.zoom != zoom || old.origin != origin || old.projected != projected;
}

/// « Départ ▬▬ Arrivée » : ce que disent les couleurs du tracé.
class TraceLegend extends StatelessWidget {
  final bool finished;
  const TraceLegend({super.key, required this.finished});

  @override
  Widget build(BuildContext context) {
    const style = TextStyle(color: Colors.white, fontSize: 11, height: 1, fontWeight: FontWeight.w600);
    return IgnorePointer(
      child: Container(
        height: 24,
        padding: const EdgeInsets.symmetric(horizontal: 9),
        decoration: BoxDecoration(
          color: Colors.black.withValues(alpha: 0.62),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          const Text('Départ', style: style),
          Container(
            width: 26, height: 5,
            margin: const EdgeInsets.symmetric(horizontal: 6),
            decoration: BoxDecoration(
              gradient: const LinearGradient(colors: kTraceGradient),
              borderRadius: BorderRadius.circular(3),
            ),
          ),
          Text(finished ? 'Arrivée' : 'Position', style: style),
        ]),
      ),
    );
  }
}

/// Repère du point survolé sur un graphique. Seule cette couche se reconstruit
/// quand le doigt ou la souris bouge, pas la carte.
class ProbeMarkerLayer extends StatelessWidget {
  final ValueListenable<LatLng?> probe;
  const ProbeMarkerLayer({super.key, required this.probe});

  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
        valueListenable: probe,
        builder: (_, at, _) => MarkerLayer(markers: [
          if (at != null)
            Marker(
              point: at,
              width: 24, height: 24,
              child: IgnorePointer(
                child: Container(
                  key: const Key('probe-marker'),
                  decoration: BoxDecoration(
                    color: const Color(0xFF111111),
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 6),
                    boxShadow: const [BoxShadow(color: Colors.black87, blurRadius: 6)],
                  ),
                ),
              ),
            ),
        ]),
      );
}
