import 'package:flutter/material.dart';

import 'live_status.dart';
import 'live_styles.dart';
import 'trace_overlay.dart';

/// Ouvre la fiche « Comprendre le suivi », destinée à qui regarde un direct.
void showLiveHelp(BuildContext context) {
  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: const Color(0xFF1B1B1B),
    constraints: BoxConstraints(
        maxWidth: 560, maxHeight: MediaQuery.sizeOf(context).height * 0.88),
    shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
    builder: (_) => const LiveHelp(),
  );
}

/// Bouton « ? ». L'icône se cale en haut à droite ou au centre d'une zone
/// tactile de 48 px.
class LiveHelpButton extends StatelessWidget {
  final Alignment alignment;
  const LiveHelpButton({super.key, this.alignment = Alignment.center});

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
          onTap: () => showLiveHelp(context),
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

/// Les durées viennent des seuils de live_status.dart, et les pastilles de
/// live_styles.dart : la fiche suit la page.
class LiveHelp extends StatelessWidget {
  const LiveHelp({super.key});

  @override
  Widget build(BuildContext context) {
    final still = kMovingWithin.inMinutes;
    final weak = kSignalWeakAfter.inMinutes;
    final lost = kSignalLostAfter.inMinutes;
    return SafeArea(
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 8, 0),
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
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              _section('Statut'),
              _state(LiveState.moving, 'En mouvement', 'Le téléphone se déplace.'),
              _state(LiveState.stopped, 'À l\'arrêt',
                  'Pas de déplacement depuis $still min ou plus, mais le téléphone a '
                  'donné signe de vie récemment. Le plus souvent, une simple halte.'),
              _state(LiveState.paused, 'Ride en pause',
                  'La sortie a été mise en pause sur le téléphone.'),
              _state(LiveState.noSignal, 'Plus de signal',
                  'Le téléphone ne répond plus depuis $lost min : zone sans réseau, '
                  'téléphone éteint… Ce n\'est pas forcément un problème. Le tracé se '
                  'complète au retour du réseau.'),
              _state(LiveState.noNews, 'Pas de nouvelle position',
                  'Rien reçu depuis $lost min. La personne est à l\'arrêt ou hors '
                  'réseau : on ne peut pas savoir.'),
              _section('Indicateurs'),
              _row(Icons.place, const Color(0xFFD946EF), 'Dernière position',
                  'L\'âge du dernier point GPS. Il augmente pendant un arrêt : c\'est normal.'),
              _row(Icons.signal_cellular_alt, const Color(0xFF4ADE80), 'Signal',
                  'Reçu : contact avec le téléphone il y a moins de $weak min. '
                  'Faible : entre $weak et $lost min.'),
              _row(Icons.battery_std, const Color(0xFF4ADE80), 'Batterie',
                  'Celle du téléphone suivi. Alerte rouge sous $kLowBatteryPercent %.'),
              _section('Carte'),
              _item(
                Container(
                  width: 20, height: 6,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(3),
                    gradient: const LinearGradient(colors: kTraceGradient),
                  ),
                ),
                'Tracé',
                'De l\'orange (départ) au violet (dernière position). Les flèches '
                'donnent le sens. La page se met à jour toute seule.',
              ),
              _section('Alerte'),
              _row(Icons.warning_amber_rounded, const Color(0xFFEF5350), 'Bandeau rouge',
                  'Longue immobilité, et aucune réponse à la question « Tout va bien ? » '
                  'posée par le téléphone. Dans ce cas, il faut appeler la personne.'),
            ]),
          ),
        ),
      ]),
    );
  }

  Widget _section(String title) => Padding(
    padding: const EdgeInsets.only(top: 14, bottom: 2),
    child: Text(title,
        style: const TextStyle(color: Colors.white54, fontSize: 13, fontWeight: FontWeight.w700)),
  );

  Widget _state(LiveState state, String title, String text) =>
      _row(liveStateIcon(state), liveStateColor(state), title, text);

  Widget _row(IconData icon, Color color, String title, String text) =>
      _item(Icon(icon, color: color, size: 20), title, text);

  Widget _item(Widget leading, String title, String text) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 7),
    child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      SizedBox(width: 20, height: 20, child: Center(child: leading)),
      const SizedBox(width: 12),
      Expanded(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(title,
              style: const TextStyle(color: Colors.white, fontSize: 14.5, fontWeight: FontWeight.w600)),
          const SizedBox(height: 2),
          Text(text, style: const TextStyle(color: Colors.white70, fontSize: 13.5, height: 1.4)),
        ]),
      ),
    ]),
  );
}
