import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../../api/api_error.dart';
import '../../api/models.dart';
import '../../widgets/errors.dart';
import '../../widgets/where.dart';
import 'providers.dart';
import 'shop_screen.dart';
import '../../l10n/lang.dart';

/// A new shop, pinned where the phone stands, with a photo of its board.
class AddShopScreen extends ConsumerStatefulWidget {
  const AddShopScreen({super.key});

  @override
  ConsumerState<AddShopScreen> createState() => _AddShopScreenState();
}

class _AddShopScreenState extends ConsumerState<AddShopScreen> {
  final _name = TextEditingController();
  final _phone = TextEditingController();
  final _owner = TextEditingController();
  final _notes = TextEditingController();
  String _kind = 'KIRANA';
  XFile? _photo;
  bool _busy = false;

  @override
  void dispose() {
    for (final c in [_name, _phone, _owner, _notes]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save({bool anyway = false}) async {
    setState(() => _busy = true);
    final api = ref.read(fieldApiProvider);
    try {
      final id = await api.addShop(
        name: _name.text.trim(),
        phone: _phone.text.trim(),
        ownerName: _owner.text.trim(),
        kind: _kind,
        notes: _notes.text.trim(),
        pin: await whereNow(),
        anyway: anyway,
      );
      final photo = _photo;
      if (photo != null) {
        try {
          await api.addShopPhoto(id, photo.path);
        } catch (e) {
          if (mounted) showError(context, ref, e);
        }
      }
      ref.invalidate(todayProvider);
      if (mounted) {
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (_) => ShopScreen(shopId: id)),
        );
      }
    } catch (e) {
      final error = ApiError.from(e);
      // A shop already pinned close by: the server names it; add anyway?
      if (!anyway && error.code == 'validation' && error.message.contains(' away')) {
        if (!mounted) return;
        final again = await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: Text(t('A shop is close by')),
            content: Text(error.message),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: Text(t('Cancel')),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(context, true),
                child: Text(t('Add it anyway')),
              ),
            ],
          ),
        );
        if (again == true) return _save(anyway: true);
      } else if (mounted) {
        showError(context, ref, e);
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(t('Add a shop here'))),
      body: ListView(
        padding: EdgeInsets.all(16),
        children: [
          Text(t("It's pinned where you stand now.")),
          SizedBox(height: 16),
          TextField(
            controller: _name,
            textCapitalization: TextCapitalization.words,
            decoration: InputDecoration(labelText: t("Shop's name")),
          ),
          DropdownButtonFormField<String>(
            initialValue: _kind,
            decoration: InputDecoration(labelText: t('Kind of shop')),
            items: [
              for (final k in shopKinds.entries)
                DropdownMenuItem(value: k.key, child: Text(t(k.value))),
            ],
            onChanged: (v) => setState(() => _kind = v ?? 'GENERAL'),
          ),
          TextField(
            controller: _owner,
            textCapitalization: TextCapitalization.words,
            decoration: InputDecoration(labelText: t("Owner's name")),
          ),
          TextField(
            controller: _phone,
            keyboardType: TextInputType.phone,
            decoration: InputDecoration(labelText: t('Phone')),
          ),
          TextField(
            controller: _notes,
            decoration: InputDecoration(labelText: t('Notes')),
          ),
          SizedBox(height: 16),
          OutlinedButton.icon(
            onPressed: _busy
                ? null
                : () async {
                    final picked = await ImagePicker().pickImage(
                      source: ImageSource.camera,
                      maxWidth: 1600,
                      maxHeight: 1600,
                      imageQuality: 75,
                    );
                    if (picked != null) setState(() => _photo = picked);
                  },
            icon: Icon(Icons.photo_camera_outlined),
            label: Text(_photo == null ? t('Photo of the board') : t('Photo taken; take again')),
          ),
          SizedBox(height: 24),
          FilledButton(
            onPressed: _busy ? null : _save,
            child: Text(t('Add the shop')),
          ),
        ],
      ),
    );
  }
}
