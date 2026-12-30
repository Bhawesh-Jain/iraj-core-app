import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:iraj_core_app/api/models.dart';
import 'package:iraj_core_app/l10n/hi.dart';
import 'package:iraj_core_app/l10n/lang.dart';

/// Every English text the app shows through t() has its Hindi, and the
/// Hindi keeps the same {placeholders}.
void main() {
  final used = <String>{};
  final single = RegExp(r"(?<![\w])t\(\s*'((?:[^'\\]|\\.)*)'");
  final dbl = RegExp(r'(?<![\w])t\(\s*"((?:[^"\\]|\\.)*)"');
  for (final f in Directory('lib').listSync(recursive: true)) {
    if (f is! File || !f.path.endsWith('.dart')) continue;
    final text = f.readAsStringSync();
    for (final m in [...single.allMatches(text), ...dbl.allMatches(text)]) {
      used.add(m.group(1)!.replaceAll(r"\'", "'"));
    }
  }
  used
    ..addAll(noOrderReasons.values)
    ..addAll(shopKinds.values)
    ..addAll(collectionMethods.values);

  test('every text has its Hindi', () {
    final missing = used.where((en) => !hi.containsKey(en)).toList()..sort();
    expect(missing, isEmpty);
  });

  test('the Hindi keeps the placeholders', () {
    final holder = RegExp(r'\{\w+\}');
    for (final e in hi.entries) {
      final en = holder.allMatches(e.key).map((m) => m[0]).toSet();
      final hiHolders = holder.allMatches(e.value).map((m) => m[0]).toSet();
      expect(hiHolders, en, reason: e.key);
    }
  });

  test('placeholders are filled', () async {
    Lang.code.value = 'hi';
    expect(t('Owes {money}', {'money': '₹40'}), '₹40 बाकी');
    Lang.code.value = 'en';
    expect(t('Owes {money}', {'money': '₹40'}), 'Owes ₹40');
  });
}
