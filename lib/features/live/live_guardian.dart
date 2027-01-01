import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:latlong2/latlong.dart';

import 'live_status.dart';

enum GuardianState {
  /// « Tout va bien ? » est affiché sur le téléphone, le délai court.
  asking,

  /// Immobile, et aucune réponse à « Tout va bien ? » dans le délai.
  alerted,

  /// A répondu que tout va bien, avant ou après une alerte.
  ok,
}

/// Ange gardien de l'app mobile, publié dans `ride_json['guardian']` pendant le
/// direct : {state: asking|answered|alerted|cleared, since, askedAt, deadline,
/// answeredAt, answer: ok|moved|paused, alertedAt, clearedAt}.
class GuardianNotice {
  final GuardianState state;

  /// Heure de la question, de la réponse ou de l'alerte.
  final DateTime? at;
  final DateTime? stillSince;

  /// Délai dépassé sans nouvelle du téléphone : sans doute éteint ou hors réseau, il
  /// n'a pu envoyer ni réponse ni alerte.
  final bool silent;

  const GuardianNotice({
    required this.state, this.at, this.stillSince, this.silent = false,
  });

  /// Temps laissé au téléphone, après l'heure limite, pour envoyer la suite.
  static const Duration _grace = Duration(minutes: 1);

  /// [now] : heure à laquelle [raw] a été reçu. Ne pas la faire avancer ensuite :
  /// une page qui perd sa propre connexion conclurait à tort à une absence de
  /// réponse.
  ///
  /// Null pour une question close en repartant ou en se mettant en pause : rien
  /// n'est confirmé, et le statut de la sortie le montre déjà. Null aussi pour un
  /// état inconnu : annoncer « tout va bien » par défaut serait dangereux.
  static GuardianNotice? parse(Object? raw, DateTime now) {
    if (raw is! Map) return null;
    DateTime? time(String key) => DateTime.tryParse('${raw[key]}');
    final deadline = time('deadline');
    return switch (raw['state']) {
      'asking' when deadline != null && now.isAfter(deadline.add(_grace)) =>
        GuardianNotice(
            state: GuardianState.alerted, at: deadline, stillSince: time('since'), silent: true),
      'asking' => GuardianNotice(state: GuardianState.asking, at: time('askedAt')),
      'answered' when raw['answer'] == 'ok' =>
        GuardianNotice(state: GuardianState.ok, at: time('answeredAt')),
      'alerted' => GuardianNotice(
          state: GuardianState.alerted, at: time('alertedAt'), stillSince: time('since')),
      'cleared' => GuardianNotice(state: GuardianState.ok, at: time('clearedAt')),
      _ => null,
    };
  }

  /// Immobilité à afficher dans l'alerte : [shown], celle du statut, pour que la
  /// page ne donne jamais deux valeurs. Null si la personne a bougé depuis
  /// l'alerte ; l'heure du téléphone à défaut de position.
  DateTime? stillSinceWith(DateTime? shown) {
    final alertedAt = at;
    if (shown == null) return stillSince;
    return alertedAt != null && shown.isAfter(alertedAt) ? null : shown;
  }

  /// L'alerte tient jusqu'à une réponse positive ou la fin de la sortie, même si
  /// le téléphone bouge ou ne répond plus. La réponse positive s'efface au
  /// déplacement suivant.
  bool isVisible({required bool finished, required Standstill? standstill}) {
    if (finished) return false;
    if (state != GuardianState.ok) return true;
    final answeredAt = at;
    return answeredAt != null &&
        !(standstill != null && standstill.since.isAfter(answeredAt));
  }
}

String _hhmm(DateTime at) => DateFormat('HH:mm').format(at.toLocal());

/// Bandeau rouge d'alerte, ou ligne discrète : neutre pendant la question, verte
/// après une réponse positive.
class GuardianBanner extends StatelessWidget {
  final GuardianNotice notice;
  final LatLng? position;
  final DateTime? positionAt;

  /// Cf. [stillSinceOf].
  final DateTime? stillSince;
  final VoidCallback onOpenPosition;

  const GuardianBanner({
    super.key,
    required this.notice,
    required this.position,
    required this.positionAt,
    required this.stillSince,
    required this.onOpenPosition,
  });

  static const _detail = TextStyle(
      color: Colors.white, fontSize: 13, height: 1.35, fontWeight: FontWeight.w500);

  @override
  Widget build(BuildContext context) => switch (notice.state) {
    GuardianState.alerted => _alert(),
    GuardianState.asking => _line(
        Icons.help_outline, const Color(0xFFCBD5E1),
        'On lui a demandé si tout va bien'
        '${notice.at == null ? '' : ' à ${_hhmm(notice.at!)}'}'),
    GuardianState.ok => _line(Icons.check_circle_outline, const Color(0xFF86EFAC),
        'A confirmé que tout va bien à ${_hhmm(notice.at!)}'),
  };

  Widget _line(IconData icon, Color color, String text) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
    decoration: BoxDecoration(
      color: Color.alphaBlend(color.withValues(alpha: 0.13), const Color(0xF0101214)),
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: color.withValues(alpha: 0.45)),
    ),
    child: Row(mainAxisSize: MainAxisSize.min, children: [
      Icon(icon, color: color, size: 16),
      const SizedBox(width: 7),
      Flexible(
        child: Text(text,
            style: TextStyle(color: color, fontSize: 13, fontWeight: FontWeight.w600)),
      ),
    ]),
  );

  Widget _alert() {
    final at = notice.at, since = notice.stillSinceWith(stillSince), here = position, hereAt = positionAt;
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
          if (notice.silent)
            const Text('Son téléphone est peut-être hors réseau', style: _detail),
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
