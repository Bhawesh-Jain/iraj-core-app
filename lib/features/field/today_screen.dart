import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../api/api_error.dart';
import '../../api/models.dart';
import '../../auth/session.dart';
import '../../local/store.dart';
import '../../location/battery_screen.dart';
import '../../location/permissions.dart';
import '../../location/trail.dart';
import '../../widgets/errors.dart';
import '../../widgets/money.dart';
import '../../widgets/where.dart';
import 'add_shop_screen.dart';
import 'find_shops_screen.dart';
import 'offline_screens.dart';
import 'providers.dart';
import 'shop_screen.dart';

final _time = DateFormat.jm();

/// Today: start or end the day, today's beats and shops in order, the open
/// visit and the day's totals.
class TodayScreen extends ConsumerWidget {
  const TodayScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(sessionProvider).value;
    final today = ref.watch(todayProvider);
    return Scaffold(
      appBar: AppBar(
        title: Text(session?.workspace?.name ?? 'Today'),
        actions: [
          IconButton(
            tooltip: 'Find a shop',
            icon: const Icon(Icons.search),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const FindShopsScreen()),
            ),
          ),
          PopupMenuButton<String>(
            onSelected: (choice) {
              final session = ref.read(sessionProvider.notifier);
              if (choice == 'add') {
                Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const AddShopScreen()),
                );
              } else if (choice == 'battery') {
                Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const BatteryScreen()),
                );
              } else if (choice == 'switch') {
                session.switchWorkspace();
              } else if (choice == 'out') {
                session.signOut();
              }
            },
            itemBuilder: (_) => [
              const PopupMenuItem(value: 'add', child: Text('Add a shop here')),
              const PopupMenuItem(
                  value: 'battery', child: Text('Keep recording with the screen off')),
              if ((session?.me?.workspaces.length ?? 0) > 1)
                const PopupMenuItem(value: 'switch', child: Text('Switch workspace')),
              const PopupMenuItem(value: 'out', child: Text('Sign out')),
            ],
          ),
        ],
      ),
      body: today.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => ApiError.from(e).noSignal
            ? OfflineToday(retry: () => ref.invalidate(todayProvider))
            : LoadFailed(
                error: e,
                retry: () => ref.invalidate(todayProvider),
              ),
        data: (day) => RefreshIndicator(
          onRefresh: () => ref.refresh(todayProvider.future),
          child: ListView(
            padding: const EdgeInsets.only(bottom: 32),
            children: [
              _DayCard(day: day),
              const _WaitingVisits(),
              if (day.openVisit != null) _OpenVisitCard(visit: day.openVisit!),
              _Totals(day: day),
              for (final beat in day.beats) ...[
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
                  child: Text(beat.name,
                      style: Theme.of(context).textTheme.titleMedium),
                ),
                for (final shop in beat.shops) _ShopTile(shop: shop),
              ],
              if (day.beats.isEmpty)
                const Padding(
                  padding: EdgeInsets.all(24),
                  child: Text(
                    'No beat today. Use search to find a shop, or add one where you stand.',
                    textAlign: TextAlign.center,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DayCard extends ConsumerStatefulWidget {
  const _DayCard({required this.day});
  final Today day;

  @override
  ConsumerState<_DayCard> createState() => _DayCardState();
}

class _DayCardState extends ConsumerState<_DayCard> {
  bool _busy = false;

  Future<void> _start() async {
    final day = widget.day;
    var accept = false;
    if (!day.noticeAccepted) {
      accept = await showDialog<bool>(
            context: context,
            builder: (context) => AlertDialog(
              title: const Text("What's recorded"),
              content: Text(day.notice),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context, false),
                  child: const Text('Not now'),
                ),
                FilledButton(
                  onPressed: () => Navigator.pop(context, true),
                  child: const Text('I accept'),
                ),
              ],
            ),
          ) ??
          false;
      if (!accept) return;
    }
    if (!mounted) return;
    final located = await askForTrail(context);
    if (!located && mounted) {
      showDone(context,
          'Your day starts without your trail. Allow location to record it.');
    }
    setState(() => _busy = true);
    try {
      final api = ref.read(fieldApiProvider);
      await api.startDay(acceptNotice: accept, pin: await whereNow());
      if (located) await Trail.instance.start(api);
      ref.invalidate(todayProvider);
      if (located && mounted) await BatteryScreen.showOnce(context);
    } catch (e) {
      if (mounted) showError(context, ref, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _end() async {
    final sure = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('End your day?'),
        content: const Text('Nothing more is recorded until you start tomorrow.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Keep going'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('End my day'),
          ),
        ],
      ),
    );
    if (sure != true) return;
    setState(() => _busy = true);
    try {
      // The day's last points go before the day ends, so they're kept.
      await Trail.instance.send();
      await ref.read(fieldApiProvider).endDay();
      await Trail.instance.stop();
      ref.invalidate(todayProvider);
    } catch (e) {
      if (mounted) showError(context, ref, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final day = widget.day;
    final String text;
    Widget? action;
    if (day.started) {
      text = 'Your day started at ${_time.format(day.startedAt!.toLocal())}.';
      action = OutlinedButton(
          onPressed: _busy ? null : _end, child: const Text('End my day'));
    } else if (day.ended) {
      text = 'Your day ended at ${_time.format(day.endedAt!.toLocal())}.';
    } else {
      text = "Your day hasn't started.";
      action = FilledButton(
          onPressed: _busy ? null : _start, child: const Text('Start my day'));
    }
    return Card(
      margin: const EdgeInsets.all(16),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(child: Text(text)),
                if (action != null) action,
              ],
            ),
            if (day.started) ...[
              const SizedBox(height: 8),
              ListenableBuilder(
                listenable: Trail.instance,
                builder: (context, _) => Trail.instance.recording
                    ? const Row(
                        children: [
                          Icon(Icons.location_on, size: 18),
                          SizedBox(width: 6),
                          Expanded(
                            child: Text(
                                'Recording your location for your working day.'),
                          ),
                        ],
                      )
                    : TextButton.icon(
                        style: TextButton.styleFrom(padding: EdgeInsets.zero),
                        onPressed: _busy ? null : _resume,
                        icon: const Icon(Icons.location_off, size: 18),
                        label: const Text('Your trail is not recording. Turn it on'),
                      ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Future<void> _resume() async {
    if (!await askForTrail(context)) return;
    await Trail.instance.start(ref.read(fieldApiProvider));
  }
}

/// Visits made without signal that the server refused, with why, until
/// they're thrown away; and how many still wait for signal.
class _WaitingVisits extends StatefulWidget {
  const _WaitingVisits();

  @override
  State<_WaitingVisits> createState() => _WaitingVisitsState();
}

class _WaitingVisitsState extends State<_WaitingVisits> {
  late Future<List<QueuedVisit>> _visits = _read();

  Future<List<QueuedVisit>> _read() async => (await LocalStore.open()).visits();

  @override
  Widget build(BuildContext context) {
    return FutureBuilder(
      future: _visits,
      builder: (context, snap) {
        final visits = snap.data ?? const <QueuedVisit>[];
        if (visits.isEmpty) return const SizedBox.shrink();
        final waiting = visits.where((v) => v.state == 'waiting').length;
        return Card(
          margin: const EdgeInsets.symmetric(horizontal: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (waiting > 0)
                ListTile(
                  leading: const Icon(Icons.cloud_upload_outlined),
                  title: Text(
                      '$waiting ${waiting == 1 ? 'visit' : 'visits'} made without signal, being sent.'),
                ),
              for (final v in visits.where((v) => v.state == 'refused'))
                ListTile(
                  leading: const Icon(Icons.error_outline),
                  title: Text("${v.shopName}: not taken"),
                  subtitle: Text(v.why ?? 'Iraj Core refused this visit.'),
                  trailing: TextButton(
                    onPressed: () async {
                      await (await LocalStore.open()).forgetVisit(v.key);
                      setState(() => _visits = _read());
                    },
                    child: const Text('Throw away'),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

class _OpenVisitCard extends StatelessWidget {
  const _OpenVisitCard({required this.visit});
  final OpenVisit visit;

  @override
  Widget build(BuildContext context) {
    return Card(
      color: Theme.of(context).colorScheme.primaryContainer,
      margin: const EdgeInsets.symmetric(horizontal: 16),
      child: ListTile(
        title: Text('At ${visit.shopName}'),
        subtitle: Text(
            'Checked in at ${_time.format(visit.startedAt.toLocal())}. Check out when you leave.'),
        trailing: const Icon(Icons.chevron_right),
        onTap: () => Navigator.of(context).push(MaterialPageRoute(
          builder: (_) => ShopScreen(shopId: visit.shopId),
        )),
      ),
    );
  }
}

class _Totals extends StatelessWidget {
  const _Totals({required this.day});
  final Today day;

  @override
  Widget build(BuildContext context) {
    final target = day.targetPaise;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 24,
            runSpacing: 8,
            children: [
              _Figure('Visits', '${day.visits}'),
              _Figure('Ordered', money(day.orderedPaise)),
              _Figure('Collected', money(day.collectedPaise)),
              _Figure('Cash with you', money(day.heldPaise)),
            ],
          ),
          if (target != null && target > 0) ...[
            const SizedBox(height: 12),
            Text('This month: ${money(day.achievedPaise ?? 0)} of ${money(target)}'),
            const SizedBox(height: 4),
            LinearProgressIndicator(
              value: ((day.achievedPaise ?? 0) / target).clamp(0, 1).toDouble(),
            ),
          ],
        ],
      ),
    );
  }
}

class _Figure extends StatelessWidget {
  const _Figure(this.label, this.value);
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: Theme.of(context).textTheme.labelMedium),
        Text(value, style: Theme.of(context).textTheme.titleMedium),
      ],
    );
  }
}

class _ShopTile extends StatelessWidget {
  const _ShopTile({required this.shop});
  final ShopCard shop;

  @override
  Widget build(BuildContext context) {
    final owed = shop.owedPaise;
    return ListTile(
      leading: Icon(
        shop.visitedToday ? Icons.check_circle : Icons.storefront_outlined,
        color: shop.visitedToday ? Colors.green : null,
      ),
      title: Text(shop.name),
      subtitle: Text([
        if (shop.ownerName != null) shop.ownerName!,
        if (owed != null && owed > 0) 'Owes ${money(owed)}',
        if (!shop.approved) 'Cash only',
      ].join(' · ')),
      trailing: const Icon(Icons.chevron_right),
      onTap: () => Navigator.of(context).push(MaterialPageRoute(
        builder: (_) => ShopScreen(shopId: shop.id),
      )),
    );
  }
}
