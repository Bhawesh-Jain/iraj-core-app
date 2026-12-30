import 'package:geolocator/geolocator.dart';

import '../api/api.dart';

/// Where the phone stands now, for a check-in or a new shop; null when
/// location is off or not allowed, and the server decides what that means.
Future<Pin?> whereNow() async {
  try {
    if (!await Geolocator.isLocationServiceEnabled()) return null;
    var allowed = await Geolocator.checkPermission();
    if (allowed == LocationPermission.denied) {
      allowed = await Geolocator.requestPermission();
    }
    if (allowed == LocationPermission.denied ||
        allowed == LocationPermission.deniedForever) {
      return null;
    }
    final p = await Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
        timeLimit: Duration(seconds: 20),
      ),
    );
    return Pin(p.latitude, p.longitude, p.accuracy);
  } catch (_) {
    return null;
  }
}
