import 'dart:io' show Platform;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:provider/provider.dart';
import 'package:window_manager/window_manager.dart';
import 'blocs/blocs.dart';
import 'l10n/app_localizations.dart';
import 'providers/providers.dart';
import 'screens/dashboard_screen.dart';
import 'screens/first_run_screen.dart';
import 'screens/login_screen.dart';
import 'config/api_config.dart';
import 'utils/glass_prefs.dart';
import 'widgets/ds/glass_text_field.dart';
import 'utils/keyboard_dismissal.dart';
import 'utils/osk_log.dart';
import 'package:windows_osk_guard/windows_osk_guard.dart';
import 'theme/app_theme.dart';

void main() async {
  // Ensure Flutter bindings are initialized
  WidgetsFlutterBinding.ensureInitialized();

  // Dev builds keep the keyboard guard's log where it can be read back. The
  // till has no console, and the machine that misbehaves is the one nobody can
  // attach a debugger to.
  enableOskFileLog(version: '1.2.9');

  // The saved development address, before any service asks for one.
  await ApiConfig.load();

  // Как касса выглядит на этом устройстве: размывать ли фон под стеклом и
  // раскрыта ли шторка разделов. До первого кадра, чтобы касса не
  // открывалась в одном виде и не перещёлкивалась в другой.
  await GlassPrefs.instance.load();

  // The till sits in a landscape cradle; never let the UI turn upright.
  await SystemChrome.setPreferredOrientations(const [
    DeviceOrientation.landscapeLeft,
    DeviceOrientation.landscapeRight,
  ]);

  // Hide status bar and navigation bar (mobile devices)
  SystemChrome.setEnabledSystemUIMode(
    SystemUiMode.immersiveSticky,
    overlays: [],
  );

  // An ordinary window on the desktop: it minimises, it closes, and it has a
  // button on the taskbar like anything else.
  //
  // It used to be locked down as a kiosk — hidden from the taskbar, close
  // and minimise refused, and a listener that un-minimised it the instant
  // Windows minimised it. The intent was that staff could not leave the till
  // app. What it produced was a window with no way out of it at all short of
  // Task Manager, that could not be put aside to do anything else on the
  // machine, and that the person using it could not find again once another
  // window covered it, because it was not on the taskbar to click.
  final isDesktop = Platform.isWindows || Platform.isMacOS || Platform.isLinux;
  if (isDesktop) {
    await windowManager.ensureInitialized();
    final windowOptions = WindowOptions(
      size: const Size(1138, 710),
      // На кассе минимум ставится позже, по развёрнутому окну (см. ниже):
      // 1138x710 в логических точках при масштабе 125–150% шире самого
      // экрана кассы, и Windows, пересчитывая окно под выехавшую клавиатуру,
      // растягивала его до этого минимума — правый край уходил за экран.
      minimumSize: Platform.isWindows ? null : const Size(1138, 710),
      center: true,
      // На Windows фон окна не трогаем. Прозрачный включал у рамки режим
      // прозрачного градиента: окно складывалось с рабочим столом на каждом
      // кадре, а на старой видеокарте это ещё и мусор по краям (19 дек 2026).
      backgroundColor: Platform.isWindows ? null : Colors.transparent,
      titleBarStyle: TitleBarStyle.normal,
      // What the taskbar button and the title bar say. It used to say
      // "Manager", which matches neither the installer, the Start menu entry
      // nor the name on the exe — three names for one program is three
      // things to fail to find.
      title: 'Zakazet Cashier',
    );
    await windowManager.waitUntilReadyToShow(windowOptions, () async {
      await windowManager.show();
      await windowManager.focus();
      // Развёрнутым — и только на кассе.
      //
      // Восстановленное окно Windows двигает сама, когда под пальцем
      // открывается сенсорная клавиатура и ей кажется, что та закрыла
      // курсор. Flutter привязывает редактируемый TSF-документ ко всему
      // окну (та же flutter#99050, из-за которой клавиатура лезла от
      // каждого касания), так что «курсор» для Windows — всё окно целиком,
      // и оно уезжало за край экрана вместе с шапкой.
      //
      // Развёрнутое окно система так не двигает: сдвигать его некуда.
      // Кассир ничего не теряет — свернуть и растащить окно мышью
      // по-прежнему можно. На маке и линуксе не трогаем: там это машина
      // разработчика, а не касса.
      if (Platform.isWindows) await _maximizeAndHold();
    });
  }

  runApp(const TapConsoleApp());
}

/// Разворачивает окно кассы и держит его ровно в размер экрана.
///
/// Когда выезжает сенсорная клавиатура, Windows пересчитывает развёрнутое
/// окно под оставшуюся рабочую область. Окно не может стать меньше своего
/// минимума, поэтому раньше, с минимумом 1138x710 при масштабе экрана
/// 125–150%, оно становилось шире экрана и правая часть обрезалась.
///
/// Здесь минимум = размер развёрнутого окна на этом экране. Шире экрана он
/// не бывает, а меньше окно не сожмётся: клавиатура просто ложится поверх
/// нижней части, раскладка кассы не прыгает.
Future<void> _maximizeAndHold() async {
  await windowManager.maximize();
  // maximize() возвращается раньше, чем Windows применит размер.
  for (var i = 0; i < 40 && !await windowManager.isMaximized(); i++) {
    await Future<void>.delayed(const Duration(milliseconds: 50));
  }
  await Future<void>.delayed(const Duration(milliseconds: 100));
  final fitted = await windowManager.getSize();
  if (fitted.width > 0 && fitted.height > 0) {
    await windowManager.setMinimumSize(fitted);
  }
}

class TapConsoleApp extends StatelessWidget {
  const TapConsoleApp({super.key});

  @override
  Widget build(BuildContext context) {
    // Everything below is keyed by the server it talks to. Point the console
    // at a different address and the whole tree is rebuilt: providers and
    // blocs are disposed and made again, so nothing is left holding rows
    // fetched from the machine we are no longer talking to. It is the restart
    // that used to be done by hand, without killing the process.
    return ValueListenableBuilder<String>(
      valueListenable: ApiConfig.changes,
      builder: (context, baseUrl, _) =>
          KeyedSubtree(key: ValueKey(baseUrl), child: _AppTree()),
    );
  }
}

class _AppTree extends StatelessWidget {
  /// One observer for the life of the app: the tree above rebuilds whenever
  /// the box is pointed at another server, and a fresh observer on every
  /// rebuild would detach and reattach for nothing.
  static final DismissKeyboardOnPop _keyboardGuard = DismissKeyboardOnPop();

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: LanguageProvider.instance),
        ChangeNotifierProvider(create: (_) => OrderProvider()),
        ChangeNotifierProvider(create: (_) => ReservationProvider()),
        ChangeNotifierProvider(create: (_) => ReportProvider()),
        ChangeNotifierProvider(create: (_) => AuthProvider()),
        ChangeNotifierProvider(create: (_) => SetupProvider()),
      ],
      child: MultiBlocProvider(
        providers: [
          BlocProvider(create: (_) => CartBloc()),
          BlocProvider(create: (_) => MenuBloc()),
          BlocProvider(create: (_) => OrderBloc()),
          BlocProvider(create: (_) => MenuControlBloc()),
          BlocProvider(create: (_) => TablesControlBloc()),
          BlocProvider(create: (_) => StaffControlBloc()),
          BlocProvider(create: (_) => CouriersBloc()),
          BlocProvider(create: (_) => ShiftBloc()),
        ],
        child: Consumer<LanguageProvider>(
          builder: (context, langProvider, _) => MaterialApp(
            title: 'Zakazet Cashier',
            debugShowCheckedModeBanner: false,
            theme: AppTheme.light,
            // Касса на Windows живёт с мышью, а Flutter по умолчанию даёт
            // мыши только колесо: список не схватить и не потянуть. Отсюда и
            // «нельзя подтянуть вниз, чтобы обновилось» (Расул, 21 дек 2026) —
            // потянуть было нечем. На планшете ничего не меняется.
            scrollBehavior: const _DragWithMouse(),
            locale: langProvider.flutterLocale,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            localeResolutionCallback: (locale, supportedLocales) {
              if (locale == null) return supportedLocales.first;
              for (final supported in supportedLocales) {
                if (supported.languageCode == locale.languageCode) {
                  return supported;
                }
              }
              return supportedLocales.first;
            },
            // The guard decides, per tap, whether the Windows touch keyboard
            // belongs on screen; off Windows it only drops focus on a tap that
            // missed every text field.
            //
            // Its own KeyboardSuppressingNavigatorObserver is deliberately not
            // wired: it sets a lock on every page transition, and while that
            // lock is held the guard wraps the app in an absorbing
            // AbsorbPointer — half a second of a till that ignores being
            // touched, including the half second after it opens. It also skips
            // dialogs and drawers, which is most of this console's navigation.
            // DismissKeyboardOnPop below covers those properly.
            //
            // GlassScope раздаёт вниз, размывать ли фон под стеклом: все
            // стеклянные поверхности перестраиваются, когда выключатель в
            // настройках щёлкнули.
            //
            // GlassKeyboardAvoider — одна на всю кассу: пока показана своя
            // клавиатура, экраны, диалоги и шторки видят её высоту в
            // `MediaQuery.viewInsets.bottom` и уступают ей место так же, как
            // уступали бы системной. Такие же обёртки ниже по дереву второй
            // раз ничего не сдвигают.
            builder: (context, child) => GlassScope(
              child: GlobalTouchKeyboardGuard(
                key: GlobalTouchKeyboardGuard.globalKey,
                child: GlassKeyboardAvoider(
                  child: child ?? const SizedBox.shrink(),
                ),
              ),
            ),
            navigatorObservers: [_AppTree._keyboardGuard],
            home: const PopScope(canPop: false, child: _AuthGate()),
          ),
        ),
      ),
    );
  }
}

class _AuthGate extends StatefulWidget {
  const _AuthGate();

  @override
  State<_AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<_AuthGate> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _initializeAuth());
  }

  Future<void> _initializeAuth() async {
    // Whether this box belongs to a branch at all comes first: a box out of
    // the carton has no staff to authenticate, so asking it to restore a
    // session would only ever fail.
    await context.read<SetupProvider>().check();
    if (!mounted) return;
    final authProvider = context.read<AuthProvider>();
    await authProvider.initialize();
    // Data loading happens once in DashboardScreen after auth succeeds.
  }

  @override
  Widget build(BuildContext context) {
    final setup = context.watch<SetupProvider>();
    final authProvider = context.watch<AuthProvider>();

    if (setup.stage == SetupStage.checking) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    // An unbound box shows the setup screen ahead of the login, and keeps
    // showing it until the owner has finished — signing in is not possible
    // before there is a branch to sign in to.
    //
    // Deliberately not waiting on the auth check: a box with no branch has no
    // staff either, so restoring a session can only fail, and making the setup
    // screen wait for that failure left the tablet on a spinner.
    if (setup.stage != SetupStage.ready) {
      return const FirstRunScreen();
    }

    if (!authProvider.isInitialized) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    if (!authProvider.isAuthenticated) {
      return const LoginScreen();
    }

    return const DashboardScreen();
  }
}

/// Прокрутка перетаскиванием и для мыши — ради Windows, где пальца нет, а
/// обновление списков висит на жесте «потянуть вниз».
class _DragWithMouse extends MaterialScrollBehavior {
  const _DragWithMouse();

  @override
  Set<PointerDeviceKind> get dragDevices => const {
    PointerDeviceKind.touch,
    PointerDeviceKind.stylus,
    PointerDeviceKind.mouse,
    PointerDeviceKind.trackpad,
    PointerDeviceKind.invertedStylus,
  };
}
