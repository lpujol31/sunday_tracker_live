import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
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

  test('le titre perd la date de la sortie, pas une autre', () {
    String? strip(String name) => SharedRide(
        id: 'x', startedAt: DateTime(2026, 12, 28, 11), name: name).displayName;
    expect(strip("Prat d'albis. 28 déc 2026 · matin"), "Prat d'albis · matin");
    expect(strip('28 décembre 2026'), 'Sortie');
    expect(strip('28 déc 2026 · midi'), 'Sortie · midi');
    expect(strip('28 déc 2026 · après-midi'), 'Sortie · après-midi');
    expect(strip('Pique-nique de midi'), 'Pique-nique de midi');
    expect(const SharedRide(id: 'x').displayName, isNull);
    expect(strip('Lundi 28 déc. 2026 - Foix'), 'Foix');
    expect(strip('Foix 28/12/2026'), 'Foix');
    expect(strip('Foix (2026-12-28)'), 'Foix');
    expect(strip('Comme le 14 juil 2025'), 'Comme le 14 juil 2025');
    expect(strip('Boucle 128 déc'), 'Boucle 128 déc');
    expect(strip('Tour du lac'), 'Tour du lac');
    // Noms automatiques du téléphone, mois abrégés en trois lettres.
    expect(strip('Sortie du lun 28 déc 2026 · midi'), 'Sortie · midi');
    const phoneMonths = ['jan', 'fév', 'mar', 'avr', 'mai', 'juin',
                         'juil', 'aoû', 'sep', 'oct', 'nov', 'déc'];
    for (var m = 1; m <= 12; m++) {
      expect(
          SharedRide(id: 'x', startedAt: DateTime(2026, m, 19),
              name: 'Sortie du mer. 19 ${phoneMonths[m - 1]} 2026 · matin').displayName,
          'Sortie · matin');
    }
  });

  for (final width in [332.0, 362.0, 402.0]) {
    testWidgets('sous-titre mobile : seul le nom se tronque ($width px)', (tester) async {
      final history = SharedHistory(rides: [
        SharedRide(
          id: 'x', startedAt: DateTime(2026, 12, 28, 11), status: 'finished',
          name: "Prat d'albis par la grande crête et le col. 28 déc 2026 · matin",
          distanceMeters: 121940, duration: const Duration(hours: 12, minutes: 46)),
      ]);
      await tester.pumpWidget(MaterialApp(
        // La police de test fait des lettres carrées, deux fois plus larges que
        // Roboto : à l'échelle 0,5 les largeurs redeviennent réalistes.
        builder: (_, child) => MediaQuery(
            data: const MediaQueryData(textScaler: TextScaler.linear(0.5)), child: child!),
        home: Scaffold(
          body: Center(
            child: SizedBox(
              width: width,
              child: RideNavigatorBar(
                  history: history, selectedId: 'x',
                  onSelect: (_) {}, onToggleList: () {}),
            ),
          ),
        ),
      ));
      expect(tester.takeException(), isNull);
      final stats = tester.renderObject<RenderParagraph>(find.text(' · 121,9 km · 12h46'));
      expect(stats.size.width, greaterThanOrEqualTo(stats.getMaxIntrinsicWidth(double.infinity)));
      expect(find.textContaining('2026 ·'), findsNothing);
    });
  }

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
