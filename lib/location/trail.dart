import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';

import '../api/api.dart';
import '../local/offline.dart';
import '../local/store.dart';
import '../l10n/lang.dart';

/// The working day's trail: where the phone is about every five minutes,
/// with the screen off too, between Start my day and End my day and never
/// outside them (docs/modules/field.md, The Day). Android runs it as a
/// foreground service with a notification while it records. Points go into
/// the phone's store first and are sent in batches whenever there's signal.
class Trail extends ChangeNotifier {
  Trail._();
  static final instance = Trail._();

  static const every = Duration(minutes: 5);

  StreamSubscription<Position>? _positions;
  Timer? _sender;
  FieldApi? _api;
  bool _sending = false;

  bool get recording => _positions != null;

  /// Whether location may be used now, without asking.
  static Future<bool> allowed() async {
    final p = await Geolocator.checkPermission();
    return p == LocationPermission.always || p == LocationPermission.whileInUse;
  }

  /// Starts recording. Call only after the day has started and location is
  /// allowed; the app must be open, as Android requires for this service.
  Future<void> start(FieldApi api) async {
    _api = api;
    if (recording || !await allowed()) return;
    final settings = AndroidSettings(
      accuracy: LocationAccuracy.medium,
      distanceFilter: 0,
      intervalDuration: every,
      foregroundNotificationConfig: ForegroundNotificationConfig(
        notificationTitle: t('Iraj Core is recording your working day'),
        notificationText:
            t('Your location is recorded until you end your day in the app.'),
        enableWakeLock: true,
      ),
    );
    _positions = Geolocator.getPositionStream(locationSettings: settings).listen(
      _keep,
      onError: (Object _) {
        // Location turned off or taken away: stop, and Today says so.
        stop();
      },
    );
    // Every five minutes: points, and visits made without signal, go once
    // there's signal again, with the app open or the screen off.
    _sender = Timer.periodic(every, (_) async {
      await send();
      final api = _api;
      if (api != null) {
        try {
          await OfflineSync.sendVisits(api);
        } catch (_) {
          // Still no signal: next time.
        }
      }
    });
    notifyListeners();
  }

  Future<void> _keep(Position p) async {
    final store = await LocalStore.open();
    await store.addPoint(p.timestamp, p.latitude, p.longitude, p.accuracy);
    await send();
  }

  /// Sends what's waiting, 500 at a time; whatever can't go waits for signal.
  Future<void> send() async {
    final api = _api;
    if (api == null || _sending) return;
    _sending = true;
    try {
      final store = await LocalStore.open();
      while (true) {
        final batch = await store.waitingPoints();
        if (batch.isEmpty) break;
        await api.sendPoints([for (final b in batch) b.point]);
        // Kept or refused (outside the day), the server has seen them.
        await store.forgetPoints([for (final b in batch) b.id]);
        if (batch.length < 500) break;
      }
    } catch (_) {
      // No signal or the server is away: the points stay and go later.
    } finally {
      _sending = false;
    }
  }

  /// Stops recording, after sending what it can.
  Future<void> stop() async {
    await _positions?.cancel();
    _positions = null;
    _sender?.cancel();
    _sender = null;
    await send();
    notifyListeners();
  }
}
