import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:sunday_tracker_live/features/live/live_guardian.dart';
import 'package:sunday_tracker_live/features/live/live_status.dart';

final _t = DateTime.utc(2027, 1, 1, 12);
DateTime _ago(int minutes) => _t.subtract(Duration(minutes: minutes));
Map<String, dynamic> _alert() => {
  'state': 'alerted',
  'since': _ago(20).toIso8601String(),
  'alertedAt': _ago(5).toIso8601String(),
};
Map<String, dynamic> _clear() =>
    {..._alert(), 'state': 'cleared', 'clearedAt': _ago(2).toIso8601String()};
Standstill _still(int minutes) => (since: _ago(minutes), hasMoved: true);

Future<void> _pump(WidgetTester tester, Map<String, dynamic> raw, {VoidCallback? onOpen}) =>
    tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: GuardianBanner(
          notice: GuardianNotice.parse(raw)!,
          position: const LatLng(42.9, 1.6),
          positionAt: _ago(20),
          onOpenPosition: onOpen ?? () {},
        ),
      ),
    ));

void main() {
  test('sans donnée, ou avec un état inconnu : rien, surtout pas « tout va bien »', () {
    for (final raw in [null, 'x', {}, {'state': 'nouvel_etat', 'clearedAt': _t.toIso8601String()}]) {
      expect(GuardianNotice.parse(raw), isNull);
    }
  });

  test('l\'alerte tient même si le téléphone bouge, jusqu\'à la fin de la sortie', () {
    final alert = GuardianNotice.parse(_alert())!;
    expect(alert.isVisible(finished: false, standstill: _still(20)), isTrue);
    expect(alert.isVisible(finished: false, standstill: _still(0)), isTrue);
    expect(alert.isVisible(finished: true, standstill: null), isFalse);
  });

  test('la réponse positive s\'efface au déplacement suivant', () {
    final clear = GuardianNotice.parse(_clear())!;
    expect(clear.isVisible(finished: false, standstill: _still(20)), isTrue);
    expect(clear.isVisible(finished: false, standstill: _still(1)), isFalse);
    expect(clear.isVisible(finished: true, standstill: _still(20)), isFalse);
  });

  testWidgets('alerte : heure, position et bouton', (tester) async {
    tester.view
      ..physicalSize = const Size(320, 568)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    var opened = 0;
    await _pump(tester, _alert(), onOpen: () => opened++);
    expect(find.textContaining(RegExp(r'Alerte à \d\d:55 : aucune réponse')), findsOneWidget);
    expect(find.textContaining('42.90000, 1.60000'), findsOneWidget);
    await tester.tap(find.text('Ouvrir la position'));
    expect(opened, 1);
    expect(tester.takeException(), isNull);
  });

  testWidgets('réponse positive : ligne verte, sans bouton', (tester) async {
    await _pump(tester, _clear());
    expect(find.textContaining(RegExp(r'A confirmé que tout va bien à \d\d:58')), findsOneWidget);
    expect(find.text('Ouvrir la position'), findsNothing);
  });
}
