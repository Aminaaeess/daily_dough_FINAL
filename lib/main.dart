import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'data/demo_data.dart';
import 'data/fitness_repository.dart';
import 'firebase/firebase_options.dart';
import 'pages/community_page.dart';
import 'pages/home_page.dart';
import 'pages/login_page.dart';
import 'pages/onboarding_page.dart';
import 'pages/profile_page.dart';
import 'pages/progress_page.dart';
import 'pages/workouts_page.dart';
import 'services/analytics.dart';
import 'services/push.dart';
import 'theme/app_theme.dart';
import 'utils/settings.dart';
import 'widgets/glass_nav.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  await Settings.load();
  runApp(const DailyDoughApp());
}

/// Rebuilds the whole app when the light/dark mode changes.
class DailyDoughApp extends StatefulWidget {
  const DailyDoughApp({super.key});

  @override
  State<DailyDoughApp> createState() => _DailyDoughAppState();
}

class _DailyDoughAppState extends State<DailyDoughApp> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  // The phone switched light/dark: follow it when the user chose "system".
  @override
  void didChangePlatformBrightness() {
    if (Settings.darkMode.value == null) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool?>(
      valueListenable: Settings.darkMode,
      builder: (context, pref, _) {
        final platformDark = WidgetsBinding.instance.platformDispatcher.platformBrightness == Brightness.dark;
        AppTheme.dark = pref ?? platformDark;
        SystemChrome.setSystemUIOverlayStyle(AppTheme.dark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark);
        return MaterialApp(
          // A new key rebuilds every screen with the new colors.
          key: ValueKey(AppTheme.dark),
          title: 'Daily Dough',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.data(),
          home: AuthGate(),
        );
      },
    );
  }
}

/// Signed out → your existing LoginPage. Signed in → the fitness app.
class AuthGate extends StatelessWidget {
  AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, snap) {
        if (snap.connectionState == ConnectionState.waiting) {
          return Scaffold(body: Center(child: CircularProgressIndicator(color: AppTheme.ink)));
        }
        final user = snap.data;
        if (user == null) return LoginPage();
        return AppShell(key: ValueKey(user.uid));
      },
    );
  }
}

class AppShell extends StatefulWidget {
  AppShell({super.key});

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  static int _lastTab = 0; // kept when the theme changes
  int _tab = _lastTab;
  CommunityFilter _communityFilter = CommunityFilter.latest;

  @override
  void initState() {//zaza bolchloo bolchloo
    super.initState();
    FitnessRepository.instance.start();
    Track.user(FitnessRepository.instance.uid);
    Track.screen(_tabNames[_tab]);
    _autoDemo();
  }

  Future<void> _autoDemo() async {
    try {
      final added = await DemoData.autoSeedIfNeeded();
      if (added && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Жишээ өгөгдөл нэмэгдлээ. Профайлаас устгаж болно.')),
        );
      }
    } catch (_) {
      // Rules not deployed yet or offline: the Profile button still works later.
    }
    try {
      if (mounted && await FitnessRepository.instance.needsOnboarding() && mounted) {
        await Navigator.of(context).push(MaterialPageRoute<void>(fullscreenDialog: true, builder: (_) => OnboardingPage()));
      }
    } catch (_) {}
    // Ask for notifications after the first-run questions, not before.
    Push.onForeground = (title, body) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(body.isEmpty ? title : '$title\n$body'),
        duration: Duration(seconds: 5),
      ));
    };
    await Push.init();
  }

  static const _tabNames = ['home', 'workouts', 'community', 'progress', 'profile'];

  @override
  void dispose() {
    FitnessRepository.instance.stop();
    super.dispose();
  }

  void _open(int tab) {
    setState(() => _tab = _lastTab = tab);
    Track.screen(_tabNames[tab]);
  }

  void _openFriends() => setState(() {
        _communityFilter = CommunityFilter.following;
        _tab = _lastTab = 2;
      });

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: _tab == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _open(0);
      },
      child: Scaffold(
        extendBody: true,
        body: IndexedStack(
          index: _tab,
          children: [
            HomePage(onOpenTab: _open),
            WorkoutsPage(),
            CommunityPage(
              filter: _communityFilter,
              onFilterChanged: (f) => setState(() => _communityFilter = f),
            ),
            ProgressPage(onOpenTab: _open),
            ProfilePage(onOpenTab: _open, onOpenFriends: _openFriends),
          ],
        ),
        bottomNavigationBar: GlassNavBar(index: _tab, onTap: _open),
      ),
    );
  }
}
