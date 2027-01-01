import 'dart:ui' show lerpDouble;

import 'package:flutter/material.dart';

/// Hauteurs d'un [CollapsiblePanel].
enum PanelExtent { collapsed, normal, enlarged }

/// Contenu d'un panneau bas à hauteur réglable : une poignée, puis soit [summary]
/// (replié), soit [header] et [body] (déplié).
///
/// On le règle en glissant la poignée, le résumé ou l'en-tête, ou d'un appui sur
/// la poignée ou le résumé. Le corps garde ses gestes de défilement. Déplié, le
/// panneau ne s'agrandit au-delà de [maxHeight] que si son contenu déborde.
class CollapsiblePanel extends StatefulWidget {
  final PanelExtent extent;

  /// Appelé une fois le mouvement terminé, quand la hauteur est définitive.
  final ValueChanged<PanelExtent> onSettled;

  /// Hauteur maximale déplié, puis agrandi.
  final double maxHeight;
  final double enlargedMaxHeight;
  final Widget summary;
  final Widget header;
  final Widget body;

  const CollapsiblePanel({
    super.key,
    required this.extent,
    required this.onSettled,
    required this.maxHeight,
    required this.enlargedMaxHeight,
    required this.summary,
    required this.header,
    required this.body,
  });

  @override
  State<CollapsiblePanel> createState() => _CollapsiblePanelState();
}

class _CollapsiblePanelState extends State<CollapsiblePanel>
    with SingleTickerProviderStateMixin {
  /// Position continue entre les [PanelExtent] : 0 = replié, 1 = déplié,
  /// 2 = agrandi.
  late final AnimationController _position = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 220),
    upperBound: 2,
    value: widget.extent.index.toDouble(),
  );
  final GlobalKey _contentKey = GlobalKey();

  /// Part du corps cachée sous le pli : rien à gagner à agrandir si elle est nulle.
  double _overflow = 0;

  double get _growth => widget.enlargedMaxHeight - widget.maxHeight;
  double get _top => _growth > 24 && _overflow > 0 ? 2 : 1;

  @override
  void didUpdateWidget(CollapsiblePanel old) {
    super.didUpdateWidget(old);
    if (old.extent != widget.extent) _settle(widget.extent);
  }

  @override
  void dispose() {
    _position.dispose();
    super.dispose();
  }

  Future<void> _settle(PanelExtent extent) async {
    // `orCancel` lève si un nouveau geste interrompt l'animation : c'est alors
    // ce geste qui conclura.
    try {
      await _position.animateTo(extent.index.toDouble(), curve: Curves.easeOutCubic).orCancel;
    } on TickerCanceled {
      return;
    }
    if (mounted && extent != widget.extent) widget.onSettled(extent);
  }

  void _toggle() => _settle(
      _position.value.round() == 1 ? PanelExtent.collapsed : PanelExtent.normal);

  void _onDragStart(DragStartDetails _) {
    // Agrandi, mais l'onglet affiché tient dans la hauteur normale : le geste
    // repart de celle-ci, sinon son début resterait sans effet visible.
    if (_position.value > 1 && context.size!.height <= widget.maxHeight) _position.value = 1;
  }

  void _onDrag(DragUpdateDetails d) {
    final box = _contentKey.currentContext?.findRenderObject() as RenderBox?;
    final content = box != null && box.hasSize ? box.size.height : 0.0;
    final up = -d.primaryDelta!;
    final value = _position.value;
    final enlarging = value > 1 || (value == 1 && up > 0);
    final range = enlarging ? _growth : content;
    if (range <= 0) return;
    _position.value = (value + up / range).clamp(0.0, value > 1 ? 2.0 : _top);
  }

  void _onDragEnd(DragEndDetails d) {
    final velocity = d.primaryVelocity ?? 0;
    final value = _position.value;
    final target = velocity > 250
        ? value.ceil() - 1
        : velocity < -250
            ? value.floor() + 1
            : value.round();
    _settle(PanelExtent.values[target.clamp(0, value > 1 ? 2 : _top.toInt())]);
  }

  Widget _draggable({required Widget child, VoidCallback? onTap}) => GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        onVerticalDragStart: _onDragStart,
        onVerticalDragUpdate: _onDrag,
        onVerticalDragEnd: _onDragEnd,
        child: child,
      );

  /// Part [factor] de la hauteur de [child], invisible et inerte à zéro.
  Widget _reveal(double factor, {required Widget child}) => ClipRect(
        child: Align(
          alignment: Alignment.topCenter,
          heightFactor: factor,
          child: ExcludeSemantics(
            excluding: factor == 0,
            child: Opacity(opacity: factor, child: child),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _position,
      builder: (context, _) {
        final opened = _position.value.clamp(0.0, 1.0);
        final enlarged = (_position.value - 1).clamp(0.0, 1.0);
        return ConstrainedBox(
          constraints: BoxConstraints(
              maxHeight: lerpDouble(widget.maxHeight, widget.enlargedMaxHeight, enlarged)!),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Semantics(
              button: true,
              label: switch (_position.value.round()) {
                0 => 'Déplier le panneau',
                1 => 'Replier le panneau',
                _ => 'Réduire le panneau',
              },
              child: _draggable(
                onTap: _toggle,
                child: SizedBox(
                  key: const Key('panel-handle'),
                  height: 24,
                  width: double.infinity,
                  child: Center(
                    child: Container(
                      width: 44, height: 5,
                      decoration: BoxDecoration(
                        color: Colors.white38, borderRadius: BorderRadius.circular(3)),
                    ),
                  ),
                ),
              ),
            ),
            _reveal(1 - opened, child: _draggable(onTap: _toggle, child: widget.summary)),
            Flexible(
              child: _reveal(
                opened,
                child: Column(key: _contentKey, mainAxisSize: MainAxisSize.min, children: [
                  _draggable(child: widget.header),
                  Flexible(
                    child: NotificationListener<ScrollMetricsNotification>(
                      onNotification: (n) {
                        _overflow = n.metrics.maxScrollExtent;
                        return false;
                      },
                      child: widget.body,
                    ),
                  ),
                ]),
              ),
            ),
          ]),
        );
      },
    );
  }
}
