import 'package:flutter/material.dart';

import 'live_status.dart';
import 'live_styles.dart';

/// Ouvre la fiche « Comprendre le suivi », destinée à qui regarde un direct.
/// [state] : statut affiché, mis en évidence dans la liste.
void showLiveHelp(BuildContext context, LiveState state) {
  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: const Color(0xFF1B1B1B),
    constraints: BoxConstraints(
        maxWidth: 560, maxHeight: MediaQuery.sizeOf(context).height * 0.88),
    shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
    builder: (_) => LiveHelp(state: state),
  );
}

/// Bouton « ? ». L'icône se cale en haut à droite ou au centre d'une zone
/// tactile de 48 px.
class LiveHelpButton extends StatelessWidget {
  final LiveState state;
  final Alignment alignment;
  const LiveHelpButton({super.key, required this.state, this.alignment = Alignment.center});

  @override
  Widget build(BuildContext context) => Tooltip(
    message: 'Comprendre le suivi',
    child: Semantics(
      button: true,
      label: 'Comprendre le suivi',
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => showLiveHelp(context, state),
          child: SizedBox(
            width: 48, height: 48,
            child: Align(
              alignment: alignment,
              child: const Icon(Icons.help_outline, color: Colors.white70, size: 21),
            ),
          ),
        ),
      ),
    ),
  );
}

/// Légende : chaque étiquette telle que la page l'affiche, et son sens. Les
/// durées, icônes et couleurs viennent de la page : la fiche la suit.
class LiveHelp extends StatelessWidget {
  final LiveState state;
  const LiveHelp({super.key, required this.state});

  static const _green = Color(0xFF4ADE80);
  static const _yellow = Color(0xFFFACC15);
  static const _red = Color(0xFFF87171);

  @override
  Widget build(BuildContext context) {
    final still = kMovingWithin.inMinutes;
    final weak = kSignalWeakAfter.inMinutes;
    final lost = kSignalLostAfter.inMinutes;
    return SafeArea(
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 6, 8, 0),
          child: Row(children: [
            const Expanded(
              child: Text('Comprendre le suivi',
                  style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w700)),
            ),
            IconButton(
              onPressed: () => Navigator.pop(context),
              tooltip: 'Fermer',
              constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
              icon: const Icon(Icons.close, color: Colors.white70),
            ),
          ]),
        ),
        Flexible(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 16),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              _heading('Le téléphone répond'),
              _state(LiveState.moving, 'En mouvement', 'Avance en ce moment'),
              _state(LiveState.stopped, 'À l\'arrêt', 'Immobile depuis $still min'),
              _state(LiveState.paused, 'Ride en pause', 'Pause sur le téléphone'),
              _state(LiveState.inProgress, 'Ride en cours', 'Pas encore parti'),
              _heading('Sans nouvelles ou à surveiller'),
              _state(LiveState.noSignal, 'Plus de signal', 'Hors réseau ou éteint'),
              _state(LiveState.noNews, 'Pas de nouvelle position', 'Arrêt ou hors réseau'),
              _state(LiveState.outdated, 'Page non actualisée', 'Vérifie ta connexion'),
              _row(Icons.signal_cellular_alt, _yellow, 'Signal faible', 'Silence de $weak à $lost min'),
              _row(Icons.battery_alert, _red, 'Batterie faible', 'Moins de $kLowBatteryPercent %'),
              _heading('Ange gardien'),
              _row(Icons.help_outline, const Color(0xFFCBD5E1), 'Question posée',
                  'On lui demande si tout va bien'),
              _row(Icons.warning_amber_rounded, const Color(0xFFC62828), 'Alerte',
                  'Immobile et sans réponse : appelle', full: true),
              _row(Icons.check_circle_outline, _green, 'Tout va bien', 'Confirmé sur son téléphone'),
            ]),
          ),
        ),
      ]),
    );
  }

  Widget _heading(String title) => Container(
    margin: const EdgeInsets.fromLTRB(8, 10, 8, 3),
    padding: const EdgeInsets.only(bottom: 4),
    decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: Colors.white12))),
    child: Text(title,
        style: const TextStyle(color: Colors.white60, fontSize: 13, fontWeight: FontWeight.w700)),
  );

  Widget _state(LiveState s, String label, String text) =>
      _row(liveStateIcon(s), liveStateColor(s), label, text, current: s == state);

  Widget _row(IconData icon, Color color, String label, String text,
      {bool current = false, bool full = false}) {
    final ink = full ? Colors.white : color;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
      decoration: BoxDecoration(
        color: current ? Colors.white.withValues(alpha: 0.1) : null,
        borderRadius: BorderRadius.circular(12),
      ),
      child: LayoutBuilder(builder: (context, box) => Row(children: [
        Container(
          constraints: BoxConstraints(maxWidth: box.maxWidth * 0.72),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            color: full ? color : color.withValues(alpha: 0.13),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: full ? color : color.withValues(alpha: 0.5)),
          ),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Icon(icon, color: ink, size: 13),
            const SizedBox(width: 6),
            Flexible(
              child: Text(label,
                  style: TextStyle(color: ink, fontSize: 13, fontWeight: FontWeight.w700)),
            ),
          ]),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(text,
              textAlign: TextAlign.right,
              style: const TextStyle(color: Colors.white70, fontSize: 13, height: 1.25)),
        ),
      ])),
    );
  }
}
