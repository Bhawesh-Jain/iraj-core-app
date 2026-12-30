import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:permission_handler/permission_handler.dart';
import '../l10n/lang.dart';

/// Asks for what the trail needs, after saying plainly what it's for, as
/// Google Play asks: location (shown before Android's own prompt) and
/// notifications (for the one that shows while recording). True when
/// location may be used.
Future<bool> askForTrail(BuildContext context) async {
  if (!await Geolocator.isLocationServiceEnabled()) {
    if (!context.mounted) return false;
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(t('Location is off')),
        content: Text(
            t("Turn on your phone's location to start your day. Iraj Core records where you are only during your working day.")),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(t('Not now')),
          ),
          FilledButton(
            onPressed: () {
              Navigator.pop(context);
              Geolocator.openLocationSettings();
            },
            child: Text(t('Open settings')),
          ),
        ],
      ),
    );
    return false;
  }

  var allowed = await Geolocator.checkPermission();
  if (allowed == LocationPermission.denied) {
    if (!context.mounted) return false;
    // The prominent disclosure Google Play asks for, before Android's prompt.
    final go = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        title: Text(t('Your location during your working day')),
        content: Text(
          t('Iraj Core collects location data to record your working day\'s trail and where you check in at shops, even when the app is closed or not in use. It records only between Start my day and End my day, shows a notification the whole time, and your manager sees your trail. It isn\'t used for ads.'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(t('No thanks')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(t('Continue')),
          ),
        ],
      ),
    );
    if (go != true) return false;
    allowed = await Geolocator.requestPermission();
  }
  if (allowed == LocationPermission.deniedForever) {
    if (!context.mounted) return false;
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(t('Location is not allowed')),
        content: Text(
            t("Iraj Core can't record your working day without location. Allow it in the app's settings, under Permissions.")),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(t('Not now')),
          ),
          FilledButton(
            onPressed: () {
              Navigator.pop(context);
              Geolocator.openAppSettings();
            },
            child: Text(t('Open settings')),
          ),
        ],
      ),
    );
    return false;
  }
  if (allowed == LocationPermission.denied) return false;

  // The recording notification needs this on Android 13 and later.
  await Permission.notification.request();
  return true;
}
