import 'package:app_settings/app_settings.dart';
import 'package:device_info_plus/device_info_plus.dart';
import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Many phones stop apps in the background to save battery, which stops the
/// day's trail. This walks the salesperson through allowing Iraj Core, with
/// the steps for their phone's maker.
class BatteryScreen extends StatefulWidget {
  const BatteryScreen({super.key});

  static const _seenKey = 'battery_setup_seen';

  /// Shown once, the first time a day is started on this phone.
  static Future<void> showOnce(BuildContext context) async {
    final prefs = await SharedPreferences.getInstance();
    if (prefs.getBool(_seenKey) == true) return;
    await prefs.setBool(_seenKey, true);
    if (!context.mounted) return;
    await Navigator.of(context)
        .push(MaterialPageRoute(builder: (_) => const BatteryScreen()));
  }

  @override
  State<BatteryScreen> createState() => _BatteryScreenState();
}

class _BatteryScreenState extends State<BatteryScreen> {
  String _maker = '';
  bool? _unrestricted;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final info = await DeviceInfoPlugin().androidInfo;
    final unrestricted = await Permission.ignoreBatteryOptimizations.isGranted;
    if (!mounted) return;
    setState(() {
      _maker = info.manufacturer.toLowerCase();
      _unrestricted = unrestricted;
    });
  }

  List<String> get _steps {
    if (_maker.contains('xiaomi') || _maker.contains('redmi') || _maker.contains('poco')) {
      return [
        'Open Settings › Apps › Manage apps › Iraj Core.',
        'Turn on Autostart.',
        'Tap Battery saver and choose No restrictions.',
        'In recent apps, press and hold Iraj Core and tap the lock.',
      ];
    }
    if (_maker.contains('oppo') || _maker.contains('realme') || _maker.contains('oneplus')) {
      return [
        'Open Settings › Apps › App management › Iraj Core.',
        'Tap Battery usage: allow background activity and auto launch.',
        'In recent apps, pull Iraj Core down (or tap its menu) to lock it.',
      ];
    }
    if (_maker.contains('vivo') || _maker.contains('iqoo')) {
      return [
        'Open Settings › Battery › Background power consumption management.',
        'Find Iraj Core and allow high background power use.',
        'Open i Manager › App manager › Autostart and turn on Iraj Core.',
      ];
    }
    if (_maker.contains('samsung')) {
      return [
        'Open Settings › Apps › Iraj Core › Battery.',
        'Choose Unrestricted.',
        'Open Settings › Battery › Background usage limits and make sure Iraj Core is not in Sleeping apps.',
      ];
    }
    return [
      'Open Settings › Apps › Iraj Core › Battery.',
      'Choose Unrestricted, or turn off battery optimisation for it.',
    ];
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Keep recording with the screen off')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text(
            'Your phone may stop Iraj Core in the background to save battery, '
            'and then your trail has gaps. A few settings stop that.',
          ),
          const SizedBox(height: 16),
          if (_unrestricted == true)
            const Text('Battery optimisation is already off for Iraj Core.')
          else
            FilledButton(
              onPressed: () async {
                await Permission.ignoreBatteryOptimizations.request();
                await _load();
              },
              child: const Text('Turn off battery optimisation'),
            ),
          const SizedBox(height: 24),
          Text('On this phone', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          for (final (i, step) in _steps.indexed)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text('${i + 1}. $step'),
            ),
          const SizedBox(height: 8),
          OutlinedButton(
            onPressed: () =>
                AppSettings.openAppSettings(type: AppSettingsType.settings),
            child: const Text("Open Iraj Core's settings"),
          ),
          const SizedBox(height: 24),
          const Text(
            "Don't swipe Iraj Core away from recent apps during your day: that "
            'stops the recording until you open it again.',
          ),
        ],
      ),
    );
  }
}
