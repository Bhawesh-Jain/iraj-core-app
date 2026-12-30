import 'package:flutter_test/flutter_test.dart';
import 'package:iraj_core_app/local/offline.dart';

void main() {
  test("today's copy reads as the server keeps it", () {
    final copy = OfflineCopy.fromJson({
      'day': '2026-12-31',
      'beats': [
        {
          'id': 'b1',
          'name': 'Vijay Nagar',
          'shops': [
            {
              'id': 's1',
              'name': 'Jain Kirana',
              'phone': null,
              'place': null,
              'cashOnly': true,
              'owedPaise': null,
              'prices': {'i1': 4000},
            },
          ],
        },
      ],
      'items': [
        {'id': 'i1', 'name': 'Multani mitti 100 g', 'unit': 'pkt'},
      ],
      'schemes': [],
    });
    final shop = copy.beats.single.shops.single;
    expect(shop.cashOnly, isTrue);
    expect(shop.prices['i1'], 4000);
    expect(copy.items.single.unit, 'pkt');
  });
}
