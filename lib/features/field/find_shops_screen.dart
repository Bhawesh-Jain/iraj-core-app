import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../api/models.dart';
import '../../widgets/errors.dart';
import '../../widgets/money.dart';
import '../../widgets/where.dart';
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
      appBar: AppBar(title: Text(t('Find a shop'))),
      body: Column(
        children: [
          Padding(
            padding: EdgeInsets.all(16),
            child: TextField(
              controller: _q,
              textInputAction: TextInputAction.search,
              onSubmitted: (_) => _find(),
              decoration: InputDecoration(
                hintText: t('Name, owner, city or phone'),
                border: OutlineInputBorder(),
                suffixIcon: IconButton(
                  icon: Icon(Icons.search),
                  onPressed: _busy ? null : _find,
                ),
              ),
            ),
          ),
          TextButton.icon(
            onPressed: _busy ? null : () => _find(near: true),
            icon: Icon(Icons.near_me_outlined),
            label: Text(t('Shops near me')),
          ),
          if (_busy) LinearProgressIndicator(),
          Expanded(
            child: rows == null
                ? SizedBox.shrink()
                : rows.isEmpty
                    ? Center(child: Text(t('No shops found.')))
                    : ListView(
                        children: [
                          for (final s in rows)
                            ListTile(
                              title: Text(s.name),
                              subtitle: Text([
                                if (s.metres != null) t('{m} m away', {'m': s.metres}),
                                if (s.city != null) s.city!,
                                if (s.beat != null) s.beat!,
                                if ((s.owedPaise ?? 0) > 0)
                                  t('Owes {money}', {'money': money(s.owedPaise!)}),
                              ].join(' · ')),
                              trailing: Icon(Icons.chevron_right),
                              onTap: () => Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) => ShopScreen(shopId: s.id),
                                ),
                              ),
                            ),
                        ],
                      ),
          ),
        ],
      ),
    );
  }
}
