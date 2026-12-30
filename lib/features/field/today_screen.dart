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
import 'my_trail_screen.dart';
import 'offline_screens.dart';
import 'providers.dart';
import 'shop_screen.dart';
import '../../l10n/lang.dart';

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
        title: Text(session?.workspace?.name ?? t('Today')),
        actions: [
          IconButton(
            tooltip: t('Find a shop'),
            icon: Icon(Icons.search),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => FindShopsScreen()),
            ),
          ),
          PopupMenuButton<String>(
            onSelected: (choice) {
              final session = ref.read(sessionProvider.notifier);
              if (choice == 'add') {
                Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => AddShopScreen()),
                );
              } else if (choice == 'battery') {
                Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => BatteryScreen()),
                );
              } else if (choice == 'trail') {
                Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const MyTrailScreen()),
                );
              } else if (choice == 'language') {
                Lang.choose(Lang.code.value == 'hi' ? 'en' : 'hi');
              } else if (choice == 'switch') {
                session.switchWorkspace();
              } else if (choice == 'out') {
                session.signOut();
              }
            },
            itemBuilder: (_) => [
              PopupMenuItem(value: 'add', child: Text(t('Add a shop here'))),
              PopupMenuItem(value: 'trail', child: Text(t('See my trail'))),
              PopupMenuItem(
                  value: 'battery', child: Text(t('Keep recording with the screen off'))),
              if ((session?.me?.workspaces.length ?? 0) > 1)
                PopupMenuItem(value: 'switch', child: Text(t('Switch workspace'))),
              PopupMenuItem(
                value: 'language',
                child: Text(Lang.code.value == 'hi' ? 'English' : 'हिंदी'),
              ),
              PopupMenuItem(value: 'out', child: Text(t('Sign out'))),
            ],
          ),
        ],
      ),
      body: today.when(
        loading: () => Center(child: CircularProgressIndicator()),
        error: (e, _) => ApiError.from(e).noSignal
            ? OfflineToday(retry: () => ref.invalidate(todayProvider))
            : LoadFailed(
                error: e,
                retry: () => ref.invalidate(todayProvider),
              ),
        data: (day) => RefreshIndicator(
          onRefresh: () => ref.refresh(todayProvider.future),
          child: ListView(
            padding: EdgeInsets.only(bottom: 32),
            children: [
              _DayCard(day: day),
              const _WaitingVisits(),
              if (day.openVisit != null) _OpenVisitCard(visit: day.openVisit!),
              _Totals(day: day),
              for (final beat in day.beats) ...[
                Padding(
                  padding: EdgeInsets.fromLTRB(16, 16, 16, 4),
                  child: Text(beat.name,
                      style: Theme.of(context).textTheme.titleMedium),
                ),
                for (final shop in beat.shops) _ShopTile(shop: shop),
              ],
              if (day.beats.isEmpty)
                Padding(
                  padding: EdgeInsets.all(24),
                  child: Text(
                    t('No beat today. Use search to find a shop, or add one where you stand.'),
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
              title: Text(t("What's recorded")),
              content: Text(day.notice),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context, false),
                  child: Text(t('Not now')),
                ),
                FilledButton(
                  onPressed: () => Navigator.pop(context, true),
                  child: Text(t('I accept')),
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
          t('Your day starts without your trail. Allow location to record it.'));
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
        title: Text(t('End your day?')),
        content: Text(t('Nothing more is recorded until you start tomorrow.')),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(t('Keep going')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(t('End my day')),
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
      text = t('Your day started at {time}.', {'time': _time.format(day.startedAt!.toLocal())});
      action = OutlinedButton(
          onPressed: _busy ? null : _end, child: Text(t('End my day')));
    } else if (day.ended) {
      text = t('Your day ended at {time}.', {'time': _time.format(day.endedAt!.toLocal())});
    } else {
      text = t("Your day hasn't started.");
      action = FilledButton(
          onPressed: _busy ? null : _start, child: Text(t('Start my day')));
    }
    return Card(
      margin: EdgeInsets.all(16),
      child: Padding(
        padding: EdgeInsets.all(16),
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
              SizedBox(height: 8),
              ListenableBuilder(
                listenable: Trail.instance,
                builder: (context, _) => Trail.instance.recording
                    ? Row(
                        children: [
                          Icon(Icons.location_on, size: 18),
                          SizedBox(width: 6),
                          Expanded(
                            child: Text(
                                t('Recording your location for your working day.')),
                          ),
                        ],
                      )
                    : TextButton.icon(
                        style: TextButton.styleFrom(padding: EdgeInsets.zero),
                        onPressed: _busy ? null : _resume,
                        icon: Icon(Icons.location_off, size: 18),
                        label: Text(t('Your trail is not recording. Turn it on')),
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
        if (visits.isEmpty) return SizedBox.shrink();
        final waiting = visits.where((v) => v.state == 'waiting').length;
        return Card(
          margin: EdgeInsets.symmetric(horizontal: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (waiting > 0)
                ListTile(
                  leading: Icon(Icons.cloud_upload_outlined),
                  title: Text(
                      waiting == 1 ? t('1 visit made without signal, being sent.') : t('{n} visits made without signal, being sent.', {'n': waiting})),
                ),
              for (final v in visits.where((v) => v.state == 'refused'))
                ListTile(
                  leading: Icon(Icons.error_outline),
                  title: Text(t('{shop}: not taken', {'shop': v.shopName})),
                  subtitle: Text(v.why ?? t('Iraj Core refused this visit.')),
                  trailing: TextButton(
                    onPressed: () async {
                      await (await LocalStore.open()).forgetVisit(v.key);
                      setState(() => _visits = _read());
                    },
                    child: Text(t('Throw away')),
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
      margin: EdgeInsets.symmetric(horizontal: 16),
      child: ListTile(
        title: Text(t('At {shop}', {'shop': visit.shopName})),
        subtitle: Text(
            t('Checked in at {time}. Check out when you leave.', {'time': _time.format(visit.startedAt.toLocal())})),
        trailing: Icon(Icons.chevron_right),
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
      padding: EdgeInsets.fromLTRB(16, 16, 16, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 24,
            runSpacing: 8,
            children: [
              _Figure(t('Visits'), '${day.visits}'),
              _Figure(t('Ordered'), money(day.orderedPaise)),
              _Figure(t('Collected'), money(day.collectedPaise)),
              _Figure(t('Cash with you'), money(day.heldPaise)),
            ],
          ),
          if (target != null && target > 0) ...[
            SizedBox(height: 12),
            Text(t('This month: {done} of {target}', {'done': money(day.achievedPaise ?? 0), 'target': money(target)})),
            SizedBox(height: 4),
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
        if (owed != null && owed > 0) t('Owes {money}', {'money': money(owed)}),
        if (!shop.approved) t('Cash only'),
      ].join(' · ')),
      trailing: Icon(Icons.chevron_right),
      onTap: () => Navigator.of(context).push(MaterialPageRoute(
        builder: (_) => ShopScreen(shopId: shop.id),
      )),
    );
  }
}
