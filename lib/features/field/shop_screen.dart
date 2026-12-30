import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../api/api.dart';
import '../../api/models.dart';
import '../../widgets/errors.dart';
import '../../widgets/money.dart';
import '../../widgets/where.dart';
import 'providers.dart';

/// A shop: what it owes, checking in and out, and on a visit its order
/// sheet at its own prices, selling from the bag and money collected.
class ShopScreen extends ConsumerStatefulWidget {
  const ShopScreen({super.key, required this.shopId});
  final String shopId;

  @override
  ConsumerState<ShopScreen> createState() => _ShopScreenState();
}

class _ShopScreenState extends ConsumerState<ShopScreen> {
  bool _busy = false;

  /// Something was ordered or sold on this visit, so no reason is asked.
  bool _ordered = false;

  Future<void> _run(Future<void> Function() step) async {
    setState(() => _busy = true);
    try {
      await step();
    } catch (e) {
      if (mounted) showError(context, ref, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _refresh() {
    ref.invalidate(todayProvider);
    ref.invalidate(shopProvider(widget.shopId));
  }

  Future<void> _checkIn() => _run(() async {
        final visit = await ref
            .read(fieldApiProvider)
            .startVisit(widget.shopId, await whereNow());
        _ordered = false;
        _refresh();
        if (mounted && visit.offSite) {
          showDone(context,
              "Checked in. You seem to be away from the shop's pin, so the visit is marked off-site.");
        }
      });

  Future<void> _checkOut(String visitId) async {
    String? reason;
    if (!_ordered) {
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
    await _run(() async {
      await ref.read(fieldApiProvider).endVisit(visitId, noOrderReason: reason);
      _refresh();
      if (mounted) Navigator.of(context).pop();
    });
  }

  Future<void> _order(ShopDetail shop, String? visitId,
      {required bool fromBag}) async {
    final lines = await Navigator.of(context).push<List<Line>>(
      MaterialPageRoute(
        builder: (_) => _OrderSheet(shop: shop, fromBag: fromBag),
      ),
    );
    if (lines == null || lines.isEmpty) return;
    await _run(() async {
      final api = ref.read(fieldApiProvider);
      if (fromBag) {
        final number = await api.sell(widget.shopId, visitId, lines);
        if (mounted) showDone(context, 'Sold. Bill $number is issued.');
      } else {
        final order = await api.takeOrder(widget.shopId, visitId, lines);
        if (mounted) {
          showDone(
              context,
              order.overLimit ??
                  'Order of ${money(order.totalPaise)} booked.');
        }
      }
      _ordered = true;
      _refresh();
    });
  }

  Future<void> _collect(String? visitId) async {
    final taken = await showDialog<_Money>(
      context: context,
      builder: (_) => const _CollectDialog(),
    );
    if (taken == null) return;
    await _run(() async {
      final receipt = await ref.read(fieldApiProvider).collect(
            widget.shopId,
            visitId,
            amountPaise: taken.paise,
            method: taken.method,
            reference: taken.reference,
          );
      _refresh();
      if (mounted) {
        showDone(context,
            'Receipt ${receipt.receiptNumber}. Still owed: ${money(receipt.leftPaise)}.');
      }
    });
  }

  Future<void> _photo() async {
    final picked = await ImagePicker().pickImage(
      source: ImageSource.camera,
      maxWidth: 1600,
      maxHeight: 1600,
      imageQuality: 75,
    );
    if (picked == null) return;
    await _run(() async {
      await ref.read(fieldApiProvider).addShopPhoto(widget.shopId, picked.path);
      if (mounted) showDone(context, 'Photo added.');
    });
  }

  @override
  Widget build(BuildContext context) {
    final detail = ref.watch(shopProvider(widget.shopId));
    final open = ref.watch(todayProvider).value?.openVisit;
    final here = open != null && open.shopId == widget.shopId;
    final elsewhere = open != null && !here;
    return Scaffold(
      appBar: AppBar(
        title: Text(detail.value?.shop.name ?? 'Shop'),
        actions: [
          IconButton(
            tooltip: 'Add a photo',
            icon: const Icon(Icons.photo_camera_outlined),
            onPressed: _busy ? null : _photo,
          ),
        ],
      ),
      body: detail.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => LoadFailed(
          error: e,
          retry: () => ref.invalidate(shopProvider(widget.shopId)),
        ),
        data: (shop) => ListView(
          padding: const EdgeInsets.all(16),
          children: [
            _About(shop: shop),
            const SizedBox(height: 16),
            if (elsewhere)
              Text('You are checked in at ${open.shopName}. Check out there first.')
            else if (!here)
              FilledButton.icon(
                onPressed: _busy ? null : _checkIn,
                icon: const Icon(Icons.login),
                label: const Text('Check in'),
              )
            else ...[
              FilledButton.icon(
                onPressed: _busy
                    ? null
                    : () => _order(shop, open.id, fromBag: false),
                icon: const Icon(Icons.receipt_long),
                label: const Text('Take an order'),
              ),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed:
                    _busy ? null : () => _order(shop, open.id, fromBag: true),
                icon: const Icon(Icons.shopping_bag_outlined),
                label: const Text('Sell from my bag'),
              ),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: _busy ? null : () => _collect(open.id),
                icon: const Icon(Icons.currency_rupee),
                label: const Text('Collect money'),
              ),
              const SizedBox(height: 24),
              TextButton.icon(
                onPressed: _busy ? null : () => _checkOut(open.id),
                icon: const Icon(Icons.logout),
                label: const Text('Check out'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _About extends StatelessWidget {
  const _About({required this.shop});
  final ShopDetail shop;

  @override
  Widget build(BuildContext context) {
    final s = shop.shop;
    final dues = shop.dues;
    final phone = s.phone;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              [shopKinds[s.kind] ?? s.kind, if (s.beat != null) s.beat!]
                  .join(' · '),
              style: Theme.of(context).textTheme.labelLarge,
            ),
            if (s.ownerName != null) Text(s.ownerName!),
            if (phone != null)
              TextButton.icon(
                style: TextButton.styleFrom(padding: EdgeInsets.zero),
                onPressed: () => launchUrl(Uri(scheme: 'tel', path: phone)),
                icon: const Icon(Icons.call, size: 18),
                label: Text(phone),
              ),
            if (shop.cashOnly)
              const Text('Cash only until a manager approves this shop.'),
            if (dues != null && dues.totalPaise > 0)
              Text(
                'Owes ${money(dues.totalPaise)}'
                '${dues.over60Paise > 0 ? ', ${money(dues.over60Paise)} of it over 60 days' : ''}.',
              ),
            if (shop.schemes.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text('Schemes', style: Theme.of(context).textTheme.labelLarge),
              for (final scheme in shop.schemes) Text(scheme.name),
            ],
          ],
        ),
      ),
    );
  }
}

/// Quantities for each item at the shop's prices. The total here is before
/// schemes; Iraj Core works out the real one and says it back.
class _OrderSheet extends StatefulWidget {
  const _OrderSheet({required this.shop, required this.fromBag});
  final ShopDetail shop;
  final bool fromBag;

  @override
  State<_OrderSheet> createState() => _OrderSheetState();
}

class _OrderSheetState extends State<_OrderSheet> {
  final _quantities = <String, num>{};

  int get _beforeSchemes {
    var total = 0.0;
    for (final item in widget.shop.items) {
      total += (_quantities[item.id] ?? 0) * item.unitPaise;
    }
    return total.round();
  }

  @override
  Widget build(BuildContext context) {
    final lines = [
      for (final e in _quantities.entries)
        if (e.value > 0) Line(e.key, e.value),
    ];
    return Scaffold(
      appBar: AppBar(
          title: Text(widget.fromBag ? 'Sell from my bag' : 'Take an order')),
      body: ListView(
        children: [
          for (final item in widget.shop.items)
            ListTile(
              title: Text(item.name),
              subtitle: Text('${money(item.unitPaise)} a ${item.unit}'),
              trailing: SizedBox(
                width: 80,
                child: TextField(
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  textAlign: TextAlign.end,
                  decoration: InputDecoration(hintText: '0', suffixText: item.unit),
                  onChanged: (v) => setState(
                      () => _quantities[item.id] = num.tryParse(v) ?? 0),
                ),
              ),
            ),
          if (widget.shop.items.isEmpty)
            const Padding(
              padding: EdgeInsets.all(24),
              child: Text('This shop has no items on its order sheet.'),
            ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: FilledButton(
            onPressed: lines.isEmpty ? null : () => Navigator.pop(context, lines),
            child: Text(lines.isEmpty
                ? 'Enter quantities'
                : '${widget.fromBag ? 'Sell' : 'Book'} · ${money(_beforeSchemes)} before schemes'),
          ),
        ),
      ),
    );
  }
}

class _Money {
  const _Money(this.paise, this.method, this.reference);
  final int paise;
  final String method;
  final String? reference;
}

class _CollectDialog extends StatefulWidget {
  const _CollectDialog();

  @override
  State<_CollectDialog> createState() => _CollectDialogState();
}

class _CollectDialogState extends State<_CollectDialog> {
  final _amount = TextEditingController();
  final _reference = TextEditingController();
  String _method = 'CASH';

  @override
  void dispose() {
    _amount.dispose();
    _reference.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final paise = paiseFrom(_amount.text);
    return AlertDialog(
      title: const Text('Collect money'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: _amount,
            autofocus: true,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: const InputDecoration(labelText: 'Amount', prefixText: '₹ '),
            onChanged: (_) => setState(() {}),
          ),
          DropdownButtonFormField<String>(
            initialValue: _method,
            decoration: const InputDecoration(labelText: 'How'),
            items: [
              for (final m in collectionMethods.entries)
                DropdownMenuItem(value: m.key, child: Text(m.value)),
            ],
            onChanged: (v) => setState(() => _method = v ?? 'CASH'),
          ),
          if (_method != 'CASH')
            TextField(
              controller: _reference,
              decoration: InputDecoration(
                labelText: _method == 'CHEQUE' ? 'Cheque number' : 'Reference',
              ),
            ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: paise == null
              ? null
              : () => Navigator.pop(
                    context,
                    _Money(
                      paise,
                      _method,
                      _reference.text.trim().isEmpty ? null : _reference.text.trim(),
                    ),
                  ),
          child: Text(paise == null ? 'Collect' : 'Collect ${money(paise)}'),
        ),
      ],
    );
  }
}
