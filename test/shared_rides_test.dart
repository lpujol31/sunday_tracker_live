import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sunday_tracker_live/features/live/shared_rides.dart';

SharedHistory _history({String? liveId}) => SharedHistory.fromJson({
      'live_id': liveId,
      'rides': [
        {'id': 'c', 'started_at': '2026-12-27T09:00:00', 'status': 'in_progress'},
        {
          'id': 'b', 'started_at': '2026-12-20T09:00:00', 'status': 'finished',
          'name': 'Tour du lac', 'practice': 'vtt', 'distance_m': 43512.4, 'duration_s': 7500,
        },
        {'id': 'a', 'started_at': '2026-11-02T09:00:00', 'status': 'finished', 'distance_m': 800},
      ],
    });

void main() {
  test('ouvre la sortie demandée, sinon le direct, sinon la plus récente', () {
    expect(_history(liveId: 'b').initialId('a'), 'a');
    expect(_history(liveId: 'b').initialId('disparue'), 'b');
    expect(_history().initialId(null), 'c');
    expect(const SharedHistory().initialId(null), isNull);
  });

  test('les flèches suivent le temps et s\'arrêtent aux extrémités', () {
    final h = _history();
    expect(h.olderThan('c'), 'b');
    expect(h.newerThan('b'), 'c');
    expect(h.olderThan('a'), isNull);
    expect(h.newerThan('c'), isNull);
    expect(h.olderThan('inconnue'), isNull);
    expect(h.newerThan('inconnue'), isNull);
  });

  test('libellés', () {
    final b = _history().byId('b')!;
    expect(b.dateLabel, 'Dim. 20 déc. 2026');
    expect(b.monthLabel, 'Décembre 2026');
    expect(b.statsLabel, '43,5 km · 2h05');
  });

  testWidgets('barre et liste : navigation et regroupement par mois', (tester) async {
    final picked = <String>[];
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: SizedBox(
          width: 340, // téléphone étroit
          child: Column(children: [
            RideNavigatorBar(
                history: _history(liveId: 'c'), selectedId: 'b',
                onSelect: picked.add, onToggleList: () {}),
            LiveRideBanner(onTap: () => picked.add('live')),
            Flexible(
              child: RideHistoryList(
                  history: _history(liveId: 'c'), selectedId: 'b', onSelect: picked.add),
            ),
          ]),
        ),
      ),
    ));
    expect(tester.takeException(), isNull);
    expect(find.text('Décembre 2026'), findsOneWidget);
    expect(find.text('Novembre 2026'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.chevron_left));
    await tester.tap(find.byIcon(Icons.chevron_right));
    await tester.tap(find.text('Lun. 2 nov. 2026'));
    await tester.tap(find.byType(LiveRideBanner));
    expect(picked, ['a', 'c', 'a', 'live']);
  });
}
