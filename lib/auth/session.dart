import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../api/api.dart';
import '../api/api_error.dart';
import '../api/models.dart';
import '../local/store.dart';
import '../location/trail.dart';

/// The one client, carrying this phone's token once signed in.
final apiProvider = Provider<Api>((ref) => Api());

/// Who is signed in on this phone and which workspace they work in.
class Session {
  const Session({this.token, this.slug, this.me});
  final String? token;
  final String? slug;
  final Me? me;

  bool get signedIn => token != null;

  Workspace? get workspace {
    for (final w in me?.workspaces ?? const <Workspace>[]) {
      if (w.slug == slug) return w;
    }
    return null;
  }
}

final sessionProvider =
    AsyncNotifierProvider<SessionNotifier, Session>(SessionNotifier.new);

class SessionNotifier extends AsyncNotifier<Session> {
  // The device token is kept in Android's Keystore, never in plain settings.
  static const _secure = FlutterSecureStorage();
  static const _tokenKey = 'device_token';
  static const _slugKey = 'workspace_slug';

  Api get _api => ref.read(apiProvider);

  @override
  Future<Session> build() async {
    final token = await _secure.read(key: _tokenKey);
    if (token == null) return const Session();
    _api.token = token;
    final prefs = await SharedPreferences.getInstance();
    final slug = prefs.getString(_slugKey);
    try {
      return _choose(token, await _api.me(), slug);
    } on ApiError catch (e) {
      if (e.signedOut) {
        await _forget();
        return const Session();
      }
      // No signal: carry on with the workspace chosen last time.
      return Session(token: token, slug: slug);
    }
  }

  Session _choose(String token, Me me, String? slug) {
    final open = me.workspaces.where((w) => w.available).toList();
    final kept = open.any((w) => w.slug == slug) ? slug : null;
    return Session(
      token: token,
      me: me,
      slug: kept ?? (open.length == 1 ? open.first.slug : null),
    );
  }

  Future<void> signedIn(String token) async {
    await _secure.write(key: _tokenKey, value: token);
    _api.token = token;
    final prefs = await SharedPreferences.getInstance();
    state = AsyncData(_choose(token, await _api.me(), prefs.getString(_slugKey)));
  }

  Future<void> pickWorkspace(String slug) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_slugKey, slug);
    final now = state.value ?? const Session();
    state = AsyncData(Session(token: now.token, me: now.me, slug: slug));
  }

  /// Back to the workspace list, to switch.
  void switchWorkspace() {
    final now = state.value ?? const Session();
    state = AsyncData(Session(token: now.token, me: now.me));
  }

  Future<void> signOut() async {
    try {
      await _api.signOut();
    } catch (_) {
      // Signed out on the phone either way.
    }
    await _forget();
    state = const AsyncData(Session());
  }

  /// When the server says the token no longer works.
  Future<void> signedOutElsewhere() async {
    await _forget();
    state = const AsyncData(Session());
  }

  Future<void> _forget() async {
    // Nothing of this person stays on the phone, and nothing more is recorded.
    await Trail.instance.stop();
    await (await LocalStore.open()).wipe();
    await _secure.delete(key: _tokenKey);
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_slugKey);
    _api.token = null;
  }
}
