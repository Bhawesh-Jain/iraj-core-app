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
import '../../ui/kit.dart';
import '../../ui/tokens.dart';
import '../../widgets/errors.dart';
import '../../widgets/money.dart';
import '../../widgets/where.dart';
import 'offline_screens.dart';
import 'providers.dart';
import 'shop_screen.dart';
import '../../l10n/lang.dart';

final _time = DateFormat.jm();

/// Today: start or end the day, today's beats and shops in order, the open
/// visit and the day's totals.
class TodayScreen extends ConsumerWidget {
  const TodayScreen({super.key, this.onFindShops});

  /// Opens the Shops tab.
  final VoidCallback? onFindShops;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final today = ref.watch(todayProvider);
    return Scaffold(
      body: today.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => SafeArea(
          child: ApiError.from(e).noSignal
              ? OfflineToday(retry: () => ref.invalidate(todayProvider))
              : LoadFailed(
                  error: e,
                  retry: () => ref.invalidate(todayProvider),
                ),
        ),
        data: (day) => RefreshIndicator(
          onRefresh: () => ref.refresh(todayProvider.future),
          child: ListView(
            padding: const EdgeInsets.only(bottom: 32),
            children: [
              _Header(day: day),
              const _WaitingVisits(),
              if (day.openVisit != null) _OpenVisitCard(visit: day.openVisit!),
              _Totals(day: day),
              for (final beat in day.beats) ...[
                SectionTitle(
                  beat.name,
                  trailing: Pill(
                    t('{done} of {all} visited', {
                      'done': beat.shops.where((s) => s.visitedToday).length,
                      'all': beat.shops.length,
                    }),
                    tone: beat.shops.isNotEmpty &&
                            beat.shops.every((s) => s.visitedToday)
                        ? Tone.success
                        : Tone.neutral,
                  ),
                ),
                for (final shop in beat.shops)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                    child: _ShopTile(shop: shop),
                  ),
              ],
              if (day.beats.isEmpty)
                EmptyNote(
                  icon: Icons.map_outlined,
                  title: t('No beat today'),
                  body: t('Find a shop by name, or add one where you stand.'),
                  action: onFindShops == null
                      ? null
                      : OutlinedButton.icon(
                          onPressed: onFindShops,
                          icon: const Icon(Icons.search_rounded),
                          label: Text(t('Find a shop')),
                        ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

String _greeting() {
  final hour = DateTime.now().hour;
  if (hour < 12) return t('Good morning');
  if (hour < 17) return t('Good afternoon');
  return t('Good evening');
}

/// The dark top of Today, like the website's sidebar: who and where, the
/// date, and the day's card.
class _Header extends ConsumerWidget {
  const _Header({required this.day});
  final Today day;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(sessionProvider).value;
    final c = context.iraj;
    final theme = Theme.of(context);
    final first = (session?.me?.user.name ?? '').split(' ').first;
    return Container(
      decoration: BoxDecoration(
        color: c.ink,
        borderRadius:
            const BorderRadius.vertical(bottom: Radius.circular(28)),
      ),
      child: Stack(
        children: [
          Positioned(
            top: -90,
            right: -60,
            child: Container(
              width: 240,
              height: 240,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(colors: [
                  c.brandTo.withValues(alpha: 0.35),
                  c.brandTo.withValues(alpha: 0),
                ]),
              ),
            ),
          ),
          SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const BrandMark(size: 30),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          session?.workspace?.name ?? t('Today'),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.titleSmall
                              ?.copyWith(color: Colors.white),
                        ),
                      ),
                      _RecordingDot(started: day.started),
                    ],
                  ),
                  const SizedBox(height: 22),
                  Text(
                    _dateLine.format(DateTime.now()),
                    style: theme.textTheme.labelMedium
                        ?.copyWith(color: c.inkForeground),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    first.isEmpty ? _greeting() : '${_greeting()}, $first',
                    style: theme.textTheme.headlineSmall?.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 18),
                  _DayCard(day: day),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

final _dateLine = DateFormat('EEEE, d MMMM');

/// A small "Recording" mark while the trail records.
class _RecordingDot extends StatelessWidget {
  const _RecordingDot({required this.started});
  final bool started;

  @override
  Widget build(BuildContext context) {
    if (!started) return const SizedBox.shrink();
    final c = context.iraj;
    return ListenableBuilder(
      listenable: Trail.instance,
      builder: (context, _) {
        final on = Trail.instance.recording;
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(99),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 7,
                height: 7,
                decoration: BoxDecoration(
                  color: on ? c.success : c.warning,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 6),
              Text(
                on ? t('Recording') : t('Not recording'),
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        );
      },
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
    final c = context.iraj;
    final theme = Theme.of(context);
    final String title;
    final String body;
    final IconData icon;
    Widget? action;
    if (day.started) {
      icon = Icons.play_circle_fill_rounded;
      title = t('Your day is on');
      body = t('Started at {time}.',
          {'time': _time.format(day.startedAt!.toLocal())});
      action = OutlinedButton.icon(
        onPressed: _busy ? null : _end,
        icon: const Icon(Icons.stop_circle_outlined),
        label: Text(t('End my day')),
      );
    } else if (day.ended) {
      icon = Icons.check_circle_rounded;
      title = t('Day done');
      body = t('Your day ended at {time}.',
          {'time': _time.format(day.endedAt!.toLocal())});
    } else {
      icon = Icons.wb_sunny_rounded;
      title = t('Ready when you are');
      body = t('Start your day to record visits and your trail.');
      action = BrandButton(
        label: t('Start my day'),
        icon: Icons.play_arrow_rounded,
        busy: _busy,
        onPressed: _start,
      );
    }
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: c.card,
        borderRadius: BorderRadius.circular(Radii.lg + 2),
        boxShadow: Shadows.md,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              IconBadge(
                icon,
                size: 44,
                background: day.started || day.ended ? c.successSoft : c.accent,
                foreground:
                    day.started || day.ended ? c.success : c.accentForeground,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: theme.textTheme.titleMedium),
                    const SizedBox(height: 2),
                    Text(body, style: theme.textTheme.bodySmall),
                  ],
                ),
              ),
            ],
          ),
          if (day.started) ...[
            const SizedBox(height: 12),
            ListenableBuilder(
              listenable: Trail.instance,
              builder: (context, _) => Trail.instance.recording
                  ? Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 10),
                      decoration: BoxDecoration(
                        color: c.muted,
                        borderRadius: BorderRadius.circular(Radii.md),
                      ),
                      child: Row(
                        children: [
                          Icon(Icons.my_location_rounded,
                              size: 16, color: c.success),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              t('Recording your location for your working day.'),
                              style: theme.textTheme.bodySmall
                                  ?.copyWith(color: c.foreground),
                            ),
                          ),
                        ],
                      ),
                    )
                  : Material(
                      color: c.warningSoft,
                      borderRadius: BorderRadius.circular(Radii.md),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(Radii.md),
                        onTap: _busy ? null : _resume,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 10),
                          child: Row(
                            children: [
                              Icon(Icons.location_off_rounded,
                                  size: 16, color: c.warning),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  t('Your trail is not recording. Turn it on'),
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: c.foreground,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                              Icon(Icons.chevron_right_rounded,
                                  size: 18, color: c.mutedForeground),
                            ],
                          ),
                        ),
                      ),
                    ),
            ),
          ],
          if (action != null) ...[const SizedBox(height: 14), action],
        ],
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
        return Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
          child: Panel(
          padding: const EdgeInsets.symmetric(vertical: 4),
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
    final c = context.iraj;
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      child: Panel(
        color: c.accent,
        borderColor: c.primary.withValues(alpha: 0.45),
        onTap: () => Navigator.of(context).push(MaterialPageRoute(
          builder: (_) => ShopScreen(shopId: visit.shopId),
        )),
        child: Row(
          children: [
            IconBadge(Icons.storefront_rounded,
                size: 44, background: c.card, foreground: c.accentForeground),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(t('At {shop}', {'shop': visit.shopName}),
                      style: theme.textTheme.titleMedium),
                  const SizedBox(height: 2),
                  Text(
                    t('Checked in at {time}. Check out when you leave.',
                        {'time': _time.format(visit.startedAt.toLocal())}),
                    style: theme.textTheme.bodySmall
                        ?.copyWith(color: c.accentForeground),
                  ),
                ],
              ),
            ),
            Icon(Icons.chevron_right_rounded, color: c.accentForeground),
          ],
        ),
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
    final c = context.iraj;
    final theme = Theme.of(context);
    final share =
        target == null || target <= 0 ? 0.0 : ((day.achievedPaise ?? 0) / target).clamp(0, 1).toDouble();
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(t("Today's work"), style: theme.textTheme.titleMedium),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: StatTile(
                  icon: Icons.storefront_rounded,
                  label: t('Visits'),
                  value: '${day.visits}',
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: StatTile(
                  icon: Icons.receipt_long_rounded,
                  label: t('Ordered'),
                  value: money(day.orderedPaise),
                  tint: c.muted,
                  tintForeground: c.info,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: StatTile(
                  icon: Icons.currency_rupee_rounded,
                  label: t('Collected'),
                  value: money(day.collectedPaise),
                  tint: c.successSoft,
                  tintForeground: c.success,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: StatTile(
                  icon: Icons.account_balance_wallet_rounded,
                  label: t('Cash with you'),
                  value: money(day.heldPaise),
                  tint: c.warningSoft,
                  tintForeground: c.warning,
                ),
              ),
            ],
          ),
          if (target != null && target > 0) ...[
            const SizedBox(height: 10),
            Panel(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(t('This month'),
                            style: theme.textTheme.titleSmall),
                      ),
                      Text('${(share * 100).round()}%',
                          style: theme.textTheme.titleSmall
                              ?.copyWith(color: c.accentForeground)),
                    ],
                  ),
                  const SizedBox(height: 10),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(99),
                    child: Stack(
                      children: [
                        Container(height: 8, color: c.muted),
                        FractionallySizedBox(
                          widthFactor: share,
                          child: Container(
                            height: 8,
                            decoration: BoxDecoration(gradient: c.brand),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    t('This month: {done} of {target}', {
                      'done': money(day.achievedPaise ?? 0),
                      'target': money(target),
                    }),
                    style: theme.textTheme.bodySmall,
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _ShopTile extends StatelessWidget {
  const _ShopTile({required this.shop});
  final ShopCard shop;

  @override
  Widget build(BuildContext context) {
    final owed = shop.owedPaise;
    return RowCard(
      leading: Initials(shop.name, done: shop.visitedToday),
      title: shop.name,
      subtitle: [
        if (shop.ownerName != null) shop.ownerName!,
        if (shop.city != null) shop.city!,
      ].join(' · '),
      pills: [
        if (shop.visitedToday) Pill(t('Visited'), tone: Tone.success),
        if (owed != null && owed > 0)
          Pill(t('Owes {money}', {'money': money(owed)}), tone: Tone.warning),
        if (!shop.approved) Pill(t('Cash only')),
      ],
      onTap: () => Navigator.of(context).push(MaterialPageRoute(
        builder: (_) => ShopScreen(shopId: shop.id),
      )),
    );
  }
}
