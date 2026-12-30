import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../api/api.dart';
import '../../api/models.dart';
import '../../auth/session.dart';
import '../../local/offline.dart';

/// Field Sales in the chosen workspace.
final fieldApiProvider = Provider<FieldApi>((ref) {
  final slug = ref.watch(sessionProvider).value?.slug;
  if (slug == null) throw StateError('No workspace chosen');
  return ref.watch(apiProvider).field(slug);
});

/// The salesperson's day, fetched again on pull-down and after each step.
/// Each time it loads, the trail follows the day and what waited for
/// signal is sent.
final todayProvider = FutureProvider.autoDispose<Today>((ref) async {
  final api = ref.watch(fieldApiProvider);
  final today = await api.today();
  unawaited(OfflineSync.afterToday(api, today));
  return today;
});

final shopProvider = FutureProvider.autoDispose.family<ShopDetail, String>(
  (ref, id) => ref.watch(fieldApiProvider).shop(id),
);
