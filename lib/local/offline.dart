import 'dart:async';

import '../api/api.dart';
import '../api/models.dart';
import '../location/trail.dart';
import 'store.dart';

/// Keeps today's shops on the phone and sends what was done without signal,
/// as the web's offline page does (docs/modules/field.md, Without Signal).
class OfflineSync {
  static bool _busy = false;

  /// After Today loads with signal: record the trail if the day is on, keep
  /// today's copy, and send waiting visits and points.
  static Future<void> afterToday(FieldApi api, Today today) async {
    if (today.started) {
      await Trail.instance.start(api);
    } else if (Trail.instance.recording) {
      await Trail.instance.stop();
    }
    if (_busy) return;
    _busy = true;
    try {
      if (today.started) await keepCopy(api);
      await sendVisits(api);
      await Trail.instance.send();
    } catch (_) {
      // Signal dropped: it all goes next time.
    } finally {
      _busy = false;
    }
  }

  static Future<void> keepCopy(FieldApi api) async {
    final answer = await api.offlineCopy();
    await (await LocalStore.open()).keepCopy(answer.copy, answer.now);
  }

  /// Sends each visit still waiting; taken or sent before, it leaves the
  /// phone; refused, it stays with why until it's thrown away.
  static Future<void> sendVisits(FieldApi api) async {
    final store = await LocalStore.open();
    final waiting = [
      for (final v in await store.visits())
        if (v.state == 'waiting') v,
    ];
    for (var i = 0; i < waiting.length; i += 200) {
      final batch = waiting.skip(i).take(200).toList();
      final results =
          await api.sendOfflineVisits([for (final v in batch) v.body]);
      for (final r in results) {
        if (r.state == 'refused') {
          await store.markVisit(r.key, 'refused', r.why);
        } else {
          await store.forgetVisit(r.key);
        }
      }
    }
  }
}

/// Today's copy as kept on the phone.
class OfflineCopy {
  OfflineCopy.fromJson(Json j)
      : day = j['day'] as String,
        beats = [
          for (final b in (j['beats'] as List).cast<Json>())
            (
              id: b['id'] as String,
              name: b['name'] as String,
              shops: [
                for (final s in (b['shops'] as List).cast<Json>())
                  OfflineShop.fromJson(s),
              ],
            ),
        ],
        items = [
          for (final i in (j['items'] as List).cast<Json>())
            (
              id: i['id'] as String,
              name: i['name'] as String,
              unit: i['unit'] as String,
            ),
        ];

  /// India's day it was made for.
  final String day;
  final List<({String id, String name, List<OfflineShop> shops})> beats;
  final List<({String id, String name, String unit})> items;
}

class OfflineShop {
  OfflineShop.fromJson(Json j)
      : id = j['id'] as String,
        name = j['name'] as String,
        phone = j['phone'] as String?,
        cashOnly = j['cashOnly'] as bool? ?? false,
        owedPaise = (j['owedPaise'] as num?)?.toInt(),
        prices = {
          for (final e in ((j['prices'] as Map?) ?? const {}).entries)
            e.key as String: (e.value as num).toInt(),
        };
  final String id;
  final String name;
  final String? phone;
  final bool cashOnly;
  final int? owedPaise;

  /// Its price of each item, by item id.
  final Map<String, int> prices;
}
