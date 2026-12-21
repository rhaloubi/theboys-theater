import 'package:flutter_test/flutter_test.dart';
import 'package:tbt_mobile/models/models.dart';

void main() {
  test('TitleCard parses API json', () {
    final c = TitleCard.fromJson({
      'tmdbId': 1396,
      'mediaType': 'tv',
      'title': 'Breaking Bad',
      'posterPath': '/x.jpg',
      'voteAverage': 8.9,
      'releaseDate': '2008-01-20',
    });
    expect(c.isTv, isTrue);
    expect(c.year, '2008');
    expect(c.key, 'tv:1396');
  });

  test('Account initial and PIN flags', () {
    final a = Account.fromJson({'id': '1', 'email': 'a@b.c', 'displayName': 'zed', 'hasPin': true, 'pinVerified': false});
    expect(a.initial, 'Z');
    expect(a.hasPin, isTrue);
    expect(a.pinVerified, isFalse);
  });
}
