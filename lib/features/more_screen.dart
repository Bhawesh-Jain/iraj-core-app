import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../auth/session.dart';
import '../config.dart';
import '../l10n/lang.dart';
import '../location/battery_screen.dart';
import '../ui/kit.dart';
import '../ui/tokens.dart';
import 'field/add_shop_screen.dart';

/// Who's signed in and where, and everything that isn't the day's work:
/// adding a shop, the screen-off setup, language, switching, signing out.
class MoreScreen extends ConsumerWidget {
  const MoreScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(sessionProvider).value;
    final user = session?.me?.user;
    final workspace = session?.workspace;
    final many = (session?.workspaces.length ?? 0) > 1;
    final theme = Theme.of(context);
    final c = context.iraj;
    void open(Widget screen) => Navigator.of(context)
        .push(MaterialPageRoute(builder: (_) => screen));

    return Scaffold(
      appBar: AppBar(title: Text(t('More'))),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
        children: [
          Panel(
            child: Row(
              children: [
                Initials(user?.name ?? '?', size: 52),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(user?.name ?? '',
                          style: theme.textTheme.titleMedium),
                      if (user?.email != null)
                        Text(user!.email!, style: theme.textTheme.bodySmall),
                      if (workspace != null) ...[
                        const SizedBox(height: 6),
                        Pill(workspace.name,
                            tone: Tone.brand, icon: Icons.business_rounded),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          _Group(children: [
            _Row(
              icon: Icons.add_business_rounded,
              title: t('Add a shop here'),
              onTap: () => open(AddShopScreen()),
            ),
            _Row(
              icon: Icons.battery_charging_full_rounded,
              title: t('Keep recording with the screen off'),
              onTap: () => open(BatteryScreen()),
            ),
          ]),
          const SizedBox(height: 16),
          _Group(children: [
            _Row(
              icon: Icons.translate_rounded,
              title: t('Language'),
              value: Lang.code.value == 'hi' ? 'हिंदी' : 'English',
              onTap: () => Lang.choose(Lang.code.value == 'hi' ? 'en' : 'hi'),
            ),
            if (many)
              _Row(
                icon: Icons.swap_horiz_rounded,
                title: t('Switch workspace'),
                onTap: () => ref.read(sessionProvider.notifier).switchWorkspace(),
              ),
          ]),
          const SizedBox(height: 16),
          _Group(children: [
            _Row(
              icon: Icons.logout_rounded,
              title: t('Sign out'),
              danger: true,
              onTap: () async {
                final sure = await showDialog<bool>(
                  context: context,
                  builder: (context) => AlertDialog(
                    title: Text(t('Sign out?')),
                    content: Text(t('Anything not yet sent from this phone is lost, and your trail stops.')),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(context, false),
                        child: Text(t('Not now')),
                      ),
                      FilledButton(
                        onPressed: () => Navigator.pop(context, true),
                        child: Text(t('Sign out')),
                      ),
                    ],
                  ),
                );
                if (sure == true) {
                  await ref.read(sessionProvider.notifier).signOut();
                }
              },
            ),
          ]),
          const SizedBox(height: 28),
          Center(
            child: Column(
              children: [
                const Wordmark(size: 15),
                const SizedBox(height: 4),
                Text(t('Version {v}', {'v': Config.appVersion}),
                    style: theme.textTheme.bodySmall
                        ?.copyWith(color: c.mutedForeground)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Group extends StatelessWidget {
  const _Group({required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Panel(
      padding: EdgeInsets.zero,
      child: Column(
        children: [
          for (var i = 0; i < children.length; i++) ...[
            if (i > 0) const Divider(indent: 60),
            children[i],
          ],
        ],
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({
    required this.icon,
    required this.title,
    required this.onTap,
    this.value,
    this.danger = false,
  });
  final IconData icon;
  final String title;
  final String? value;
  final VoidCallback onTap;
  final bool danger;

  @override
  Widget build(BuildContext context) {
    final c = context.iraj;
    final theme = Theme.of(context);
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(
          children: [
            IconBadge(icon,
                size: 34,
                background: danger ? c.destructiveSoft : c.muted,
                foreground: danger ? c.destructive : c.foreground),
            const SizedBox(width: 12),
            Expanded(
              child: Text(title,
                  style: theme.textTheme.titleSmall?.copyWith(
                      color: danger ? c.destructive : null,
                      fontWeight: FontWeight.w500,
                      fontSize: 15)),
            ),
            if (value != null)
              Text(value!,
                  style: theme.textTheme.bodyMedium
                      ?.copyWith(color: c.mutedForeground)),
            if (!danger)
              Icon(Icons.chevron_right_rounded, color: c.mutedForeground),
          ],
        ),
      ),
    );
  }
}
