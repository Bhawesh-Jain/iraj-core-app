import 'dart:ui' show PlatformDispatcher;

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'hi.dart';

/// The app's language: Hindi or English. It follows the phone's language
/// until the person picks one. Messages from the server stay as the server
/// writes them.
class Lang {
  static const _key = 'language';
  static final code = ValueNotifier<String>('en');

  static Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString(_key);
    code.value = saved ??
        (PlatformDispatcher.instance.locale.languageCode == 'hi' ? 'hi' : 'en');
  }

  static Future<void> choose(String value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, value);
    code.value = value;
  }
}

/// The text in the chosen language: [en] is the English and the key; {name}
/// in it is filled from [args].
String t(String en, [Map<String, Object?> args = const {}]) {
  var text = Lang.code.value == 'hi' ? (hi[en] ?? en) : en;
  args.forEach((k, v) => text = text.replaceAll('{$k}', '$v'));
  return text;
}
