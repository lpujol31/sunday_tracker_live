import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:sunday_core/ride_journal.dart';

export 'package:sunday_core/ride_journal.dart';

/// Ce que montre le journal. Une pause est un événement, pas un point posé.
enum JournalFilter {
  all('Tout'),
  points('Mes points'),
  events('Événements');

  final String label;
  const JournalFilter(this.label);

  bool accepts(JournalEntry e) => switch (this) {
    all => true,
    points => e.isPoint,
    events => !e.isPoint,
  };
}

/// Journal destiné aux proches. Les listes absentes (anciennes sorties) valent
/// vide. La question disparaît dès qu'elle a une suite : son heure passe sous la
/// réponse et sous l'alerte.
List<JournalEntry> liveJournalOf({
  required List<Map<String, dynamic>> checkpoints,
  Object? guardianLog,
  Object? events,
}) {
  final log = guardianLog is List ? guardianLog : const [];
  final askedAt = <DateTime, DateTime>{};
  for (final g in log.whereType<Map>()) {
    final asked = DateTime.tryParse('${g['askedAt']}');
    if (asked == null) continue;
    for (final key in ['answeredAt', 'alertedAt', 'clearedAt']) {
      final at = DateTime.tryParse('${g[key]}');
      if (at != null) askedAt[at.toLocal()] = asked.toLocal();
    }
  }
  return [
    for (final e in buildRideJournal(
      waypoints: checkpoints,
      guardianLog: log,
      events: events is List ? events : null,
      forFamily: true,
    ))
      if (_followsQuestion(e.kind) && askedAt[e.at] != null)
        JournalEntry(
          at: e.at, kind: e.kind, title: e.title, tone: e.tone,
          detail: 'Demandé à ${DateFormat('HH:mm').format(askedAt[e.at]!)}',
        )
      else
        e,
  ];
}

bool _followsQuestion(JournalKind kind) => switch (kind) {
  JournalKind.answered || JournalKind.moved || JournalKind.alert || JournalKind.cleared => true,
  _ => false,
};

/// Rang de la dernière position dans [journal] pendant le direct : un événement
/// peut lui être postérieur, le téléphone n'envoyant rien quand il est immobile.
int lastPositionRank(List<JournalEntry> journal, DateTime? at) => at == null
    ? journal.length
    : journal.where((e) => !e.at.isAfter(at)).length;

/// Le rouge est réservé à une alerte restée sans réponse.
Color journalToneColor(JournalTone tone) => switch (tone) {
  JournalTone.neutral => const Color(0xFF64748B),
  JournalTone.good => const Color(0xFF15803D),
  JournalTone.warning => const Color(0xFFB45309),
  JournalTone.alert => const Color(0xFFC62828),
};

/// Filtres du journal, masqués par l'appelant quand ils ne trieraient rien.
class JournalFilterBar extends StatelessWidget {
  final JournalFilter selected;
  final ValueChanged<JournalFilter> onSelect;
  const JournalFilterBar({super.key, required this.selected, required this.onSelect});

  /// Il faut des points ET des événements pour que filtrer ait un sens.
  static bool isUseful(List<JournalEntry> journal) =>
      journal.any((e) => e.isPoint) && journal.any((e) => !e.isPoint);

  @override
  Widget build(BuildContext context) => Wrap(spacing: 8, children: [
    for (final f in JournalFilter.values)
      Semantics(
        button: true,
        selected: f == selected,
        child: MouseRegion(
          cursor: SystemMouseCursors.click,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => onSelect(f),
            // 44 px au doigt, pour une pastille plus discrète à l'œil.
            child: SizedBox(
              height: 44,
              child: Center(
                widthFactor: 1,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: f == selected
                        ? const Color(0xFF8B5CF6).withValues(alpha: 0.28)
                        : Colors.white.withValues(alpha: 0.06),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                        color: f == selected ? const Color(0xFF8B5CF6) : Colors.white24),
                  ),
                  child: Text(f.label,
                      style: TextStyle(
                          color: f == selected ? Colors.white : Colors.white70,
                          fontSize: 12.5, fontWeight: FontWeight.w600)),
                ),
              ),
            ),
          ),
        ),
      ),
  ]);
}
