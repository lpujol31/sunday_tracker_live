import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sunday_tracker_live/features/live/collapsible_panel.dart';

void main() {
  const handle = Key('panel-handle');
  const panel = Key('panel');

  Future<List<PanelExtent>> pump(WidgetTester tester, {double content = 900}) async {
    final settled = <PanelExtent>[];
    var extent = PanelExtent.normal;
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: Align(
          alignment: Alignment.bottomCenter,
          child: StatefulBuilder(
            builder: (_, setState) => CollapsiblePanel(
              key: panel,
              extent: extent,
              onSettled: (e) => setState(() { extent = e; settled.add(e); }),
              maxHeight: 200,
              enlargedMaxHeight: 400,
              summary: const SizedBox(height: 50, child: Text('résumé')),
              header: const SizedBox(height: 40, width: double.infinity, child: Text('onglets')),
              body: SingleChildScrollView(
                  child: SizedBox(height: content, child: const Text('corps'))),
            ),
          ),
        ),
      ),
    ));
    await tester.pump();
    return settled;
  }

  double height(WidgetTester tester) => tester.getSize(find.byKey(panel)).height;

  for (final kind in [PointerDeviceKind.touch, PointerDeviceKind.mouse]) {
    testWidgets('se replie, se déplie et s\'agrandit en glissant (${kind.name})', (tester) async {
      final settled = await pump(tester);
      expect(height(tester), 200);
      Future<void> drag(double dy) async {
        await tester.drag(find.byKey(handle), Offset(0, dy), kind: kind);
        await tester.pumpAndSettle();
      }

      await drag(-190);
      expect(height(tester), 400);
      await drag(190);
      expect(height(tester), 200);
      await drag(160);
      expect(height(tester), 24 + 50);
      expect(find.text('résumé').hitTestable(), findsOneWidget);
      expect(find.text('corps').hitTestable(), findsNothing);
      await drag(-140);
      expect(height(tester), 200);
      expect(settled, [
        PanelExtent.enlarged, PanelExtent.normal, PanelExtent.collapsed, PanelExtent.normal,
      ]);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('ne s\'agrandit pas quand tout le contenu est déjà visible', (tester) async {
    final settled = await pump(tester, content: 60);
    final before = height(tester);
    await tester.fling(find.byKey(handle), const Offset(0, -150), 1000);
    await tester.pumpAndSettle();
    expect(height(tester), before);
    expect(settled, isEmpty);
  });

  testWidgets('un petit glissement revient en place, un appui bascule', (tester) async {
    final settled = await pump(tester);
    await tester.timedDrag(find.byKey(handle), const Offset(0, 40), const Duration(seconds: 1));
    await tester.pumpAndSettle();
    expect(settled, isEmpty);
    expect(height(tester), 200);

    await tester.tap(find.byKey(handle));
    await tester.pumpAndSettle();
    await tester.tap(find.text('résumé'));
    await tester.pumpAndSettle();
    expect(settled, [PanelExtent.collapsed, PanelExtent.normal]);
  });
}
