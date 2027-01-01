import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../l10n/lang.dart';
import '../ui/kit.dart';
import '../ui/tokens.dart';
import 'session.dart';

/// Shown only when the person does field sales in more than one workspace.
/// Workspaces without Field Sales for them aren't listed.
class WorkspaceScreen extends ConsumerWidget {
  const WorkspaceScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(sessionProvider).value;
    final workspaces = session?.workspaces ?? const [];
    final name = session?.me?.user.name;
    final theme = Theme.of(context);
    final c = context.iraj;
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
          children: [
            Row(
              children: [
                const BrandMark(size: 36),
                const SizedBox(width: 10),
                const Wordmark(size: 19),
                const Spacer(),
                TextButton(
                  onPressed: () =>
                      ref.read(sessionProvider.notifier).signOut(),
                  child: Text(t('Sign out')),
                ),
              ],
            ),
            const SizedBox(height: 32),
            if (name != null)
              Text(t('Hello, {name}', {'name': name.split(' ').first}),
                  style: theme.textTheme.labelLarge
                      ?.copyWith(color: c.mutedForeground)),
            const SizedBox(height: 4),
            Text(t('Where are you selling today?'),
                style: theme.textTheme.headlineSmall),
            const SizedBox(height: 20),
            if (workspaces.isEmpty)
              Panel(
                child: EmptyNote(
                  icon: Icons.storefront_outlined,
                  title: t('No field sales for you yet'),
                  body: t('None of your workspaces has Field Sales set up for you. Ask your manager to switch it on and add you as a salesperson.'),
                ),
              )
            else
              for (final w in workspaces) ...[
                RowCard(
                  leading: Initials(w.name, size: 46),
                  title: w.name,
                  pills: [
                    Pill(t('Field Sales'),
                        tone: Tone.brand, icon: Icons.route_rounded),
                  ],
                  onTap: () => ref
                      .read(sessionProvider.notifier)
                      .pickWorkspace(w.slug),
                ),
                const SizedBox(height: 10),
              ],
          ],
        ),
      ),
    );
  }
}
