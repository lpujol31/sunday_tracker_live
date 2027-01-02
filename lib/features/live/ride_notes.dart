import 'package:flutter/material.dart';

/// Couleur des notes, la même que dans l'app mobile.
const Color kNoteColor = Color(0xFFFFB74D);

IconData practiceIcon(String? practice) => switch (practice) {
  'vtt' => Icons.directions_bike,
  'enduro' => Icons.two_wheeler,
  'route' => Icons.pedal_bike,
  'marche' => Icons.directions_walk,
  'running' => Icons.directions_run,
  _ => Icons.explore_outlined,
};

/// Null pour une pratique absente ou inconnue : rien n'est affiché.
String? practiceLabel(String? practice) => switch (practice) {
  'vtt' => 'VTT',
  'enduro' => 'Enduro',
  'route' => 'Route',
  'marche' => 'Marche',
  'running' => 'Running',
  'autre' => 'Autre',
  _ => null,
};

/// Pratique et notes d'une sortie, en lecture seule. Les notes des points de
/// passage arrivent déjà avec le journal.
class RideNotes {
  final String? practice;
  final String? ride;

  /// Notes posées sur le départ et l'arrivée.
  final String? start, end;

  const RideNotes({this.practice, this.ride, this.start, this.end});

  /// [details] : fiche de la sortie enregistrée, renvoyée par la base pour une
  /// sortie terminée. Elle l'emporte, même vide : une note effacée sur le
  /// téléphone doit disparaître ici. [rideJson] : ce qu'envoie le direct.
  factory RideNotes.of({Object? details, Object? rideJson}) {
    final json = rideJson is Map ? rideJson : const {};
    final source = details is Map ? details : json;
    Object? noteOf(Object? point) => point is Map ? point['note'] : null;
    return RideNotes(
      practice: _text(source['practice']),
      ride: _text(source['note']),
      start: _text(noteOf(json['startPoint'])),
      end: _text(noteOf(json['endPoint'])),
    );
  }

  /// Une note à lire dans le Journal, hors points de passage.
  bool get hasNote => ride != null || start != null || end != null;

  static String? _text(Object? raw) {
    final text = raw is String ? raw.trim() : '';
    return text.isEmpty ? null : text;
  }
}

/// Étiquette « VTT », posée au bout de la ligne de titre.
class PracticeTag extends StatelessWidget {
  final String practice;

  /// L'icône seule, quand le titre manque de place.
  final bool iconOnly;
  const PracticeTag(this.practice, {super.key, this.iconOnly = false});

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
    decoration: BoxDecoration(
      color: const Color(0xFF8B5CF6).withValues(alpha: 0.22),
      borderRadius: BorderRadius.circular(11),
      border: Border.all(color: const Color(0xFFA78BFA)),
    ),
    child: Row(mainAxisSize: MainAxisSize.min, children: [
      Icon(practiceIcon(practice), color: const Color(0xFFDDD0FF), size: 14,
          semanticLabel: iconOnly ? practiceLabel(practice) : null),
      if (!iconOnly) ...[
        const SizedBox(width: 5),
        Text(practiceLabel(practice) ?? '',
            maxLines: 1,
            style: const TextStyle(
                color: Color(0xFFDDD0FF), fontSize: 12, height: 1.2, fontWeight: FontWeight.w700)),
      ],
    ]),
  );
}

/// Note de la sortie, sous la ligne « Départ » du journal.
class RideNoteText extends StatelessWidget {
  final String note;
  const RideNoteText(this.note, {super.key});

  @override
  Widget build(BuildContext context) => Text(note,
      style: const TextStyle(
          color: kNoteColor, fontSize: 12.5, height: 1.4, fontStyle: FontStyle.italic));
}
