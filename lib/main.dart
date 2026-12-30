import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'auth/session.dart';
import 'auth/sign_in_screen.dart';
import 'auth/workspace_screen.dart';
import 'features/field/today_screen.dart';
import 'widgets/errors.dart';

void main() {
  runApp(const ProviderScope(child: IrajCoreApp()));
}

class IrajCoreApp extends StatelessWidget {
  const IrajCoreApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Iraj Core',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFFE9732C)),
        useMaterial3: true,
      ),
      home: const _Home(),
    );
  }
}

/// Signed out → sign in; more than one workspace → choose; then Today.
class _Home extends ConsumerWidget {
  const _Home();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(sessionProvider);
    return session.when(
      loading: () =>
          const Scaffold(body: Center(child: CircularProgressIndicator())),
      error: (e, _) => Scaffold(
        body: LoadFailed(error: e, retry: () => ref.invalidate(sessionProvider)),
      ),
      data: (s) {
        if (!s.signedIn) return const SignInScreen();
        if (s.slug == null) return const WorkspaceScreen();
        return const TodayScreen();
      },
    );
  }
}
