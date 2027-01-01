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
  const Session({this.token, this.slug, this.me, this.workspaces = const []});
  final String? token;
  final String? slug;
  final Me? me;

  /// The workspaces the app has something for: Field Sales is on there and
  /// the person sells. Others they're a member of aren't listed.
  final List<Workspace> workspaces;

  bool get signedIn => token != null;

  Workspace? get workspace {
    for (final w in workspaces) {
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
      return await _choose(token, await _api.me(), slug);
    } on ApiError catch (e) {
      if (e.signedOut) {
        await _forget();
        return const Session();
      }
      // No signal: carry on with the workspace chosen last time.
      return Session(token: token, slug: slug);
    }
  }

  Future<Session> _choose(String token, Me me, String? slug) async {
    final open = await _relevant(me);
    final kept = open.any((w) => w.slug == slug) ? slug : null;
    return Session(
      token: token,
      me: me,
      workspaces: open,
      slug: kept ?? (open.length == 1 ? open.first.slug : null),
    );
  }

  /// The open workspaces where the person does field sales. A server that
  /// doesn't say yet is asked for each workspace's Field Sales day: one
  /// without Field Sales answers not found.
  Future<List<Workspace>> _relevant(Me me) async {
    final open = me.workspaces.where((w) => w.available).toList();
    final keep = await Future.wait(open.map((w) async {
      final uses = w.uses;
      if (uses != null) return uses.contains('field');
      try {
        await _api.field(w.slug).today();
        return true;
      } on ApiError catch (e) {
        return e.status != 404 && e.status != 403;
      }
    }));
    return [
      for (var i = 0; i < open.length; i++)
        if (keep[i]) open[i],
    ];
  }

  Future<void> signedIn(String token) async {
    await _secure.write(key: _tokenKey, value: token);
    _api.token = token;
    final prefs = await SharedPreferences.getInstance();
    state = AsyncData(
        await _choose(token, await _api.me(), prefs.getString(_slugKey)));
  }

  Future<void> pickWorkspace(String slug) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_slugKey, slug);
    final now = state.value ?? const Session();
    state = AsyncData(Session(
        token: now.token, me: now.me, workspaces: now.workspaces, slug: slug));
  }

  /// Back to the workspace list, to switch.
  void switchWorkspace() {
    final now = state.value ?? const Session();
    state = AsyncData(
        Session(token: now.token, me: now.me, workspaces: now.workspaces));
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
