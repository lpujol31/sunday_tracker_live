import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sunday_tracker_live/features/live/live_help.dart';
import 'package:sunday_tracker_live/features/live/live_status.dart';

void main() {
  for (final size in const [Size(320, 568), Size(740, 360), Size(1534, 847)]) {
    testWidgets('aide : s\'ouvre, défile et se ferme ($size)', (tester) async {
      tester.view
        ..physicalSize = size
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(const MaterialApp(
          home: Scaffold(body: Align(alignment: Alignment.topRight, child: LiveHelpButton(state: LiveState.stopped)))));
      expect(tester.getSize(find.byType(LiveHelpButton)), const Size(48, 48));
      await tester.tap(find.byType(LiveHelpButton));
      await tester.pumpAndSettle();
      for (final title in ['En mouvement', 'À l\'arrêt', 'Ride en pause', 'Plus de signal',
                           'Ride en cours', 'Pas de nouvelle position', 'Signal faible',
                           'Batterie faible', 'Page non actualisée', 'Question posée', 'Tout va bien']) {
        expect(find.text(title), findsOneWidget);
      }
      for (final text in tester.widgetList<Text>(
          find.descendant(of: find.byType(LiveHelp), matching: find.byType(Text)))) {
        expect(text.data, isNot(endsWith('.')));
      }
      await tester.scrollUntilVisible(find.text('Alerte'), 120,
          scrollable: find.byType(Scrollable).last);
      expect(tester.takeException(), isNull);
      await tester.tap(find.byTooltip('Fermer'));
      await tester.pumpAndSettle();
      expect(find.byType(LiveHelp), findsNothing);
    });
  }
}
