import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'session.dart';
import '../l10n/lang.dart';

/// Shown only when the person is in more than one workspace.
class WorkspaceScreen extends ConsumerWidget {
  const WorkspaceScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(sessionProvider).value;
    final workspaces = session?.me?.workspaces ?? const [];
    return Scaffold(
      appBar: AppBar(
        title: Text(t('Choose a workspace')),
        actions: [
          TextButton(
            onPressed: () => ref.read(sessionProvider.notifier).signOut(),
            child: Text(t('Sign out')),
          ),
        ],
      ),
      body: workspaces.isEmpty
          ? Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  t("You aren't a member of any workspace yet. Ask your manager to add you."),
                  textAlign: TextAlign.center,
                ),
              ),
            )
          : ListView(
              children: [
                for (final w in workspaces)
                  ListTile(
                    title: Text(w.name),
                    subtitle: w.available ? null : Text(t('Not available right now')),
                    enabled: w.available,
                    trailing: Icon(Icons.chevron_right),
                    onTap: () =>
                        ref.read(sessionProvider.notifier).pickWorkspace(w.slug),
                  ),
              ],
            ),
    );
  }
}
