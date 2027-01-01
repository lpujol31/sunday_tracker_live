/// État d'une sortie vu de la page live, déduit du statut déclaré par le
/// téléphone et de l'âge de la dernière position.
enum LiveState {
  /// Une position vient d'arriver. Le téléphone n'en relève que si l'on avance
  /// (un point tous les 5 m), donc la personne bouge.
  moving,

  /// En cours, mais sans position toute fraîche : arrêt court ou envoi en retard.
  inProgress,
  paused,

  /// Plus rien depuis [kSignalLostAfter]. Arrêt, pause et zone blanche se
  /// ressemblent vus d'ici — le téléphone n'envoie rien dans les trois cas : on
  /// n'affirme donc pas que la personne est en pause.
  noSignal,
  finished,
  unknown,
}

/// Le téléphone envoie ses points toutes les 15 s et la page interroge le serveur
/// toutes les 30 s par défaut : en roulant, une position a moins d'une minute.
const Duration kMovingWithin = Duration(minutes: 2);

/// Vingt envois manqués : ce n'est plus un simple retard.
const Duration kSignalLostAfter = Duration(minutes: 5);

/// En dessous, la batterie est signalée.
const int kLowBatteryPercent = 15;

bool isLowBattery(int? level) => level != null && level < kLowBatteryPercent;

/// [status] : colonne `safety_sessions.status`. [lastFix] : heure GPS de la
/// dernière position, et non son heure de réception.
LiveState liveStateOf({
  required String status,
  required DateTime? lastFix,
  required DateTime now,
}) {
  if (status == 'finished') return LiveState.finished;
  if (lastFix == null || (status != 'in_progress' && status != 'paused')) {
    return LiveState.unknown;
  }
  final age = now.difference(lastFix);
  if (age >= kSignalLostAfter) return LiveState.noSignal;
  if (status == 'paused') return LiveState.paused;
  return age < kMovingWithin ? LiveState.moving : LiveState.inProgress;
}

/// « à l'instant », « il y a 40 s », « il y a 2 min », « il y a 1 h 05 ».
String positionAgeLabel(Duration age) {
  // Horloges du téléphone et du navigateur légèrement décalées : jamais négatif.
  if (age.inSeconds < 10) return 'à l\'instant';
  if (age.inMinutes < 1) return 'il y a ${age.inSeconds} s';
  if (age.inHours < 1) return 'il y a ${age.inMinutes} min';
  if (age.inDays < 1) {
    return 'il y a ${age.inHours} h ${(age.inMinutes % 60).toString().padLeft(2, '0')}';
  }
  return 'il y a ${age.inDays} j';
}
