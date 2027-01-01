import 'package:flutter/material.dart';

/// Une sortie de l'historique partagé, telle que listée par la RPC
/// `get_shared_rides` : de quoi la nommer et la choisir, sans son tracé.
class SharedRide {
  final String id;
  final DateTime? startedAt;
  final String status;
  final String? name;
  final String? practice;
  final double? distanceMeters;
  final Duration? duration;

  const SharedRide({
    required this.id,
    this.startedAt,
    this.status = 'unknown',
    this.name,
    this.practice,
    this.distanceMeters,
    this.duration,
  });

  factory SharedRide.fromJson(Map<String, dynamic> json) {
    final name = (json['name'] as String?)?.trim();
    final seconds = json['duration_s'] as num?;
    return SharedRide(
      id: '${json['id']}',
      startedAt: DateTime.tryParse('${json['started_at'] ?? ''}')?.toLocal(),
      status: json['status'] as String? ?? 'unknown',
      name: name == null || name.isEmpty ? null : name,
      practice: json['practice'] as String?,
      distanceMeters: (json['distance_m'] as num?)?.toDouble(),
      duration: seconds == null ? null : Duration(seconds: seconds.round()),
    );
  }

  IconData get icon => switch (practice) {
        'vtt' => Icons.directions_bike,
        'enduro' => Icons.two_wheeler,
        'route' => Icons.pedal_bike,
        'marche' => Icons.directions_walk,
        'running' => Icons.directions_run,
        _ => Icons.explore_outlined,
      };

  /// « Dim. 27 déc. 2026 »
  String get dateLabel {
    final d = startedAt;
    if (d == null) return 'Date inconnue';
    const days = ['Lun.', 'Mar.', 'Mer.', 'Jeu.', 'Ven.', 'Sam.', 'Dim.'];
    const months = ['janv.', 'févr.', 'mars', 'avr.', 'mai', 'juin',
                    'juil.', 'août', 'sept.', 'oct.', 'nov.', 'déc.'];
    return '${days[d.weekday - 1]} ${d.day} ${months[d.month - 1]} ${d.year}';
  }

  /// Nom à afficher, sans la date de la sortie que l'app y inscrit d'office
  /// (« Prat d'albis. 28 déc 2026 · matin » → « Prat d'albis · matin ») : elle
  /// est toujours affichée juste à côté. Une autre date que celle du départ est
  /// gardée, elle informe. S'il ne reste que le moment de la journée, ou rien :
  /// « Sortie · midi », « Sortie ». Null si la sortie n'a pas de nom.
  String? get displayName {
    final full = name;
    final d = startedAt;
    if (full == null || d == null) return full;
    // Le téléphone abrège en trois lettres : jan, fév, mar, aoû, sep…
    const months = ['janv?(?:ier)?', 'févr?(?:ier)?', 'mars?', 'avr(?:il)?', 'mai', 'juin',
                    'juil(?:let)?', 'août?', 'sept?(?:embre)?', 'oct(?:obre)?',
                    'nov(?:embre)?', 'déc(?:embre)?'];
    const weekday = r'(?:(?:lun|mar|mer|jeu|ven|sam|dim)(?:di|credi|dredi|edi|anche)?\.?\s+)?';
    // « Sortie du sam. 3 oct » : la préposition part avec la date.
    const preposition = r'(?:(?:du|le)\s+)?';
    final day = '0?${d.day}';
    final month = '0?${d.month}';
    final date = '(?:$day(?:er)?\\s+${months[d.month - 1]}\\.?(?:\\s+${d.year})?'
        '|$day[/.-]$month[/.-](?:${d.year}|${d.year % 100})'
        '|${d.year}-$month-$day)';
    const separators = r'[\s.,;:·|()–—-]*';
    final stripped = full
        .replaceFirst(
            RegExp('$separators(?<![\\p{L}\\d])$preposition$weekday$date(?![\\p{L}\\d])$separators',
                caseSensitive: false, unicode: true),
            ' · ')
        .replaceAll(RegExp(r'^[\s·]+|[\s·]+$'), '');
    if (stripped.isEmpty) return 'Sortie';
    const moments = {'matin', 'midi', 'après-midi', 'soir', 'nuit'};
    return moments.contains(stripped.toLowerCase())
        ? 'Sortie · ${stripped.toLowerCase()}'
        : stripped;
  }

  /// « Décembre 2026 » : titre de groupe dans la liste.
  String get monthLabel {
    final d = startedAt;
    if (d == null) return 'Date inconnue';
    const months = ['Janvier', 'Février', 'Mars', 'Avril', 'Mai', 'Juin',
                    'Juillet', 'Août', 'Septembre', 'Octobre', 'Novembre', 'Décembre'];
    return '${months[d.month - 1]} ${d.year}';
  }

  /// « 43,5 km · 2h05 ». Vide tant que la sortie n'est pas terminée.
  String get statsLabel {
    final m = distanceMeters;
    final t = duration;
    return [
      if (m != null)
        m < 1000
            ? '${m.toStringAsFixed(0)} m'
            : '${(m / 1000).toStringAsFixed(1).replaceAll('.', ',')} km',
      if (t != null)
        t.inHours > 0
            ? '${t.inHours}h${(t.inMinutes % 60).toString().padLeft(2, '0')}'
            : '${t.inMinutes} min',
    ].join(' · ');
  }
}

/// Historique partagé d'un compte : ses sorties, de la plus récente à la plus
/// ancienne, et celle qui est en direct le cas échéant.
class SharedHistory {
  final List<SharedRide> rides;
  final String? liveId;

  const SharedHistory({this.rides = const [], this.liveId});

  factory SharedHistory.fromJson(Map<String, dynamic> json) => SharedHistory(
        rides: ((json['rides'] as List?) ?? const [])
            .map((r) => SharedRide.fromJson(Map<String, dynamic>.from(r as Map)))
            .toList(),
        liveId: json['live_id'] as String?,
      );

  int _indexOf(String? id) => rides.indexWhere((r) => r.id == id);

  SharedRide? byId(String? id) {
    final i = _indexOf(id);
    return i < 0 ? null : rides[i];
  }

  /// Sortie à ouvrir : celle demandée par l'URL si elle existe encore, sinon le
  /// direct, sinon la plus récente. Null si l'historique est vide.
  String? initialId(String? requested) =>
      byId(requested)?.id ?? byId(liveId)?.id ?? (rides.isEmpty ? null : rides.first.id);

  SharedHistory without(String? id) => SharedHistory(
        rides: [for (final r in rides) if (r.id != id) r],
        liveId: liveId == id ? null : liveId,
      );

  /// Sortie précédente dans le temps (flèche ‹).
  String? olderThan(String? id) {
    final i = _indexOf(id);
    return i < 0 || i + 1 >= rides.length ? null : rides[i + 1].id;
  }

  /// Sortie suivante dans le temps (flèche ›).
  String? newerThan(String? id) {
    final i = _indexOf(id);
    return i <= 0 ? null : rides[i - 1].id;
  }
}

const Color _kViolet = Color(0xFF8B5CF6);
const Color _kLive = Color(0xFFD946EF);

BoxDecoration _barDecoration(double radius) => BoxDecoration(
      color: const Color(0xFF0E1013).withValues(alpha: 0.92),
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(color: Colors.white.withValues(alpha: 0.10)),
      boxShadow: [
        BoxShadow(color: Colors.black.withValues(alpha: 0.4), blurRadius: 16, offset: const Offset(0, 4)),
      ],
    );

/// Barre « ‹ sortie affichée › ☰ » : passe d'une sortie à l'autre et ouvre la
/// liste.
class RideNavigatorBar extends StatelessWidget {
  final SharedHistory history;
  final String? selectedId;

  /// Le chrono du téléphone retire les pauses : à préciser quand la durée totale,
  /// affichée plus bas, n'est pas la même.
  final bool withoutPauses;

  /// Sortie demandée mais pas encore chargée : un indicateur le signale.
  final bool loading;
  final bool listOpen;
  final ValueChanged<String> onSelect;
  final VoidCallback onToggleList;

  const RideNavigatorBar({
    super.key,
    required this.history,
    required this.selectedId,
    required this.onSelect,
    required this.onToggleList,
    this.withoutPauses = false,
    this.loading = false,
    this.listOpen = false,
  });

  Widget _button(IconData icon, String tooltip, VoidCallback? onTap, {bool active = false}) {
    return IconButton(
      onPressed: onTap,
      tooltip: tooltip,
      icon: Icon(icon, size: 24),
      color: active ? _kViolet : Colors.white,
      disabledColor: Colors.white24,
    );
  }

  /// Si la place manque, c'est le nom qui se tronque — jamais la distance ni la
  /// durée.
  Widget _subtitle(SharedRide ride) {
    const style = TextStyle(color: Colors.white60, fontSize: 12, fontWeight: FontWeight.w500);
    final name = ride.displayName;
    final stats = '${ride.statsLabel}'
        '${withoutPauses && ride.duration != null ? ' hors pauses' : ''}';
    return LayoutBuilder(
      // Petit téléphone : la précision prend la place du nom, sans se tronquer.
      builder: (_, box) => withoutPauses && box.maxWidth < 200
          ? FittedBox(fit: BoxFit.scaleDown, child: Text(stats, maxLines: 1, style: style))
          : Row(mainAxisAlignment: MainAxisAlignment.center, children: [
        if (name != null)
          Flexible(child: Text(name, maxLines: 1, overflow: TextOverflow.ellipsis, style: style)),
        if (stats.isNotEmpty)
          ConstrainedBox(
            // Très gros caractères : ne jamais déborder de la barre.
            constraints: BoxConstraints(maxWidth: box.maxWidth),
            child: Text(name == null ? stats : ' · $stats',
                maxLines: 1, overflow: TextOverflow.ellipsis, style: style),
          ),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ride = history.byId(selectedId);
    final older = history.olderThan(selectedId);
    final newer = history.newerThan(selectedId);
    final isLive = ride != null && ride.id == history.liveId;

    return Container(
      height: 52,
      decoration: _barDecoration(16),
      child: Material(
        type: MaterialType.transparency,
        child: Row(children: [
          _button(Icons.chevron_left, 'Sortie précédente',
              older == null ? null : () => onSelect(older)),
          Expanded(
            child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
              Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                if (loading)
                  const Padding(
                    padding: EdgeInsets.only(right: 8),
                    child: SizedBox(
                      width: 12, height: 12,
                      child: CircularProgressIndicator(strokeWidth: 2, color: _kViolet),
                    ),
                  ),
                Flexible(
                  child: Text(ride?.dateLabel ?? '',
                      maxLines: 1, overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w700)),
                ),
              ]),
              if (isLive)
                const Text('En direct',
                    maxLines: 1, overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: _kLive, fontSize: 12, fontWeight: FontWeight.w700))
              else if (ride != null)
                _subtitle(ride),
            ]),
          ),
          _button(Icons.chevron_right, 'Sortie suivante',
              newer == null ? null : () => onSelect(newer)),
          _button(Icons.format_list_bulleted, 'Toutes les sorties', onToggleList, active: listOpen),
        ]),
      ),
    );
  }
}

/// Bandeau affiché quand un direct tourne pendant qu'on consulte une autre
/// sortie : on le propose, on ne bascule jamais d'office.
class LiveRideBanner extends StatelessWidget {
  final VoidCallback onTap;
  const LiveRideBanner({super.key, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: _kLive,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: const SizedBox(
          height: 42,
          child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            Icon(Icons.sensors, color: Colors.white, size: 18),
            SizedBox(width: 8),
            Flexible(
              child: Text('Sortie en cours — rejoindre',
                  maxLines: 1, overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w700)),
            ),
          ]),
        ),
      ),
    );
  }
}

/// Liste des sorties groupées par mois, de la plus récente à la plus ancienne.
/// Prend la hauteur que lui laisse son parent.
class RideHistoryList extends StatelessWidget {
  final SharedHistory history;
  final String? selectedId;
  final ValueChanged<String> onSelect;

  /// Faux dans une page qui défile déjà.
  final bool scrollable;

  const RideHistoryList({
    super.key,
    required this.history,
    required this.selectedId,
    required this.onSelect,
    this.scrollable = true,
  });

  @override
  Widget build(BuildContext context) {
    final rides = history.rides;
    return Container(
      decoration: _barDecoration(20),
      clipBehavior: Clip.antiAlias,
      child: Material(
        type: MaterialType.transparency,
        child: ListView.builder(
          shrinkWrap: true,
          physics: scrollable ? null : const NeverScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(10, 6, 10, 12),
          itemCount: rides.length,
          itemBuilder: (context, i) {
            final ride = rides[i];
            final newMonth = i == 0 || rides[i - 1].monthLabel != ride.monthLabel;
            if (!newMonth) return _row(ride);
            return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(10, 14, 10, 6),
                child: Text(ride.monthLabel,
                    style: const TextStyle(color: Colors.white54, fontSize: 12.5, fontWeight: FontWeight.w700)),
              ),
              _row(ride),
            ]);
          },
        ),
      ),
    );
  }

  Widget _row(SharedRide ride) {
    final selected = ride.id == selectedId;
    final live = ride.id == history.liveId;
    final trailing = live
        ? 'En direct'
        : ride.status == 'finished' ? ride.statsLabel : 'Non clôturée';
    return ListTile(
      dense: true,
      selected: selected,
      selectedTileColor: _kViolet.withValues(alpha: 0.22),
      hoverColor: Colors.white.withValues(alpha: 0.05),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      contentPadding: const EdgeInsets.symmetric(horizontal: 10),
      leading: Icon(ride.icon, size: 20, color: live ? _kLive : Colors.white70),
      title: Text(ride.displayName ?? ride.dateLabel,
          maxLines: 1, overflow: TextOverflow.ellipsis,
          style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w600)),
      subtitle: ride.name == null
          ? null
          : Text(ride.dateLabel, style: const TextStyle(color: Colors.white54, fontSize: 12)),
      trailing: Text(trailing,
          style: TextStyle(
              color: live ? _kLive : Colors.white60, fontSize: 12.5, fontWeight: FontWeight.w600)),
      onTap: () => onSelect(ride.id),
    );
  }
}
