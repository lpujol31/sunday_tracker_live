import 'package:flutter_test/flutter_test.dart';
import 'package:sunday_tracker_live/features/admin/pages/sections/photo_cleanup.dart';

const _name = 'wp_1784368458999.jpg';
const _url = 'https://x.supabase.co/storage/v1/object/public/waypoint-photos/'
    'compte/2026_07_18T09_25_32_538838Z/$_name';
final _now = DateTime.utc(2027, 1, 2);

bool _orphan(Object? rides, {String? createdAt = '2026-07-18T12:00:00Z'}) => isOrphanPhoto(
    name: _name, createdAt: createdAt, referenced: referencedPhotoNames(rides), now: _now);

void main() {
  test('18 juillet : la date relue en base s\'écrit autrement, la photo est gardée', () {
    expect(_orphan([
      {
        'user_id': 'compte', 'started_at': '2026-07-18T09:25:32.538838+00:00',
        'waypoints': [{'photos': [{'url': _url, 'local': '/data/waypoint_photos/$_name'}]}],
      },
    ]), isFalse);
  });

  test('gardée aussi si seule la copie du téléphone la cite, ou un départ', () {
    expect(_orphan([{'waypoints': [{'photos': ['/data/waypoint_photos/$_name']}]}]), isFalse);
    expect(_orphan([{'startPoint': {'photos': [{'url': '$_url?v=2', 'local': null}]}}]), isFalse);
  });

  test('effaçable si aucune sortie ne la cite', () {
    expect(_orphan([{'waypoints': [{'photos': [{'url': 'https://x/autre.jpg'}]}]}]), isTrue);
  });

  test('récente ou sans date : gardée', () {
    expect(_orphan([], createdAt: '2026-12-20T12:00:00Z'), isFalse);
    expect(_orphan([], createdAt: null), isFalse);
    expect(_orphan([], createdAt: 'x'), isFalse);
  });

  test('données illisibles et nom mal encodé : pas de plantage', () {
    expect(referencedPhotoNames([null, 3, {'waypoints': 'x', 'photos': null}]), isEmpty);
    expect(photoNameOf('a/100%.jpg'), '100%.jpg');
  });
}
