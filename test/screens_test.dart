@Tags(['screens'])
library;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:iraj_core_app/api/models.dart';
import 'package:iraj_core_app/auth/session.dart';
import 'package:iraj_core_app/auth/sign_in_screen.dart';
import 'package:iraj_core_app/auth/workspace_screen.dart';
import 'package:iraj_core_app/features/field/providers.dart';
import 'package:iraj_core_app/features/field/shop_screen.dart';
import 'package:iraj_core_app/features/more_screen.dart';
import 'package:iraj_core_app/home_shell.dart';
import 'package:iraj_core_app/l10n/lang.dart';
import 'package:iraj_core_app/ui/theme.dart';

/// Pictures of the main screens with made-up data, for looking at the
/// design without a phone. Run by the Screens workflow:
/// flutter test --tags screens --update-goldens
class _FakeSession extends SessionNotifier {
  _FakeSession(this.session);
  final Session session;
  @override
  Future<Session> build() async => session;
}

Map<String, dynamic> _shop(String id, String name, String owner,
        {bool visited = false, int owed = 0, bool approved = true}) =>
    {
      'id': id,
      'name': name,
      'ownerName': owner,
      'city': 'Indore',
      'kind': 'GENERAL',
      'approved': approved,
      'visitedToday': visited,
      'owedPaise': owed,
    };

final _me = Me.fromJson({
  'user': {'id': 'u1', 'name': 'Ravi Sharma', 'email': 'ravi@example.com'},
  'workspaces': [
    {'slug': 'herbal', 'name': 'Herbal Clay', 'available': true, 'uses': ['field']},
    {'slug': 'retail', 'name': 'Sharma Retail', 'available': true, 'uses': ['field']},
  ],
});

Session _session({String? slug = 'herbal'}) => Session(
      token: 't',
      slug: slug,
      me: _me,
      workspaces: _me.workspaces,
    );

Today _today({bool started = true}) => Today.fromJson({
      'day': '2027-01-01',
      'workingDay': started
          ? {'startedAt': DateTime(2027, 1, 1, 9, 12).toUtc().toIso8601String()}
          : null,
      'noticeAccepted': true,
      'notice': '',
      'trailEverySeconds': 300,
      'target': {'targetPaise': 50000000, 'achievedPaise': 31250000},
      'openVisit': started
          ? {
              'id': 'v1',
              'shopId': 's2',
              'shopName': 'Gupta General Store',
              'startedAt':
                  DateTime(2027, 1, 1, 11, 40).toUtc().toIso8601String(),
            }
          : null,
      'totals': {
        'visits': started ? 4 : 0,
        'orderedPaise': started ? 1845000 : 0,
        'collectedPaise': started ? 620000 : 0,
        'heldPaise': started ? 620000 : 0,
      },
      'beats': [
        {
          'id': 'b1',
          'name': 'Vijay Nagar',
          'shops': [
            _shop('s1', 'Shree Krishna Kirana', 'Mahesh Patel', visited: true),
            _shop('s2', 'Gupta General Store', 'Anil Gupta',
                visited: true, owed: 450000),
            _shop('s3', 'New Bharat Medical', 'Sunita Jain'),
            _shop('s4', 'Royal Beauty Corner', 'Pooja Verma',
                approved: false),
          ],
        },
      ],
    });

final _shopDetail = ShopDetail.fromJson({
  'shop': _shop('s2', 'Gupta General Store', 'Anil Gupta', owed: 450000)
    ..['phone'] = '9800000000'
    ..['beat'] = 'Vijay Nagar',
  'sheet': {
    'cashOnly': false,
    'items': [
      {'id': 'i1', 'name': 'Multani Mitti 100 g', 'unit': 'pc', 'unitPaise': 4500},
      {'id': 'i2', 'name': 'Multani Mitti 250 g', 'unit': 'pc', 'unitPaise': 9500},
    ],
    'schemes': [
      {'id': 'x1', 'name': '10 + 1 on 100 g'},
    ],
  },
  'dues': {'totalPaise': 450000, 'over60Paise': 0},
});

Future<void> _fonts() async {
  Future<void> load(String family, List<String> files) async {
    final loader = FontLoader(family);
    for (final f in files) {
      loader.addFont(rootBundle.load('assets/fonts/$f'));
    }
    await loader.load();
  }

  await load('Outfit', [
    'Outfit-Regular.ttf',
    'Outfit-Medium.ttf',
    'Outfit-SemiBold.ttf',
    'Outfit-Bold.ttf',
  ]);
  await load('Montserrat', [
    'Montserrat-SemiBold.ttf',
    'Montserrat-Bold.ttf',
    'Montserrat-ExtraBold.ttf',
  ]);
  await load('NotoSansDevanagari', [
    'NotoSansDevanagari-Regular.ttf',
    'NotoSansDevanagari-Medium.ttf',
    'NotoSansDevanagari-SemiBold.ttf',
    'NotoSansDevanagari-Bold.ttf',
  ]);
  final icons = FontLoader('MaterialIcons')
    ..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'));
  await icons.load();
}

Future<void> _shot(
  WidgetTester tester,
  String name,
  Widget screen, {
  Session? session,
  Today? today,
  Brightness brightness = Brightness.light,
}) async {
  tester.view.physicalSize = const Size(1080, 2340);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  // Real shadows, as on a phone, put back before the test's own checks.
  debugDisableShadows = false;
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        sessionProvider.overrideWith(() => _FakeSession(session ?? _session())),
        todayProvider.overrideWith((ref) async => today ?? _today()),
        shopProvider.overrideWith((ref, id) async => _shopDetail),
      ],
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: irajTheme(brightness),
        locale: Locale(Lang.code.value),
        supportedLocales: const [Locale('en'), Locale('hi')],
        localizationsDelegates: const [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        home: screen,
      ),
    ),
  );
  for (var i = 0; i < 6; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
  await expectLater(
      find.byType(MaterialApp), matchesGoldenFile('screens/$name.png'));
  debugDisableShadows = true;
}

void main() {
  setUpAll(_fonts);
  tearDown(() => Lang.code.value = 'en');

  testWidgets('sign in', (t) => _shot(t, 'sign_in', const SignInScreen()));
  testWidgets('workspaces',
      (t) => _shot(t, 'workspaces', const WorkspaceScreen(),
          session: _session(slug: null)));
  testWidgets('today, not started',
      (t) => _shot(t, 'today_start', const HomeShell(),
          today: _today(started: false)));
  testWidgets('today, working', (t) => _shot(t, 'today', const HomeShell()));
  testWidgets('today, dark',
      (t) => _shot(t, 'today_dark', const HomeShell(),
          brightness: Brightness.dark));
  testWidgets('today, Hindi', (t) async {
    Lang.code.value = 'hi';
    await _shot(t, 'today_hindi', const HomeShell());
  });
  testWidgets('shop', (t) => _shot(t, 'shop', const ShopScreen(shopId: 's2')));
  testWidgets('more', (t) => _shot(t, 'more', const MoreScreen()));
}
