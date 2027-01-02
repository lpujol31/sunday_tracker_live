import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sunday_tracker_live/features/live/ride_notes.dart';

void main() {
  test('note et pratique du direct, note de départ et d\'arrivée', () {
    final n = RideNotes.of(rideJson: {
      'note': ' Belle boucle ', 'practice': 'vtt',
      'startPoint': {'note': 'Parking'}, 'endPoint': {'note': ''},
    });
    expect((n.ride, n.practice, n.start, n.end), ('Belle boucle', 'vtt', 'Parking', null));
    expect(n.hasNote, isTrue);
  });

  test('la fiche enregistrée l\'emporte, même si la note y a été effacée', () {
    const json = {'note': 'Ancienne', 'practice': 'vtt'};
    expect(RideNotes.of(details: {'note': 'Nouvelle', 'practice': 'marche'}, rideJson: json).ride, 'Nouvelle');
    final cleared = RideNotes.of(details: {'note': '', 'practice': 'marche'}, rideJson: json);
    expect((cleared.ride, cleared.practice, cleared.hasNote), (null, 'marche', false));
    expect(RideNotes.of(details: null, rideJson: json).ride, 'Ancienne');
  });

  test('ancienne sortie ou données illisibles : rien', () {
    for (final raw in [null, 'x', {'note': 3, 'startPoint': 'x'}]) {
      final n = RideNotes.of(rideJson: raw);
      expect(n.hasNote, isFalse);
      expect(n.practice, isNull);
    }
    expect(practiceLabel('parapente'), isNull);
    expect(practiceLabel(null), isNull);
  });

  testWidgets('étiquette de pratique', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: Center(child: PracticeTag('running'))));
    expect(find.text('Running'), findsOneWidget);
    expect(find.byIcon(Icons.directions_run), findsOneWidget);
    await tester.pumpWidget(const MaterialApp(
        home: Center(child: PracticeTag('running', iconOnly: true))));
    expect(find.text('Running'), findsNothing);
    expect(find.byIcon(Icons.directions_run), findsOneWidget);
  });
}
