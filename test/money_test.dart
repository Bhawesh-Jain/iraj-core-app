import 'package:flutter_test/flutter_test.dart';
import 'package:iraj_core_app/api/api_error.dart';
import 'package:iraj_core_app/api/models.dart';
import 'package:iraj_core_app/widgets/money.dart';

void main() {
  test('paise show as rupees, Indian style', () {
    expect(money(12345000), '₹1,23,450');
    expect(money(4050), '₹40.50');
  });

  test('typed rupees become paise', () {
    expect(paiseFrom('1,234.5'), 123450);
    expect(paiseFrom('0'), isNull);
    expect(paiseFrom('abc'), isNull);
  });

  test("today's answer reads as the server sends it", () {
    final today = Today.fromJson({
      'day': '2026-12-31',
      'workingDay': {'startedAt': '2026-12-31T03:30:00.000Z', 'endedAt': null},
      'noticeAccepted': true,
      'notice': 'While your working day is started…',
      'trailEverySeconds': 300,
      'target': null,
      'beats': [
        {
          'id': 'b1',
          'name': 'Vijay Nagar',
          'shops': [
            {
              'id': 's1',
              'name': 'Jain Kirana',
              'phone': null,
              'city': null,
              'ownerName': null,
              'kind': 'KIRANA',
              'place': {'lat': 22.71, 'lng': 75.85},
              'beat': 'Vijay Nagar',
              'approved': true,
              'visitedToday': false,
              'owedPaise': 40000,
              'lastOrderAt': null,
            },
          ],
        },
      ],
      'openVisit': null,
      'totals': {
        'visits': 0,
        'orderedPaise': 0,
        'collectedPaise': 0,
        'heldPaise': 0,
      },
    });
    expect(today.started, isTrue);
    expect(today.beats.single.shops.single.owedPaise, 40000);
  });

  test("the server's error message is kept as it comes", () {
    final e = ApiError('validation', 'Choose a photo.', 400);
    expect(ApiError.from(e).message, 'Choose a photo.');
  });
}
