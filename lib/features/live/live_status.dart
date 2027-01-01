import 'package:latlong2/latlong.dart';

/// État d'une sortie vu de la page live. L'ordre de priorité est celui de
/// [liveStateOf].
enum LiveState {
  /// Déplacement réel récent, petits écarts du GPS exclus.
  moving,

  /// En cours, sans rien de plus à affirmer : au départ, par exemple.
  inProgress,

  /// Le téléphone répond, mais n'a pas bougé depuis [kMovingWithin].
  stopped,
  paused,

  /// Silence d'un téléphone qui ne transmet pas `last_contact_at` : il n'envoie
  /// rien quand il ne bouge pas, donc immobile et hors réseau se ressemblent.
  noNews,

  /// Silence d'un téléphone qui transmet `last_contact_at` : il est injoignable.
  noSignal,

  /// La page elle-même ne reçoit plus rien (connexion de qui regarde, ou
  /// actualisation coupée) : le silence ne dit rien du téléphone.
  outdated,
  finished,
  unknown,
}

enum SignalLevel { good, weak, lost, undetermined }

/// Sans déplacement réel depuis ce délai, la personne est à l'arrêt.
const Duration kMovingWithin = Duration(minutes: 2);

/// Sans aucun contact depuis ce délai, on ne se prononce plus sur la sortie.
const Duration kSignalLostAfter = Duration(minutes: 5);

/// « Signal reçu » en deçà, « Signal faible » au-delà. Le téléphone donne signe de
/// vie toutes les 60 à 120 s et la page interroge toutes les 30 s : à 2 min,
/// l'indicateur clignoterait sur un signal normal.
const Duration kSignalWeakAfter = Duration(minutes: 3);

/// Sans chargement réussi depuis ce délai, la page est périmée. Supérieur au plus
/// long intervalle d'actualisation (60 s), y compris pour un onglet en veille.
const Duration kPageOutdatedAfter = Duration(minutes: 3);

/// Rayon dans lequel les écarts du GPS ne comptent pas comme un déplacement.
const double kGpsDriftMeters = 25;

/// Avance tolérée d'une heure de pause sur l'horloge du navigateur.
const Duration kClockTolerance = Duration(minutes: 2);

/// En dessous, la batterie est signalée.
const int kLowBatteryPercent = 15;

bool isLowBattery(int? level) => level != null && level < kLowBatteryPercent;

/// Dernier signe de vie du téléphone.
///
/// [pauseEvents] : heures de pause et de reprise. Le téléphone les écrit sans
/// fuseau horaire : lues depuis un autre pays, elles peuvent tomber dans le futur
/// et masqueraient une perte de signal. Celles-là sont ignorées.
/// [reported] : `last_contact_at`, null tant que l'app ne l'envoie pas.
DateTime? lastContactOf({
  required DateTime? lastFix,
  required Iterable<DateTime> pauseEvents,
  required DateTime? reported,
  required DateTime now,
}) {
  final limit = now.add(kClockTolerance);
  DateTime? latest;
  for (final at in [
    ?lastFix,
    ?reported,
    ...pauseEvents.where((at) => !at.isAfter(limit)),
  ]) {
    if (latest == null || at.isAfter(latest)) latest = at;
  }
  return latest;
}

/// Depuis quand la personne n'a pas quitté l'endroit où elle est. [hasMoved] :
/// elle s'est déjà déplacée pour de bon depuis le début de la trace.
typedef Standstill = ({DateTime since, bool hasMoved});

/// [fixes] : positions de la plus récente à la plus ancienne. Un point isolé hors
/// du rayon [kGpsDriftMeters] est un saut du GPS ; deux de suite, un déplacement.
Standstill? standstillOf(List<(DateTime, LatLng)> fixes) {
  if (fixes.isEmpty) return null;
  const distance = Distance();
  final here = fixes.first.$2;
  bool away(int i) =>
      distance.as(LengthUnit.Meter, here, fixes[i].$2) > kGpsDriftMeters;
  var since = fixes.first.$1;
  for (var i = 1; i < fixes.length; i++) {
    if (away(i)) {
      if (i + 1 == fixes.length || away(i + 1)) return (since: since, hasMoved: true);
    } else {
      since = fixes[i].$1;
    }
  }
  return (since: since, hasMoved: false);
}

/// Depuis quand la personne est immobile, telle qu'affichée partout (statut et
/// alerte). Une reprise de pause relance le décompte, comme sur le téléphone.
/// [resumes] : heures de reprise ; une heure dans le futur est ignorée, cf.
/// [lastContactOf].
DateTime? stillSinceOf({
  required Standstill? standstill,
  required Iterable<DateTime> resumes,
  required DateTime now,
}) {
  if (standstill == null) return null;
  final limit = now.add(kClockTolerance);
  return resumes
      .where((at) => !at.isAfter(limit))
      .fold<DateTime>(standstill.since, (a, b) => b.isAfter(a) ? b : a);
}

/// Heure de fin d'une sortie terminée : `endTime` si le téléphone l'envoie, sinon
/// départ + chrono + pauses, le calcul que fait le téléphone lui-même. Jamais
/// avant le dernier événement connu : sans ces durées, c'est lui qui fait foi.
///
/// `safety_sessions.ended_at` n'est pas utilisé : il date l'enregistrement, et il
/// est décalé d'une à deux heures sur les anciennes sorties.
DateTime? rideEndOf({
  required DateTime? start,
  required Map? rideJson,
  required Iterable<DateTime> events,
}) {
  final active = rideJson?['durationSeconds'], paused = rideJson?['pausedSeconds'];
  final measured = DateTime.tryParse('${rideJson?['endTime']}') ??
      (start == null || active is! num
          ? null
          : start.add(Duration(seconds: (active + (paused is num ? paused : 0)).round())));
  DateTime? end = measured;
  for (final at in events) {
    if (end == null || at.isAfter(end)) end = at;
  }
  return end;
}

/// [status] : colonne `safety_sessions.status`. [lastContact] : cf.
/// [lastContactOf]. [reportsContact] : `last_contact_at` est renseigné.
/// [loadedAt] : dernier chargement réussi de la page.
LiveState liveStateOf({
  required String status,
  required DateTime? lastContact,
  required bool reportsContact,
  required Standstill? standstill,
  required DateTime? loadedAt,
  required DateTime now,
}) {
  if (status == 'finished') return LiveState.finished;
  if (lastContact == null || (status != 'in_progress' && status != 'paused')) {
    return LiveState.unknown;
  }
  if (loadedAt != null && now.difference(loadedAt) >= kPageOutdatedAfter) {
    return LiveState.outdated;
  }
  if (now.difference(lastContact) >= kSignalLostAfter) {
    return reportsContact ? LiveState.noSignal : LiveState.noNews;
  }
  if (status == 'paused') return LiveState.paused;
  if (standstill == null) return LiveState.inProgress;
  if (now.difference(standstill.since) >= kMovingWithin) return LiveState.stopped;
  return standstill.hasMoved ? LiveState.moving : LiveState.inProgress;
}

/// Indicateur de signal, dérivé de l'état pour ne jamais le contredire.
SignalLevel signalLevelOf(LiveState state, Duration contactAge) => switch (state) {
  LiveState.noSignal => SignalLevel.lost,
  LiveState.noNews || LiveState.outdated => SignalLevel.undetermined,
  _ => contactAge < kSignalWeakAfter ? SignalLevel.good : SignalLevel.weak,
};

/// « à l'instant », « il y a 40 s », « il y a 2 min », « il y a 1 h 05 ».
String positionAgeLabel(Duration age) {
  // Horloges du téléphone et du navigateur légèrement décalées : jamais négatif.
  if (age.inSeconds < 10) return 'à l\'instant';
  return 'il y a ${durationLabel(age)}';
}

/// « 40 s », « 2 min », « 1 h 05 », « 2 j ».
String durationLabel(Duration d) {
  if (d.inMinutes < 1) return '${d.inSeconds} s';
  if (d.inHours < 1) return '${d.inMinutes} min';
  if (d.inDays < 1) {
    return '${d.inHours} h ${(d.inMinutes % 60).toString().padLeft(2, '0')}';
  }
  return '${d.inDays} j';
}
