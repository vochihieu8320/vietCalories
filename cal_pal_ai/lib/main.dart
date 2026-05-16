import 'dart:io';

import 'package:app_links/app_links.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'branding.dart';
import 'screens/account_screen.dart';
import 'screens/badges_screen.dart';
import 'screens/coach_screen.dart';
import 'screens/diary_screen.dart';
import 'screens/home_screen.dart';
import 'screens/onboarding_screen.dart';
import 'screens/photo_confirm_screen.dart';
import 'screens/photo_screens.dart';
import 'screens/plan_edit_screen.dart';
import 'screens/profile_screen.dart';
import 'screens/share_screen.dart';
import 'screens/signin_screen.dart';
import 'screens/stats_screen.dart';
import 'screens/streak_screen.dart';
import 'screens/water_screen.dart';
import 'services/analyze_service.dart';
import 'services/api_config.dart';
import 'services/meal_service.dart';
import 'services/profile_service.dart';
import 'services/streak.dart';
import 'theme/app_colors.dart';
import 'theme/app_text.dart';
import 'widgets/bottom_nav.dart';
import 'widgets/celebration_dialog.dart';
import 'state/coach_fab_position.dart';
import 'widgets/coach_fab.dart';
import 'widgets/water_log_sheet.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Disable runtime font fetching — when the device can't reach fonts.gstatic.com,
  // GoogleFonts.sora/dmSans throw and the affected Text widgets render invisibly.
  // With this flag false, GoogleFonts silently falls back to system fonts.
  GoogleFonts.config.allowRuntimeFetching = false;
  // i18n: easy_localization loads JSON files from assets/translations/ and
  // persists the chosen locale via SharedPreferences. Default is Vietnamese.
  await EasyLocalization.ensureInitialized();
  await Supabase.initialize(
    url: supabaseUrl,
    anonKey: supabaseAnonKey,
    debug: true,
  );

  // Diagnostic: log every deep link the app receives so we can see what URL
  // (if any) actually comes back from the OAuth flow.
  final appLinks = AppLinks();
  final initial = await appLinks.getInitialLink();
  // ignore: avoid_print
  print('[DEEPLINK] initial: $initial');
  appLinks.uriLinkStream.listen((uri) {
    // ignore: avoid_print
    print('[DEEPLINK] received: $uri');
  });

  runApp(
    EasyLocalization(
      supportedLocales: const [Locale('vi'), Locale('en')],
      path: 'assets/translations',
      fallbackLocale: const Locale('vi'),
      startLocale: const Locale('vi'),
      child: const ProviderScope(child: CalPalApp()),
    ),
  );
}

class CalPalApp extends StatelessWidget {
  const CalPalApp({super.key});

  @override
  Widget build(BuildContext context) {
    SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.dark,
    ));
    return MaterialApp(
      title: appName,
      debugShowCheckedModeBanner: false,
      localizationsDelegates: context.localizationDelegates,
      supportedLocales: context.supportedLocales,
      locale: context.locale,
      theme: ThemeData(
        scaffoldBackgroundColor: AppColors.bg,
        textTheme: GoogleFonts.dmSansTextTheme(),
        colorScheme: ColorScheme.fromSeed(
          seedColor: AppColors.green,
          surface: AppColors.bg,
        ),
        useMaterial3: true,
      ),
      home: const RootScreen(),
    );
  }
}

enum AppScreen {
  onboarding,
  signIn,
  account,
  home,
  diary,
  photoCam,
  photoScan,
  photoResult,
  streak,
  badges,
  water,
  stats,
  coach,
  profile,
  planEdit,
  shareStreak,
  shareDay,
  shareMeal,
}

class RootScreen extends ConsumerStatefulWidget {
  const RootScreen({super.key});

  @override
  ConsumerState<RootScreen> createState() => _RootScreenState();
}

class _RootScreenState extends ConsumerState<RootScreen> {
  AppScreen _screen = AppScreen.signIn;
  String? _savedToast;
  String? _onboardingResumeStep;
  // True while the cold-start routing decision is still in flight. We render a
  // branded splash during this window so users don't briefly see the sign-in
  // form before being routed elsewhere — the flicker felt unprofessional.
  bool _isBooting = true;

  @override
  void initState() {
    super.initState();
    // Cold-start routing: if Supabase already has a persisted session (returning
    // user), the auth listener won't fire on the initial value, so we'd be
    // stuck on the sign-in screen. Route off /me on first frame instead.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _routeFromMeIfSignedIn();
    });
  }

  Future<void> _routeFromMeIfSignedIn() async {
    final session = Supabase.instance.client.auth.currentSession;
    if (session == null) {
      if (mounted) setState(() => _isBooting = false);
      return;
    }
    try {
      final u = await ref.read(profileServiceProvider).getMe();
      debugPrint(
        '[ROOT] cold-start /me: step=${u.onboardingStep}, '
        'completed=${u.onboardingCompletedAt}',
      );
      if (!mounted) return;
      if (u.hasFinishedOnboarding) {
        _screen = AppScreen.home;
      } else {
        _onboardingResumeStep = u.onboardingStep;
        _screen = AppScreen.onboarding;
      }
      setState(() => _isBooting = false);
    } catch (e) {
      debugPrint('[ROOT] cold-start /me failed: $e');
      if (mounted) setState(() => _isBooting = false);
    }
  }

  void _go(AppScreen s) {
    setState(() => _screen = s);
  }

  Future<void> _capturePhoto() async {
    try {
      final picker = ImagePicker();
      final xfile = await picker.pickImage(
        source: ImageSource.camera,
        imageQuality: 80,
      );
      if (xfile == null || !mounted) return;
      final file = File(xfile.path);
      final initialMeal = detectMealType(DateTime.now());
      await Navigator.of(context).push<void>(
        MaterialPageRoute(
          fullscreenDialog: true,
          builder: (_) => PhotoConfirmScreen(
            image: file,
            initialMeal: initialMeal,
            onSave: (result, meal) async {
              try {
                await ref.read(mealServiceProvider).createMeal(
                      mealType: meal,
                      dishName: result.dishName,
                      confidence: result.confidence,
                      caloriesKcal: result.caloriesKcal,
                      proteinG: result.proteinG,
                      carbsG: result.carbsG,
                      fatG: result.fatG,
                      notes: result.notes,
                    );
                // Refresh + fetch latest meals so streak is computed fresh.
                ref.invalidate(todayMealsProvider);
                ref.invalidate(recentMealsProvider);
                final freshMeals = await ref.read(todayMealsProvider.future);
                final streak = computeStreakDays(freshMeals);
                final mealsToday = countMealsToday(freshMeals);
                final message = streakMessage(streak, mealsToday);
                if (!mounted) return;
                Navigator.of(context).pop(); // close confirm screen
                if (!mounted) return;
                await showDialog<void>(
                  context: context,
                  barrierDismissible: false,
                  builder: (_) => CelebrationDialog(
                    streak: streak,
                    mealsToday: mealsToday,
                    message: message,
                    dishName: result.dishName,
                  ),
                );
              } catch (e) {
                if (!mounted) return;
                _showToast('Save failed: $e');
              }
            },
            onCancel: () => Navigator.of(context).pop(),
          ),
        ),
      );
    } catch (e) {
      if (mounted) _showToast('Camera error: $e');
    }
  }

  void _showToast(String text) {
    setState(() => _savedToast = text);
    Future.delayed(const Duration(milliseconds: 2400), () {
      if (mounted) setState(() => _savedToast = null);
    });
  }

  @override
  Widget build(BuildContext context) {
    // Auth-aware redirects:
    //  - signIn → onboarding when a session arrives
    //  - any signed-in screen → signIn when the session is cleared
    ref.listen<AsyncValue<Session?>>(authSessionProvider, (prev, next) {
      next.whenData((session) {
        debugPrint('[ROOT] auth listener fired: session=${session?.user.email}, screen=$_screen');
        if (session != null && _screen == AppScreen.signIn) {
          // Fetch the profile and route based on onboarding state:
          //   onboarding_completed_at != null → home
          //   else → onboarding (resume from saved step if any)
          ref.read(profileServiceProvider).getMe().then((u) {
            debugPrint(
              '[ROOT] /me ok: id=${u.id}, email=${u.email}, '
              'step=${u.onboardingStep}, completed=${u.onboardingCompletedAt}',
            );
            if (!mounted) return;
            if (u.hasFinishedOnboarding) {
              _go(AppScreen.home);
            } else {
              setState(() => _onboardingResumeStep = u.onboardingStep);
              _go(AppScreen.onboarding);
            }
          }).catchError((e) {
            debugPrint('[ROOT] /me failed: $e');
            // Network/API failure on first sign-in → fall back to onboarding
            // so the user can still proceed; we'll retry the upsert later.
            if (mounted) {
              setState(() => _onboardingResumeStep = null);
              _go(AppScreen.onboarding);
            }
          });
        } else if (session == null && _screen != AppScreen.signIn) {
          _go(AppScreen.signIn);
        }
      });
    });

    return Scaffold(
      body: Stack(
        children: [
          Positioned.fill(child: _buildContent()),
          if (_showBottomNav())
            BottomNav(
              active: _activeNavTab(),
              onChange: _onTabChange,
            ),
          // Floating AI mascot button — persistent on every nav-bearing
          // screen so the user can ping VietCalorie from anywhere. The user
          // can drag it; on release it snaps to the nearest screen edge and
          // its position lives in [coachFabPositionProvider] for the rest
          // of the session.
          if (kAiChatEnabled && _showBottomNav())
            Consumer(
              builder: (ctx, ref, _) {
                final pos = ref.watch(coachFabPositionProvider);
                final mq = MediaQuery.of(ctx);
                // Sentinel offset (-1) means the user has not dragged yet;
                // fall back to the original visual default.
                if (pos.offset < 0) {
                  return const Positioned(
                    right: 16,
                    bottom: 96,
                    child: CoachFab(),
                  );
                }
                return switch (pos.edge) {
                  CoachFabEdge.left => Positioned(
                      left: 16,
                      top: pos.offset,
                      child: const CoachFab(),
                    ),
                  CoachFabEdge.right => Positioned(
                      right: 16,
                      top: pos.offset,
                      child: const CoachFab(),
                    ),
                  CoachFabEdge.top => Positioned(
                      top: mq.padding.top + 8,
                      left: pos.offset,
                      child: const CoachFab(),
                    ),
                  CoachFabEdge.bottom => Positioned(
                      bottom: mq.padding.bottom + 96,
                      left: pos.offset,
                      child: const CoachFab(),
                    ),
                };
              },
            ),
          if (_savedToast != null)
            Positioned(
              left: 0,
              right: 0,
              bottom: 100,
              child: Center(
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                  decoration: BoxDecoration(
                    color: AppColors.greenDeep,
                    borderRadius: BorderRadius.circular(999),
                    boxShadow: const [
                      BoxShadow(
                          color: Color(0x4D000000),
                          offset: Offset(0, 10),
                          blurRadius: 30),
                    ],
                  ),
                  child: Text('✓ $_savedToast',
                      style: AppText.body(
                          size: 13,
                          weight: FontWeight.w600,
                          color: Colors.white)),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildContent() {
    if (_isBooting) return const _BootingSplash();
    return switch (_screen) {
      AppScreen.onboarding => OnboardingScreen(
          onFinish: () => _go(AppScreen.home),
          onSignIn: () => _go(AppScreen.signIn),
          initialStep: _onboardingResumeStep,
        ),
      AppScreen.signIn => SignInScreen(
          onClose: () => _go(AppScreen.onboarding),
        ),
      AppScreen.account => AccountScreen(
          onClose: () => _go(AppScreen.home),
        ),
      AppScreen.home => HomeScreen(
          onAdd: _capturePhoto,
          onWater: () => WaterLogSheet.show(context),
          onDiary: () => _go(AppScreen.diary),
          onProfile: () => _go(AppScreen.profile),
        ),
      AppScreen.diary => DiaryScreen(
          onAdd: _capturePhoto,
          onPhoto: () => _go(AppScreen.photoCam),
          onShare: () => _go(AppScreen.shareDay),
        ),
      AppScreen.photoCam => PhotoCaptureScreen(
          onCapture: () => _go(AppScreen.photoScan),
          onClose: () => _go(AppScreen.home),
        ),
      AppScreen.photoScan => PhotoScanningScreen(
          onDone: () => _go(AppScreen.photoResult),
        ),
      AppScreen.photoResult => PhotoResultsScreen(
          onBack: () => _go(AppScreen.photoCam),
          onSave: () {
            _showToast('Logged 563 kcal to dinner');
            _go(AppScreen.home);
          },
          onShare: () => _go(AppScreen.shareMeal),
        ),
      AppScreen.streak => StreakScreen(
          onClose: () => _go(AppScreen.home),
          onShare: () => _go(AppScreen.shareStreak),
        ),
      AppScreen.badges => BadgesScreen(
          onClose: () => _go(AppScreen.profile),
          onOpenBadge: () {},
        ),
      AppScreen.water => WaterScreen(onClose: () => _go(AppScreen.home)),
      AppScreen.stats => StatsScreen(onClose: () => _go(AppScreen.profile)),
      AppScreen.coach => CoachScreen(onClose: () => _go(AppScreen.home)),
      AppScreen.profile => ProfileScreen(
          onOpenStats: () => _go(AppScreen.stats),
          onOpenBadges: () => _go(AppScreen.badges),
          onOpenSettings: () => _go(AppScreen.account),
          onOpenPlan: () => _go(AppScreen.planEdit),
        ),
      AppScreen.planEdit => PlanEditScreen(
          onClose: () => _go(AppScreen.profile),
        ),
      AppScreen.shareStreak => ShareScreen(
          kind: ShareKind.streak,
          onClose: () => _go(AppScreen.streak),
        ),
      AppScreen.shareDay => ShareScreen(
          kind: ShareKind.day,
          onClose: () => _go(AppScreen.home),
        ),
      AppScreen.shareMeal => ShareScreen(
          kind: ShareKind.meal,
          onClose: () => _go(AppScreen.photoResult),
        ),
    };
  }

  bool _showBottomNav() {
    if (_isBooting) return false;
    return {
      AppScreen.home,
      AppScreen.diary,
      AppScreen.coach,
      AppScreen.profile,
    }.contains(_screen);
  }

  NavTab _activeNavTab() {
    return switch (_screen) {
      AppScreen.diary => NavTab.diary,
      AppScreen.coach => NavTab.coach,
      AppScreen.profile => NavTab.profile,
      _ => NavTab.home,
    };
  }

  void _onTabChange(NavTab tab) {
    if (tab == NavTab.add) {
      _capturePhoto();
      return;
    }
    _go(switch (tab) {
      NavTab.home => AppScreen.home,
      NavTab.diary => AppScreen.diary,
      NavTab.coach => AppScreen.coach,
      NavTab.profile => AppScreen.profile,
      _ => AppScreen.home,
    });
  }
}

/// Branded splash shown while we resolve who the user is and where to route
/// them. The gradient + tile match the onboarding welcome step so the boot
/// transition into either onboarding or home feels like one continuous flow.
class _BootingSplash extends StatefulWidget {
  const _BootingSplash();

  @override
  State<_BootingSplash> createState() => _BootingSplashState();
}

class _BootingSplashState extends State<_BootingSplash>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFFFF8EA), AppColors.bg],
          stops: [0, 0.6],
        ),
      ),
      child: SafeArea(
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AnimatedBuilder(
                animation: _pulse,
                builder: (_, __) => Transform.scale(
                  scale: 1 + 0.04 * _pulse.value,
                  child: Container(
                    width: 96,
                    height: 96,
                    decoration: BoxDecoration(
                      color: AppColors.green,
                      borderRadius: BorderRadius.circular(30),
                      boxShadow: const [
                        BoxShadow(
                            color: Color(0x33000000),
                            blurRadius: 28,
                            offset: Offset(0, 14)),
                      ],
                    ),
                    alignment: Alignment.center,
                    child: const Text('🥑', style: TextStyle(fontSize: 50)),
                  ),
                ),
              ),
              const SizedBox(height: 26),
              Text(appName,
                  style: AppText.display(
                      size: 30,
                      weight: FontWeight.w700,
                      letterSpacing: -0.6,
                      color: AppColors.greenDeep)),
              const SizedBox(height: 6),
              Text('warming up the kitchen…',
                  style: AppText.body(
                      size: 14, color: AppColors.ink3, height: 1.4)),
            ],
          ),
        ),
      ),
    );
  }
}
