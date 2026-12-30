import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../api/api.dart';
import '../../api/models.dart';
import '../../auth/session.dart';

/// Field Sales in the chosen workspace.
final fieldApiProvider = Provider<FieldApi>((ref) {
  final slug = ref.watch(sessionProvider).value?.slug;
  if (slug == null) throw StateError('No workspace chosen');
  return ref.watch(apiProvider).field(slug);
});

/// The salesperson's day, fetched again on pull-down and after each step.
final todayProvider = FutureProvider.autoDispose<Today>(
  (ref) => ref.watch(fieldApiProvider).today(),
);

final shopProvider = FutureProvider.autoDispose.family<ShopDetail, String>(
  (ref, id) => ref.watch(fieldApiProvider).shop(id),
);
