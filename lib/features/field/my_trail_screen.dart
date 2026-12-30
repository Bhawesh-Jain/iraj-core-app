import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:latlong2/latlong.dart';

import '../../api/models.dart';
import '../../l10n/lang.dart';
import '../../widgets/errors.dart';
import 'providers.dart';

final _myTrail = FutureProvider.autoDispose<MyTrail>(
  (ref) => ref.watch(fieldApiProvider).myTrail(),
);

final _time = DateFormat.jm();

/// My trail: what today's recording kept, so the salesperson always sees
/// what their manager sees (docs/modules/field.md, The Day).
class MyTrailScreen extends ConsumerWidget {
  const MyTrailScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final trail = ref.watch(_myTrail);
    return Scaffold(
      appBar: AppBar(title: Text(t('My trail'))),
      body: trail.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) =>
            LoadFailed(error: e, retry: () => ref.invalidate(_myTrail)),
        data: (day) {
          if (day.startedAt == null) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  t("Today wasn't started, so nothing was recorded."),
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }
          final line = [for (final p in day.steady) LatLng(p.lat, p.lng)];
          final stops = [
            for (final (i, s) in day.stops.indexed)
              if (s.place != null) (n: i + 1, at: LatLng(s.place!.lat, s.place!.lng)),
          ];
          final all = [...line, for (final s in stops) s.at];
          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(16),
                child: Text([
                  day.endedAt == null
                      ? t('Started {time}, still recording.', {'time': _time.format(day.startedAt!.toLocal())})
                      : t('Started {from}, ended {to}.', {
                          'from': _time.format(day.startedAt!.toLocal()),
                          'to': _time.format(day.endedAt!.toLocal()),
                        }),
                  t('{km} km, {n} visits.', {
                    'km': (day.metres / 1000).toStringAsFixed(1),
                    'n': day.stops.length,
                  }),
                ].join(' ')),
              ),
              Expanded(
                child: all.isEmpty
                    ? Center(child: Text(t('No points recorded yet.')))
                    : FlutterMap(
                        options: MapOptions(
                          initialCameraFit: all.length == 1
                              ? null
                              : CameraFit.coordinates(
                                  coordinates: all,
                                  padding: const EdgeInsets.all(32),
                                ),
                          initialCenter: all.first,
                          initialZoom: 15,
                        ),
                        children: [
                          TileLayer(
                            urlTemplate:
                                'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                            userAgentPackageName: 'com.irajcore.app',
                          ),
                          if (line.length > 1)
                            PolylineLayer(
                              polylines: [
                                Polyline(
                                  points: line,
                                  strokeWidth: 4,
                                  color: Theme.of(context).colorScheme.primary,
                                ),
                              ],
                            ),
                          MarkerLayer(
                            markers: [
                              for (final s in stops)
                                Marker(
                                  point: s.at,
                                  width: 28,
                                  height: 28,
                                  child: CircleAvatar(
                                    backgroundColor:
                                        Theme.of(context).colorScheme.primary,
                                    child: Text(
                                      '${s.n}',
                                      style: const TextStyle(
                                          color: Colors.white, fontSize: 12),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                          RichAttributionWidget(
                            attributions: [
                              TextSourceAttribution('OpenStreetMap contributors'),
                            ],
                          ),
                        ],
                      ),
              ),
              SizedBox(
                height: 160,
                child: ListView(
                  children: [
                    for (final (i, s) in day.stops.indexed)
                      ListTile(
                        dense: true,
                        leading: CircleAvatar(radius: 12, child: Text('${i + 1}')),
                        title: Text(s.shopName),
                        subtitle: Text([
                          _time.format(s.at.toLocal()),
                          if (s.offSite) t('Off-site'),
                        ].join(' · ')),
                      ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
