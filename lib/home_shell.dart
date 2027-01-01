import 'package:flutter/material.dart';

import 'features/field/find_shops_screen.dart';
import 'features/field/my_trail_screen.dart';
import 'features/field/today_screen.dart';
import 'features/more_screen.dart';
import 'l10n/lang.dart';

/// The app's four places, along the bottom: Today, Shops, My trail, More.
/// A tab is built the first time it's opened, then kept.
class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _tab = 0;
  final _opened = <int>{0};

  void _go(int tab) => setState(() {
        _tab = tab;
        _opened.add(tab);
      });

  @override
  Widget build(BuildContext context) {
    final pages = <Widget>[
      TodayScreen(onFindShops: () => _go(1)),
      const FindShopsScreen(),
      const MyTrailScreen(),
      const MoreScreen(),
    ];
    return Scaffold(
      body: IndexedStack(
        index: _tab,
        children: [
          for (var i = 0; i < pages.length; i++)
            _opened.contains(i) ? pages[i] : const SizedBox.shrink(),
        ],
      ),
      bottomNavigationBar: DecoratedBox(
        decoration: BoxDecoration(
          border: Border(
            top: BorderSide(color: Theme.of(context).dividerColor),
          ),
        ),
        child: NavigationBar(
          selectedIndex: _tab,
          onDestinationSelected: _go,
          destinations: [
            NavigationDestination(
              icon: const Icon(Icons.today_outlined),
              selectedIcon: const Icon(Icons.today_rounded),
              label: t('Today'),
            ),
            NavigationDestination(
              icon: const Icon(Icons.storefront_outlined),
              selectedIcon: const Icon(Icons.storefront_rounded),
              label: t('Shops'),
            ),
            NavigationDestination(
              icon: const Icon(Icons.route_outlined),
              selectedIcon: const Icon(Icons.route_rounded),
              label: t('My trail'),
            ),
            NavigationDestination(
              icon: const Icon(Icons.menu_rounded),
              selectedIcon: const Icon(Icons.menu_open_rounded),
              label: t('More'),
            ),
          ],
        ),
      ),
    );
  }
}
