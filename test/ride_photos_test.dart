import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sunday_tracker_live/features/live/ride_photos.dart';

void main() {
  test('seules les photos déjà envoyées ont une adresse', () {
    expect(photoUrlsOf({'photos': [
      {'local': '/a.jpg', 'url': 'https://x/a.jpg'},
      {'local': '/b.jpg', 'url': null},
      {'local': '/c.jpg', 'url': ''},
      '/ancien.jpg',
    ]}), ['https://x/a.jpg']);
  });

  test('point absent ou illisible : aucune photo', () {
    for (final raw in [null, 'x', {}, {'photos': 'x'}, {'photos': null}]) {
      expect(photoUrlsOf(raw), isEmpty);
    }
  });

  testWidgets('toucher une vignette ouvre la bonne photo', (tester) async {
    int? opened;
    await tester.pumpWidget(MaterialApp(home: Center(child: PhotoStrip(
      urls: const ['https://x/a.jpg', 'https://x/b.jpg'], size: 80, onOpen: (i) => opened = i,
    ))));
    await tester.tap(find.byType(Image).at(1));
    expect(opened, 1);
  });
}
