import 'package:flutter/material.dart';

import 'shared_rides.dart';

/// La sortie a été supprimée ou retirée du partage. [history] : les autres
/// sorties du lien permanent, vide sur un lien qui n'en montre qu'une.
class RideUnavailable extends StatelessWidget {
  static const title = 'Cette sortie n\'est plus disponible';

  final SharedHistory history;
  final ValueChanged<String> onSelect;

  const RideUnavailable({super.key, required this.history, required this.onSelect});

  @override
  Widget build(BuildContext context) {
    final liveId = history.liveId;
    final hasOthers = history.rides.isNotEmpty;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Container(
              width: 64, height: 64,
              decoration: const BoxDecoration(color: Color(0xFF1A2030), shape: BoxShape.circle),
              child: const Icon(Icons.event_busy, color: Color(0xFF60A5FA), size: 30),
            ),
            const SizedBox(height: 16),
            const Text(title,
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            Text(
              hasOthers
                  ? 'Elle a été supprimée ou n\'est plus partagée\nVoici les autres sorties'
                  : 'Elle a été supprimée ou n\'est plus partagée',
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.white70, fontSize: 15, height: 1.5),
            ),
            if (liveId != null) ...[
              const SizedBox(height: 18),
              LiveRideBanner(onTap: () => onSelect(liveId)),
            ],
            if (hasOthers) ...[
              const SizedBox(height: 18),
              RideHistoryList(
                  history: history, selectedId: null, onSelect: onSelect, scrollable: false),
            ],
          ]),
        ),
      ),
    );
  }
}
