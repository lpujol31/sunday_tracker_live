import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:latlong2/latlong.dart';

import 'live_status.dart';

enum GuardianState {
  /// Immobile, et aucune réponse à « Tout va bien ? » dans le délai.
  alerted,

  /// « Je vais bien » après une alerte.
  cleared,
}

/// Ange gardien de l'app mobile, publié dans `ride_json['guardian']` pendant le
/// direct : {state: alerted|cleared, since, alertedAt, clearedAt}.
class GuardianNotice {
  final GuardianState state;

  /// Heure de l'alerte, ou de la réponse positive.
  final DateTime? at;
  final DateTime? stillSince;

  const GuardianNotice({required this.state, this.at, this.stillSince});

  /// Null pour un état que cette page ne connaît pas : annoncer « tout va bien »
  /// par défaut serait dangereux.
  static GuardianNotice? parse(Object? raw) {
    if (raw is! Map) return null;
    DateTime? time(String key) => DateTime.tryParse('${raw[key]}');
    return switch (raw['state']) {
      'alerted' => GuardianNotice(
          state: GuardianState.alerted, at: time('alertedAt'), stillSince: time('since')),
      'cleared' => GuardianNotice(state: GuardianState.cleared, at: time('clearedAt')),
      _ => null,
    };
  }

  /// L'alerte tient jusqu'à une réponse positive ou la fin de la sortie, même si
  /// le téléphone bouge ou ne répond plus. La réponse positive s'efface au
  /// déplacement suivant.
  bool isVisible({required bool finished, required Standstill? standstill}) {
    if (finished) return false;
    if (state == GuardianState.alerted) return true;
    final answeredAt = at;
    return answeredAt != null &&
        !(standstill != null && standstill.since.isAfter(answeredAt));
  }
}

String _hhmm(DateTime at) => DateFormat('HH:mm').format(at.toLocal());

/// Bandeau rouge d'alerte, ou ligne verte discrète une fois l'alerte levée.
class GuardianBanner extends StatelessWidget {
  final GuardianNotice notice;
  final LatLng? position;
  final DateTime? positionAt;
  final VoidCallback onOpenPosition;

  const GuardianBanner({
    super.key,
    required this.notice,
    required this.position,
    required this.positionAt,
    required this.onOpenPosition,
  });

  static const _detail = TextStyle(
      color: Colors.white, fontSize: 13, height: 1.35, fontWeight: FontWeight.w500);

  @override
  Widget build(BuildContext context) => switch (notice.state) {
    GuardianState.alerted => _alert(),
    GuardianState.cleared => _cleared(),
  };

  Widget _cleared() => Container(
    padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
    decoration: BoxDecoration(
      color: const Color(0xFF12261A).withValues(alpha: 0.92),
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: const Color(0xFF4ADE80).withValues(alpha: 0.45)),
    ),
    child: Row(mainAxisSize: MainAxisSize.min, children: [
      const Icon(Icons.check_circle_outline, color: Color(0xFF4ADE80), size: 16),
      const SizedBox(width: 7),
      Flexible(
        child: Text('A confirmé que tout va bien à ${_hhmm(notice.at!)}',
            style: const TextStyle(
                color: Color(0xFF86EFAC), fontSize: 13, fontWeight: FontWeight.w600)),
      ),
    ]),
  );

  Widget _alert() {
    final at = notice.at, since = notice.stillSince, here = position, hereAt = positionAt;
    return Container(
      padding: const EdgeInsets.fromLTRB(13, 10, 13, 10),
      decoration: BoxDecoration(
        color: const Color(0xFFC62828),
        borderRadius: BorderRadius.circular(14),
        boxShadow: const [BoxShadow(color: Colors.black54, blurRadius: 10)],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            const Icon(Icons.warning_amber_rounded, color: Colors.white, size: 22),
            const SizedBox(width: 8),
            Expanded(
              child: Text(at == null ? 'Alerte : aucune réponse' : 'Alerte à ${_hhmm(at)} : aucune réponse',
                  style: const TextStyle(
                      color: Colors.white, fontSize: 15.5, height: 1.2, fontWeight: FontWeight.w700)),
            ),
          ]),
          const SizedBox(height: 5),
          Text(
            since == null ? 'Essaie de l\'appeler' : 'Immobile depuis ${_hhmm(since)}, essaie de l\'appeler',
            style: _detail,
          ),
          if (here != null && hereAt != null)
            // Une seule ligne : des coordonnées coupées se dictent mal.
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                'Dernière position à ${_hhmm(hereAt)} : '
                '${here.latitude.toStringAsFixed(5)}, ${here.longitude.toStringAsFixed(5)}',
                style: _detail,
              ),
            ),
          if (here != null) ...[
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              height: 44,
              child: FilledButton.icon(
                onPressed: onOpenPosition,
                style: FilledButton.styleFrom(
                  backgroundColor: Colors.white,
                  foregroundColor: const Color(0xFFB71C1C),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                ),
                icon: const Icon(Icons.map_outlined, size: 18),
                label: const Text('Ouvrir la position',
                    style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700)),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
