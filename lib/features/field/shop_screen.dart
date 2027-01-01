import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../api/api.dart';
import '../../api/models.dart';
import '../../ui/kit.dart';
import '../../ui/tokens.dart';
import '../../widgets/errors.dart';
import '../../widgets/money.dart';
import '../../widgets/where.dart';
import 'providers.dart';
import '../../l10n/lang.dart';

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
              t("Checked in. You seem to be away from the shop's pin, so the visit is marked off-site."));
        }
      });

  Future<void> _checkOut(String visitId) async {
    String? reason;
    if (!_ordered) {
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
        if (mounted) showDone(context, t('Sold. Bill {number} is issued.', {'number': number}));
      } else {
        final order = await api.takeOrder(widget.shopId, visitId, lines);
        if (mounted) {
          showDone(
              context,
              order.overLimit ??
                  t('Order of {money} booked.', {'money': money(order.totalPaise)}));
        }
      }
      _ordered = true;
      _refresh();
    });
  }

  Future<void> _collect(String? visitId) async {
    final taken = await showDialog<_Money>(
      context: context,
      builder: (_) => _CollectDialog(),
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
            t('Receipt {number}. Still owed: {money}.', {'number': receipt.receiptNumber, 'money': money(receipt.leftPaise)}));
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
      if (mounted) showDone(context, t('Photo added.'));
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
        title: Text(detail.value?.shop.name ?? t('Shop')),
        actions: [
          IconButton(
            tooltip: t('Add a photo'),
            icon: Icon(Icons.photo_camera_outlined),
            onPressed: _busy ? null : _photo,
          ),
        ],
      ),
      body: detail.when(
        loading: () => Center(child: CircularProgressIndicator()),
        error: (e, _) => LoadFailed(
          error: e,
          retry: () => ref.invalidate(shopProvider(widget.shopId)),
        ),
        data: (shop) => ListView(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
          children: [
            _About(shop: shop, here: here),
            const SizedBox(height: 16),
            if (elsewhere)
              Panel(
                color: context.iraj.warningSoft,
                borderColor: context.iraj.warning.withValues(alpha: 0.35),
                child: Row(
                  children: [
                    Icon(Icons.info_outline_rounded,
                        color: context.iraj.warning),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(t(
                          'You are checked in at {shop}. Check out there first.',
                          {'shop': open.shopName})),
                    ),
                  ],
                ),
              )
            else if (!here)
              BrandButton(
                label: t('Check in'),
                icon: Icons.login_rounded,
                busy: _busy,
                onPressed: _checkIn,
              )
            else ...[
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(
                      child: ActionTile(
                        icon: Icons.receipt_long_rounded,
                        label: t('Take an order'),
                        primary: true,
                        onTap: _busy
                            ? null
                            : () => _order(shop, open.id, fromBag: false),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: ActionTile(
                        icon: Icons.shopping_bag_rounded,
                        label: t('Sell from my bag'),
                        onTap: _busy
                            ? null
                            : () => _order(shop, open.id, fromBag: true),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: ActionTile(
                        icon: Icons.currency_rupee_rounded,
                        label: t('Collect money'),
                        onTap: _busy ? null : () => _collect(open.id),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              OutlinedButton.icon(
                onPressed: _busy ? null : () => _checkOut(open.id),
                icon: const Icon(Icons.logout_rounded),
                label: Text(t('Check out')),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _About extends StatelessWidget {
  const _About({required this.shop, required this.here});
  final ShopDetail shop;
  final bool here;

  @override
  Widget build(BuildContext context) {
    final s = shop.shop;
    final dues = shop.dues;
    final phone = s.phone;
    final c = context.iraj;
    final theme = Theme.of(context);
    return Panel(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Initials(s.name, size: 52),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(s.name, style: theme.textTheme.titleLarge),
                    const SizedBox(height: 2),
                    Text(
                      [
                        t(shopKinds[s.kind] ?? s.kind),
                        if (s.beat != null) s.beat!,
                      ].join(' · '),
                      style: theme.textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              if (here)
                Pill(t('Checked in'),
                    tone: Tone.success, icon: Icons.check_rounded),
              if (shop.cashOnly) Pill(t('Cash only')),
              if (dues != null && dues.totalPaise > 0)
                Pill(t('Owes {money}', {'money': money(dues.totalPaise)}),
                    tone: dues.over60Paise > 0 ? Tone.danger : Tone.warning),
            ],
          ),
          if (s.ownerName != null || phone != null) ...[
            const SizedBox(height: 14),
            const Divider(),
            const SizedBox(height: 6),
            Row(
              children: [
                Icon(Icons.person_outline_rounded,
                    size: 18, color: c.mutedForeground),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(s.ownerName ?? '',
                      style: theme.textTheme.bodyMedium),
                ),
                if (phone != null)
                  FilledButton.tonalIcon(
                    style: FilledButton.styleFrom(
                      backgroundColor: c.successSoft,
                      foregroundColor: c.success,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 10),
                    ),
                    onPressed: () =>
                        launchUrl(Uri(scheme: 'tel', path: phone)),
                    icon: const Icon(Icons.call_rounded, size: 18),
                    label: Text(t('Call')),
                  ),
              ],
            ),
          ],
          if (shop.cashOnly) ...[
            const SizedBox(height: 10),
            Text(t('Cash only until a manager approves this shop.'),
                style: theme.textTheme.bodySmall),
          ],
          if (dues != null && dues.totalPaise > 0) ...[
            const SizedBox(height: 10),
            Text(
              dues.over60Paise > 0
                  ? t('Owes {money}, {old} of it over 60 days.', {
                      'money': money(dues.totalPaise),
                      'old': money(dues.over60Paise),
                    })
                  : t('Owes {money}.', {'money': money(dues.totalPaise)}),
              style: theme.textTheme.bodySmall,
            ),
          ],
          if (shop.schemes.isNotEmpty) ...[
            const SizedBox(height: 14),
            Text(t('Schemes'), style: theme.textTheme.labelMedium),
            const SizedBox(height: 6),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final scheme in shop.schemes)
                  Pill(scheme.name,
                      tone: Tone.brand, icon: Icons.local_offer_rounded),
              ],
            ),
          ],
        ],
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
  final _fields = <String, TextEditingController>{};

  @override
  void dispose() {
    for (final f in _fields.values) {
      f.dispose();
    }
    super.dispose();
  }

  TextEditingController _field(String id) =>
      _fields.putIfAbsent(id, () => TextEditingController());

  int get _beforeSchemes {
    var total = 0.0;
    for (final item in widget.shop.items) {
      total += (_quantities[item.id] ?? 0) * item.unitPaise;
    }
    return total.round();
  }

  void _step(String id, int by) {
    final now = (_quantities[id] ?? 0) + by;
    final next = now < 0 ? 0 : now;
    setState(() => _quantities[id] = next);
    final text = next == 0 ? '' : '$next';
    _field(id).value = TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }

  @override
  Widget build(BuildContext context) {
    final lines = [
      for (final e in _quantities.entries)
        if (e.value > 0) Line(e.key, e.value),
    ];
    final c = context.iraj;
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(
            widget.fromBag ? t('Sell from my bag') : t('Take an order')),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
        children: [
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Text(widget.shop.shop.name,
                style: theme.textTheme.bodySmall),
          ),
          for (final item in widget.shop.items)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Panel(
                borderColor: (_quantities[item.id] ?? 0) > 0
                    ? c.primary.withValues(alpha: 0.5)
                    : null,
                padding: const EdgeInsets.fromLTRB(14, 12, 10, 12),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(item.name,
                              style: theme.textTheme.titleSmall
                                  ?.copyWith(fontSize: 15)),
                          const SizedBox(height: 2),
                          Text(
                            t('{money} a {unit}', {
                              'money': money(item.unitPaise),
                              'unit': item.unit,
                            }),
                            style: theme.textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                    _StepButton(
                      icon: Icons.remove_rounded,
                      onTap: () => _step(item.id, -1),
                    ),
                    SizedBox(
                      width: 56,
                      child: TextField(
                        controller: _field(item.id),
                        keyboardType: const TextInputType.numberWithOptions(
                            decimal: true),
                        textAlign: TextAlign.center,
                        style: theme.textTheme.titleMedium,
                        decoration: const InputDecoration(
                          hintText: '0',
                          isDense: true,
                          filled: false,
                          border: InputBorder.none,
                          enabledBorder: InputBorder.none,
                          focusedBorder: InputBorder.none,
                          contentPadding: EdgeInsets.symmetric(vertical: 8),
                        ),
                        onChanged: (v) => setState(
                            () => _quantities[item.id] = num.tryParse(v) ?? 0),
                      ),
                    ),
                    _StepButton(
                      icon: Icons.add_rounded,
                      primary: true,
                      onTap: () => _step(item.id, 1),
                    ),
                  ],
                ),
              ),
            ),
          if (widget.shop.items.isEmpty)
            EmptyNote(
              icon: Icons.inventory_2_outlined,
              title: t('This shop has no items on its order sheet.'),
            ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Container(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
          decoration: BoxDecoration(
            color: c.card,
            border: Border(top: BorderSide(color: c.border)),
          ),
          child: BrandButton(
            label: lines.isEmpty
                ? t('Enter quantities')
                : widget.fromBag
                    ? t('Sell · {money} before schemes',
                        {'money': money(_beforeSchemes)})
                    : t('Book · {money} before schemes',
                        {'money': money(_beforeSchemes)}),
            icon: lines.isEmpty ? null : Icons.check_rounded,
            onPressed:
                lines.isEmpty ? null : () => Navigator.pop(context, lines),
          ),
        ),
      ),
    );
  }
}

class _StepButton extends StatelessWidget {
  const _StepButton(
      {required this.icon, required this.onTap, this.primary = false});
  final IconData icon;
  final VoidCallback onTap;
  final bool primary;

  @override
  Widget build(BuildContext context) {
    final c = context.iraj;
    return Material(
      color: primary ? c.accent : c.muted,
      borderRadius: BorderRadius.circular(Radii.md),
      child: InkWell(
        borderRadius: BorderRadius.circular(Radii.md),
        onTap: onTap,
        child: SizedBox(
          width: 40,
          height: 40,
          child: Icon(icon,
              size: 20, color: primary ? c.accentForeground : c.foreground),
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
      title: Text(t('Collect money')),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: _amount,
            autofocus: true,
            keyboardType: TextInputType.numberWithOptions(decimal: true),
            decoration: InputDecoration(labelText: t('Amount'), prefixText: '₹ '),
            onChanged: (_) => setState(() {}),
          ),
          DropdownButtonFormField<String>(
            initialValue: _method,
            decoration: InputDecoration(labelText: t('How')),
            items: [
              for (final m in collectionMethods.entries)
                DropdownMenuItem(value: m.key, child: Text(t(m.value))),
            ],
            onChanged: (v) => setState(() => _method = v ?? 'CASH'),
          ),
          if (_method != 'CASH')
            TextField(
              controller: _reference,
              decoration: InputDecoration(
                labelText: _method == 'CHEQUE' ? t('Cheque number') : t('Reference'),
              ),
            ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(t('Cancel')),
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
          child: Text(paise == null ? t('Collect') : t('Collect {money}', {'money': money(paise)})),
        ),
      ],
    );
  }
}
