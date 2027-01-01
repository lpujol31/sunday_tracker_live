import 'package:flutter/material.dart';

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
