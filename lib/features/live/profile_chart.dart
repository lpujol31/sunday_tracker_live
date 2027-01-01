import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';

import 'ride_stats.dart';

/// Graphique interrogeable : le survol (souris) ou un glissement horizontal
/// (doigt) désigne un point, dont on affiche la valeur, la distance et l'heure,
/// et que [probe] transmet à la carte.
///
/// Le glissement vertical n'est pas capté : il reste au défilement du panneau.
class ProfileChart extends StatefulWidget {
  final CustomPainter painter;

  /// Points du tracé, un par valeur tracée, régulièrement espacés en abscisse.
  final List<ProfilePoint> points;
  final String Function(int index) valueLabel;
  final Color color;
  final ValueNotifier<LatLng?>? probe;

  const ProfileChart({
    super.key,
    required this.painter,
    required this.points,
    required this.valueLabel,
    required this.color,
    this.probe,
  });

  @override
  State<ProfileChart> createState() => _ProfileChartState();
}

class _ProfileChartState extends State<ProfileChart> {
  final ValueNotifier<int?> _index = ValueNotifier(null);

  @override
  void didUpdateWidget(ProfileChart old) {
    super.didUpdateWidget(old);
    // Nouvelles données (direct, autre sortie) : l'index ne désigne plus rien.
    if (!identical(old.points, widget.points) && _index.value != null) _clearLater();
  }

  @override
  void dispose() {
    // Onglet fermé sous la souris : aucun événement de sortie n'arrivera.
    if (_index.value != null) _clearProbeLater();
    _index.dispose();
    super.dispose();
  }

  void _clearLater() => WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _clear();
      });

  void _clearProbeLater() {
    final probe = widget.probe;
    WidgetsBinding.instance.addPostFrameCallback((_) => probe?.value = null);
  }

  void _clear() {
    _index.value = null;
    widget.probe?.value = null;
  }

  void _pick(double x, double width) {
    final n = widget.points.length;
    if (n < 2 || width <= 0) return;
    final i = (x / width * (n - 1)).round().clamp(0, n - 1);
    _index.value = i;
    widget.probe?.value = widget.points[i].at;
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, box) {
      final width = box.maxWidth;
      return MouseRegion(
        onHover: (e) => _pick(e.localPosition.dx, width),
        onExit: (_) => _clear(),
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onHorizontalDragStart: (d) => _pick(d.localPosition.dx, width),
          onHorizontalDragUpdate: (d) => _pick(d.localPosition.dx, width),
          onHorizontalDragEnd: (_) => _clear(),
          onHorizontalDragCancel: _clear,
          child: Stack(fit: StackFit.expand, children: [
            RepaintBoundary(child: CustomPaint(painter: widget.painter)),
            ValueListenableBuilder(
              valueListenable: _index,
              builder: (_, i, _) => i == null || i >= widget.points.length
                  ? const SizedBox.shrink()
                  : CustomPaint(
                      key: const Key('profile-cursor'),
                      painter: _CursorPainter(
                        x: i / math.max(1, widget.points.length - 1),
                        value: widget.valueLabel(i),
                        detail: widget.points[i].label,
                        color: widget.color,
                      ),
                    ),
            ),
          ]),
        ),
      );
    });
  }
}

/// Trait vertical et étiquette du point désigné.
class _CursorPainter extends CustomPainter {
  /// Position horizontale, de 0 à 1.
  final double x;
  final String value;
  final String detail;
  final Color color;

  const _CursorPainter({
    required this.x,
    required this.value,
    required this.detail,
    required this.color,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final px = x * size.width;
    canvas.drawLine(Offset(px, 0), Offset(px, size.height),
        Paint()..color = Colors.white..strokeWidth = 1);

    TextPainter text(String s, TextStyle style) => TextPainter(
          text: TextSpan(text: s, style: style),
          textDirection: TextDirection.ltr,
        )..layout();
    final top = text(value, TextStyle(color: color, fontSize: 13, fontWeight: FontWeight.w800));
    final bottom = text(detail, const TextStyle(color: Colors.white70, fontSize: 10.5, fontWeight: FontWeight.w600));

    const pad = Offset(8, 5);
    final w = math.max(top.width, bottom.width) + pad.dx * 2;
    final h = top.height + 1 + bottom.height + pad.dy * 2;
    final left = (px - w / 2).clamp(2.0, math.max(2.0, size.width - w - 2)).toDouble();
    final box = RRect.fromRectAndRadius(
        Rect.fromLTWH(left, size.height - h - 3, w, h), const Radius.circular(8));
    canvas
      ..drawRRect(box, Paint()..color = const Color(0xFF05070A))
      ..drawRRect(box, Paint()..color = Colors.white30..style = PaintingStyle.stroke);
    top.paint(canvas, Offset(left + (w - top.width) / 2, box.top + pad.dy));
    bottom.paint(canvas, Offset(left + (w - bottom.width) / 2, box.top + pad.dy + top.height + 1));
  }

  @override
  bool shouldRepaint(_CursorPainter old) =>
      old.x != x || old.value != value || old.detail != detail;
}
