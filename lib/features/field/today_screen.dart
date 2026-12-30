import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../api/models.dart';
import '../../auth/session.dart';
import '../../widgets/errors.dart';
import '../../widgets/money.dart';
import '../../widgets/where.dart';
import 'add_shop_screen.dart';
import 'find_shops_screen.dart';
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
              } else if (choice == 'switch') {
                session.switchWorkspace();
              } else if (choice == 'out') {
                session.signOut();
              }
            },
            itemBuilder: (_) => [
              const PopupMenuItem(value: 'add', child: Text('Add a shop here')),
              if ((session?.me?.workspaces.length ?? 0) > 1)
                const PopupMenuItem(value: 'switch', child: Text('Switch workspace')),
              const PopupMenuItem(value: 'out', child: Text('Sign out')),
            ],
          ),
        ],
      ),
      body: today.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => LoadFailed(
          error: e,
          retry: () => ref.invalidate(todayProvider),
        ),
        data: (day) => RefreshIndicator(
          onRefresh: () => ref.refresh(todayProvider.future),
          child: ListView(
            padding: const EdgeInsets.only(bottom: 32),
            children: [
              _DayCard(day: day),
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
    setState(() => _busy = true);
    try {
      await ref
          .read(fieldApiProvider)
          .startDay(acceptNotice: accept, pin: await whereNow());
      ref.invalidate(todayProvider);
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
      await ref.read(fieldApiProvider).endDay();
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
        child: Row(
          children: [
            Expanded(child: Text(text)),
            if (action != null) action,
          ],
        ),
      ),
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
