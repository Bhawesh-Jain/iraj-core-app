import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';

import '../../api/models.dart';
import '../../local/offline.dart';
import '../../local/store.dart';
import '../../widgets/money.dart';
import '../../widgets/where.dart';
import '../../l10n/lang.dart';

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
        if (!snap.hasData) return Center(child: CircularProgressIndicator());
        final (copy, visits) = snap.data!;
        if (copy == null) {
          return _NoSignal(
            text:
                t("No signal, and today's shops aren't on this phone yet. They're kept once you start your day with signal."),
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
                margin: EdgeInsets.all(16),
                child: Padding(
                  padding: EdgeInsets.all(16),
                  child: Text(
                    [
                      t('No signal. Working from the shops kept on this phone for {day}.', {'day': copy.day}),
                      waiting == 0
                          ? t('Nothing is waiting to be sent.')
                          : waiting == 1
                              ? t('1 visit is waiting to be sent.')
                              : t('{n} visits are waiting to be sent.', {'n': waiting}),
                      t('Money and sales from the bag need signal.'),
                    ].join(' '),
                  ),
                ),
              ),
              for (final beat in copy.beats) ...[
                Padding(
                  padding: EdgeInsets.fromLTRB(16, 16, 16, 4),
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
                      if ((shop.owedPaise ?? 0) > 0) t('Owed {money}', {'money': money(shop.owedPaise!)}),
                      if (shop.cashOnly) t('Cash only'),
                    ].join(' · ')),
                    trailing: Icon(Icons.chevron_right),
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
        padding: EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(text, textAlign: TextAlign.center),
            SizedBox(height: 16),
            FilledButton(onPressed: retry, child: Text(t('Try again'))),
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
          title: Text(t('Why no order?')),
          children: [
            for (final r in noOrderReasons.entries)
              SimpleDialogOption(
                onPressed: () => Navigator.pop(context, r.key),
                child: Text(t(r.value)),
              ),
          ],
        ),
      );
      if (reason == null) return;
    }
    setState(() => _busy = true);
    final store = await LocalStore.open();
    await store.queueVisit({
      'key': Uuid().v4().replaceAll('-', ''),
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
        padding: EdgeInsets.all(16),
        children: [
          Text(t('No signal: this visit is kept on the phone and sent later.')),
          if (shop.cashOnly) Text(t('Cash only until a manager approves this shop.')),
          if ((shop.owedPaise ?? 0) > 0)
            Text(t('Owed {money} when the phone last had signal.', {'money': money(shop.owedPaise!)})),
          SizedBox(height: 16),
          if (!checkedIn)
            FilledButton.icon(
              onPressed: _busy ? null : _checkIn,
              icon: Icon(Icons.login),
              label: Text(t('Check in')),
            )
          else ...[
            for (final item in items)
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(item.name),
                subtitle: Text(t('{money} a {unit}', {'money': money(shop.prices[item.id]!), 'unit': item.unit})),
                trailing: SizedBox(
                  width: 80,
                  child: TextField(
                    keyboardType:
                        TextInputType.numberWithOptions(decimal: true),
                    textAlign: TextAlign.end,
                    decoration:
                        InputDecoration(hintText: '0', suffixText: item.unit),
                    onChanged: (v) => setState(
                        () => _quantities[item.id] = num.tryParse(v) ?? 0),
                  ),
                ),
              ),
            SizedBox(height: 16),
            if (_beforeSchemes > 0)
              Text(t('Order: {money} before schemes.', {'money': money(_beforeSchemes)})),
            SizedBox(height: 8),
            FilledButton.icon(
              onPressed: _busy ? null : _checkOut,
              icon: Icon(Icons.logout),
              label: Text(t('Check out')),
            ),
          ],
        ],
      ),
    );
  }
}
