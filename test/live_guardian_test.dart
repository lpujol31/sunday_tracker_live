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

Future<void> _pump(WidgetTester tester, Map<String, dynamic> raw,
        {VoidCallback? onOpen, DateTime? stillSince}) =>
    tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: GuardianBanner(
          notice: GuardianNotice.parse(raw, _t)!,
          position: const LatLng(42.9, 1.6),
          positionAt: _ago(20),
          stillSince: stillSince,
          onOpenPosition: onOpen ?? () {},
        ),
      ),
    ));

void main() {
  test('sans donnée, ou avec un état inconnu : rien, surtout pas « tout va bien »', () {
    for (final raw in [null, 'x', {}, {'state': 'nouvel_etat', 'clearedAt': _t.toIso8601String()}]) {
      expect(GuardianNotice.parse(raw, _t), isNull);
    }
  });

  test('question en attente : visible jusqu\'à la fin de la sortie', () {
    final asking = GuardianNotice.parse({'state': 'asking', 'askedAt': _ago(1).toIso8601String()}, _t)!;
    expect(asking.state, GuardianState.asking);
    expect(asking.isVisible(finished: false, standstill: _still(11)), isTrue);
    expect(asking.isVisible(finished: true, standstill: _still(11)), isFalse);
  });

  test('téléphone éteint après la question : alerte une fois le délai passé', () {
    Map<String, dynamic> asking(int minutes) => {
      'state': 'asking',
      'since': _ago(30).toIso8601String(),
      'askedAt': _ago(minutes + 5).toIso8601String(),
      'deadline': _ago(minutes).toIso8601String(),
    };
    expect(GuardianNotice.parse(asking(0), _t)!.state, GuardianState.asking);
    final late = GuardianNotice.parse(asking(2), _t)!;
    expect(late.state, GuardianState.alerted);
    expect(late.silent, isTrue);
    expect(late.at, _ago(2));
  });

  test('« Ça va » sans alerte : confirmé jusqu\'au déplacement suivant', () {
    Map<String, dynamic> answer(String how) =>
        {'state': 'answered', 'answer': how, 'answeredAt': _ago(2).toIso8601String()};
    final ok = GuardianNotice.parse(answer('ok'), _t)!;
    expect(ok.state, GuardianState.ok);
    expect(ok.isVisible(finished: false, standstill: _still(11)), isTrue);
    expect(ok.isVisible(finished: false, standstill: _still(1)), isFalse);
    // Repartir ou se mettre en pause n'est pas une confirmation.
    expect(GuardianNotice.parse(answer('moved'), _t), isNull);
    expect(GuardianNotice.parse(answer('paused'), _t), isNull);
  });

  testWidgets('question en attente : ligne neutre', (tester) async {
    await _pump(tester, {'state': 'asking', 'askedAt': _ago(1).toIso8601String()});
    expect(find.textContaining(RegExp(r'^On lui a demandé si tout va bien à \d\d:59$')), findsOneWidget);
    expect(find.byIcon(Icons.warning_amber_rounded), findsNothing);
    await _pump(tester, {'state': 'asking'});
    expect(find.text('On lui a demandé si tout va bien'), findsOneWidget);
  });

  test('l\'alerte tient même si le téléphone bouge, jusqu\'à la fin de la sortie', () {
    final alert = GuardianNotice.parse(_alert(), _t)!;
    expect(alert.isVisible(finished: false, standstill: _still(20)), isTrue);
    expect(alert.isVisible(finished: false, standstill: _still(0)), isTrue);
    expect(alert.isVisible(finished: true, standstill: null), isFalse);
  });

  test('la réponse positive s\'efface au déplacement suivant', () {
    final clear = GuardianNotice.parse(_clear(), _t)!;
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
