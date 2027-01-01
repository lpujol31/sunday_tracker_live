import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sunday_tracker_live/features/live/ride_unavailable.dart';
import 'package:sunday_tracker_live/features/live/shared_rides.dart';

final _history = SharedHistory.fromJson({
  'live_id': null,
  'rides': [
    for (var i = 1; i <= 12; i++)
      {'id': 'r$i', 'started_at': '2026-09-${10 + i}T10:00:00Z', 'status': 'finished', 'name': 'Tour $i'},
  ],
});

void main() {
  test('la sortie disparue quitte la liste', () {
    final h = SharedHistory(rides: _history.rides, liveId: 'r1').without('r1');
    expect(h.rides.length, 11);
    expect(h.liveId, isNull);
  });

  for (final size in const [Size(320, 568), Size(740, 360), Size(1534, 847)]) {
    testWidgets('donne accès aux autres sorties ($size)', (tester) async {
      tester.view
        ..physicalSize = size
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      String? chosen;
      await tester.pumpWidget(MaterialApp(
          home: Scaffold(body: RideUnavailable(history: _history, onSelect: (id) => chosen = id))));
      expect(find.text(RideUnavailable.title), findsOneWidget);
      await tester.scrollUntilVisible(find.text('Tour 12'), 100, scrollable: find.byType(Scrollable).first);
      await tester.ensureVisible(find.text('Tour 12'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Tour 12'));
      expect(chosen, 'r12');
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('sans autre sortie : message seul', (tester) async {
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(body: RideUnavailable(history: const SharedHistory(), onSelect: (_) {}))));
    expect(find.byType(RideHistoryList), findsNothing);
  });
}
