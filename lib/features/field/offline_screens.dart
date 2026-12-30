import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';

import '../../api/models.dart';
import '../../local/offline.dart';
import '../../local/store.dart';
import '../../widgets/money.dart';
import '../../widgets/where.dart';

/// Today without signal: the shops kept on the phone, and visits made here
/// waiting to be sent.
class OfflineToday extends StatefulWidget {
  const OfflineToday({super.key, required this.retry});
  final VoidCallback retry;

  @override
  State<OfflineToday> createState() => _OfflineTodayState();
}

class _OfflineTodayState extends State<OfflineToday> {
  late Future<(OfflineCopy?, List<QueuedVisit>)> _load = _read();

  Future<(OfflineCopy?, List<QueuedVisit>)> _read() async {
    final store = await LocalStore.open();
    final copy = await store.copy();
    return (
      copy == null ? null : OfflineCopy.fromJson(copy),
      await store.visits(),
    );
  }

  void _reload() => setState(() => _load = _read());

  @override
  Widget build(BuildContext context) {
    return FutureBuilder(
      future: _load,
      builder: (context, snap) {
        if (!snap.hasData) return const Center(child: CircularProgressIndicator());
        final (copy, visits) = snap.data!;
        if (copy == null) {
          return _NoSignal(
            text:
                "No signal, and today's shops aren't on this phone yet. They're kept once you start your day with signal.",
            retry: widget.retry,
          );
        }
        final waiting = visits.where((v) => v.state == 'waiting').length;
        final visited = {for (final v in visits) v.body['shopId'] as String};
        return RefreshIndicator(
          onRefresh: () async => widget.retry(),
          child: ListView(
            children: [
              Card(
                margin: const EdgeInsets.all(16),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text(
                    'No signal. Working from the shops kept on this phone for ${copy.day}. '
                    '${waiting == 0 ? 'Nothing is waiting to be sent.' : '$waiting ${waiting == 1 ? 'visit is' : 'visits are'} waiting to be sent.'} '
                    'Money and sales from the bag need signal.',
                  ),
                ),
              ),
              for (final beat in copy.beats) ...[
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
                  child: Text(beat.name,
                      style: Theme.of(context).textTheme.titleMedium),
                ),
                for (final shop in beat.shops)
                  ListTile(
                    leading: Icon(
                      visited.contains(shop.id)
                          ? Icons.check_circle
                          : Icons.storefront_outlined,
                      color: visited.contains(shop.id) ? Colors.green : null,
                    ),
                    title: Text(shop.name),
                    subtitle: Text([
                      if ((shop.owedPaise ?? 0) > 0) 'Owed ${money(shop.owedPaise!)}',
                      if (shop.cashOnly) 'Cash only',
                    ].join(' · ')),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () async {
                      await Navigator.of(context).push(MaterialPageRoute(
                        builder: (_) => OfflineVisitScreen(copy: copy, shop: shop),
                      ));
                      _reload();
                    },
                  ),
              ],
            ],
          ),
        );
      },
    );
  }
}

class _NoSignal extends StatelessWidget {
  const _NoSignal({required this.text, required this.retry});
  final String text;
  final VoidCallback retry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(text, textAlign: TextAlign.center),
            const SizedBox(height: 16),
            FilledButton(onPressed: retry, child: const Text('Try again')),
          ],
        ),
      ),
    );
  }
}

/// A visit without signal: checked in here, an order at the shop's prices
/// or why there was none, then checked out. Kept on the phone with its own
/// key and sent once there's signal; the server prices it then.
class OfflineVisitScreen extends StatefulWidget {
  const OfflineVisitScreen({super.key, required this.copy, required this.shop});
  final OfflineCopy copy;
  final OfflineShop shop;

  @override
  State<OfflineVisitScreen> createState() => _OfflineVisitScreenState();
}

class _OfflineVisitScreenState extends State<OfflineVisitScreen> {
  int? _startedAt;
  Map<String, Object?>? _pin;
  final _quantities = <String, num>{};
  bool _busy = false;

  Future<void> _checkIn() async {
    setState(() => _busy = true);
    final store = await LocalStore.open();
    final pin = await whereNow();
    _startedAt = await store.serverNow();
    _pin = pin?.toJson();
    if (mounted) setState(() => _busy = false);
  }

  Future<void> _checkOut() async {
    final lines = [
      for (final e in _quantities.entries)
        if (e.value > 0) <String, Object?>{'itemId': e.key, 'quantity': e.value},
    ];
    String? reason;
    if (lines.isEmpty) {
      reason = await showDialog<String>(
        context: context,
        builder: (context) => SimpleDialog(
          title: const Text('Why no order?'),
          children: [
            for (final r in noOrderReasons.entries)
              SimpleDialogOption(
                onPressed: () => Navigator.pop(context, r.key),
                child: Text(r.value),
              ),
          ],
        ),
      );
      if (reason == null) return;
    }
    setState(() => _busy = true);
    final store = await LocalStore.open();
    await store.queueVisit({
      'key': const Uuid().v4().replaceAll('-', ''),
      'shopId': widget.shop.id,
      'startedAt': _startedAt,
      'endedAt': await store.serverNow(),
      'pin': _pin,
      'lines': lines,
      'noOrderReason': reason,
      'notes': null,
    }, widget.shop.name);
    if (mounted) Navigator.of(context).pop();
  }

  int get _beforeSchemes {
    var total = 0.0;
    for (final e in _quantities.entries) {
      total += e.value * (widget.shop.prices[e.key] ?? 0);
    }
    return total.round();
  }

  @override
  Widget build(BuildContext context) {
    final shop = widget.shop;
    final checkedIn = _startedAt != null;
    final items = [
      for (final i in widget.copy.items)
        if (shop.prices.containsKey(i.id)) i,
    ];
    return Scaffold(
      appBar: AppBar(title: Text(shop.name)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text('No signal: this visit is kept on the phone and sent later.'),
          if (shop.cashOnly) const Text('Cash only until a manager approves this shop.'),
          if ((shop.owedPaise ?? 0) > 0)
            Text('Owed ${money(shop.owedPaise!)} when the phone last had signal.'),
          const SizedBox(height: 16),
          if (!checkedIn)
            FilledButton.icon(
              onPressed: _busy ? null : _checkIn,
              icon: const Icon(Icons.login),
              label: const Text('Check in'),
            )
          else ...[
            for (final item in items)
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(item.name),
                subtitle: Text('${money(shop.prices[item.id]!)} a ${item.unit}'),
                trailing: SizedBox(
                  width: 80,
                  child: TextField(
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    textAlign: TextAlign.end,
                    decoration:
                        InputDecoration(hintText: '0', suffixText: item.unit),
                    onChanged: (v) => setState(
                        () => _quantities[item.id] = num.tryParse(v) ?? 0),
                  ),
                ),
              ),
            const SizedBox(height: 16),
            if (_beforeSchemes > 0)
              Text('Order: ${money(_beforeSchemes)} before schemes.'),
            const SizedBox(height: 8),
            FilledButton.icon(
              onPressed: _busy ? null : _checkOut,
              icon: const Icon(Icons.logout),
              label: const Text('Check out'),
            ),
          ],
        ],
      ),
    );
  }
}
