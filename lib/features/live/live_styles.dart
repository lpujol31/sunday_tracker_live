import 'package:flutter/material.dart';

import 'live_status.dart';

/// Couleur et icône de chaque donnée de la sortie, communes au web et au
/// mobile : une donnée se reconnaît à son apparence, quel que soit l'écran.
enum LiveMetric {
  start(Icons.play_arrow, Color(0xFFFF8A00)),
  arrival(Icons.sports_score_sharp, Color(0xFF6D28D9)),
  distance(Icons.add_road, Color(0xFF8B5CF6)),

  /// Temps de roulage, pauses déduites.
  movingTime(Icons.timer_outlined, Color(0xFF4ADE80)),

  /// Temps écoulé depuis le départ, pauses comprises.
  elapsedTime(Icons.schedule, Colors.white);

  const LiveMetric(this.icon, this.color);

  final IconData icon;
  final Color color;
}

/// Icône et couleur d'un statut du direct, communes à la pastille et à l'aide.
IconData liveStateIcon(LiveState state) => switch (state) {
  LiveState.moving || LiveState.inProgress => Icons.circle,
  LiveState.stopped => Icons.stop_circle,
  LiveState.paused => Icons.pause_circle,
  LiveState.noNews => Icons.schedule,
  LiveState.noSignal => Icons.signal_cellular_off,
  LiveState.outdated => Icons.sync_problem,
  LiveState.finished => Icons.check_circle,
  LiveState.unknown => Icons.help,
};

Color liveStateColor(LiveState state) => switch (state) {
  // Violet : couleur du ride en cours (pastille « dernière position »).
  LiveState.moving || LiveState.inProgress => const Color(0xFF8B5CF6),
  LiveState.stopped => const Color(0xFFA8B3C4),
  LiveState.paused => const Color(0xFFFACC15),
  LiveState.noNews || LiveState.outdated => const Color(0xFFFB923C),
  LiveState.noSignal => const Color(0xFFEF4444),
  LiveState.finished => const Color(0xFF4CAF50),
  LiveState.unknown => Colors.grey,
};
