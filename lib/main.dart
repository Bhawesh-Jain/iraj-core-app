import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'auth/session.dart';
import 'auth/sign_in_screen.dart';
import 'auth/workspace_screen.dart';
import 'features/field/today_screen.dart';
import 'l10n/lang.dart';
import 'widgets/errors.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Lang.load();
  runApp(const ProviderScope(child: IrajCoreApp()));
}

class IrajCoreApp extends StatelessWidget {
  const IrajCoreApp({super.key});

  @override
  Widget build(BuildContext context) {
    // A new language rebuilds every screen in it.
    return ValueListenableBuilder<String>(
      valueListenable: Lang.code,
      builder: (context, code, _) => MaterialApp(
        key: ValueKey(code),
        title: 'Iraj Core',
        locale: Locale(code),
        supportedLocales: const [Locale('en'), Locale('hi')],
        localizationsDelegates: const [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        theme: ThemeData(
          colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFFE9732C)),
          useMaterial3: true,
        ),
        home: const _Home(),
      ),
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
