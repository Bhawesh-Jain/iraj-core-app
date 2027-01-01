import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../api/models.dart';
import '../../widgets/errors.dart';
import '../../widgets/money.dart';
import '../../widgets/where.dart';
import '../../ui/kit.dart';
import 'add_shop_screen.dart';
import 'providers.dart';
import 'shop_screen.dart';
import '../../l10n/lang.dart';

/// Shops by name, owner, city or phone, or those within 500 m.
class FindShopsScreen extends ConsumerStatefulWidget {
  const FindShopsScreen({super.key});

  @override
  ConsumerState<FindShopsScreen> createState() => _FindShopsScreenState();
}

class _FindShopsScreenState extends ConsumerState<FindShopsScreen> {
  final _q = TextEditingController();
  List<ShopCard>? _rows;
  bool _busy = false;

  @override
  void dispose() {
    _q.dispose();
    super.dispose();
  }

  Future<void> _find({bool near = false}) async {
    setState(() => _busy = true);
    try {
      final api = ref.read(fieldApiProvider);
      if (near) {
        final pin = await whereNow();
        if (pin == null) {
          if (mounted) {
            showDone(context, t('Turn on location to find shops near you.'));
          }
          return;
        }
        _rows = await api.findShops(near: pin);
      } else {
        _rows = await api.findShops(q: _q.text.trim());
      }
    } catch (e) {
      if (mounted) showError(context, ref, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final rows = _rows;
    return Scaffold(
      appBar: AppBar(
        title: Text(t('Shops')),
        actions: [
          IconButton(
            tooltip: t('Add a shop here'),
            icon: const Icon(Icons.add_business_rounded),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const AddShopScreen()),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
            child: TextField(
              controller: _q,
              textInputAction: TextInputAction.search,
              onSubmitted: (_) => _find(),
              decoration: InputDecoration(
                hintText: t('Name, owner, city or phone'),
                prefixIcon: const Icon(Icons.search_rounded),
                suffixIcon: _busy
                    ? const Padding(
                        padding: EdgeInsets.all(14),
                        child: SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                      )
                    : IconButton(
                        icon: const Icon(Icons.arrow_forward_rounded),
                        onPressed: _find,
                      ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                ActionChip(
                  avatar: const Icon(Icons.near_me_rounded, size: 16),
                  label: Text(t('Shops near me')),
                  onPressed: _busy ? null : () => _find(near: true),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: rows == null
                ? EmptyNote(
                    icon: Icons.storefront_outlined,
                    title: t('Find a shop'),
                    body: t('Search by name, owner, city or phone, or see the shops within 500 metres.'),
                  )
                : rows.isEmpty
                    ? EmptyNote(
                        icon: Icons.search_off_rounded,
                        title: t('No shops found.'),
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                        itemCount: rows.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 10),
                        itemBuilder: (context, i) {
                          final s = rows[i];
                          return RowCard(
                            leading: Initials(s.name),
                            title: s.name,
                            subtitle: [
                              if (s.ownerName != null) s.ownerName!,
                              if (s.city != null) s.city!,
                              if (s.beat != null) s.beat!,
                            ].join(' · '),
                            pills: [
                              if (s.metres != null)
                                Pill(t('{m} m away', {'m': s.metres}),
                                    tone: Tone.brand,
                                    icon: Icons.near_me_rounded),
                              if ((s.owedPaise ?? 0) > 0)
                                Pill(
                                    t('Owes {money}',
                                        {'money': money(s.owedPaise!)}),
                                    tone: Tone.warning),
                            ],
                            onTap: () => Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => ShopScreen(shopId: s.id),
                              ),
                            ),
                          );
                        },
                      ),
          ),
        ],
      ),
    );
  }
}
