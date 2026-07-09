import 'dart:io' show Platform;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:provider/provider.dart';
import 'package:window_manager/window_manager.dart';
import 'blocs/blocs.dart';
import 'l10n/app_localizations.dart';
import 'providers/providers.dart';
import 'screens/dashboard_screen.dart';
import 'utils/style.dart';

void main() async {
  // Ensure Flutter bindings are initialized
  WidgetsFlutterBinding.ensureInitialized();

  // Hide status bar and navigation bar (mobile devices)
  SystemChrome.setEnabledSystemUIMode(
    SystemUiMode.immersiveSticky,
    overlays: [],
  );

  // Initialize window manager (desktop only - Windows, macOS, Linux)
  // Kiosk mode: prevent minimize and close so users cannot leave the app
  final isDesktop = Platform.isWindows || Platform.isMacOS || Platform.isLinux;
  if (isDesktop) {
    await windowManager.ensureInitialized();
    const windowOptions = WindowOptions(
      size: Size(1138, 710),
      minimumSize: Size(1138, 710),
      center: true,
      backgroundColor: Colors.transparent,
      skipTaskbar: true,
      titleBarStyle: TitleBarStyle.normal,
      title: 'Bistro Manager',
    );
    await windowManager.waitUntilReadyToShow(windowOptions, () async {
      await windowManager.show();
      await windowManager.focus();
      // Prevent minimizing and closing (kiosk mode)
      await windowManager.setMinimizable(false);
      await windowManager.setPreventClose(true);
    });
    // If window gets minimized (e.g. by shortcut), restore it immediately
    windowManager.addListener(_KioskWindowListener());
  }

  runApp(const BayTownAdminApp());
}

/// Listener that restores the window if it gets minimized (kiosk mode).
class _KioskWindowListener with WindowListener {
  @override
  void onWindowMinimize() {
    windowManager.restore();
  }
}

class BayTownAdminApp extends StatelessWidget {
  const BayTownAdminApp({super.key});

  @override
  Widget build(BuildContext context) {
    
    return MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: LanguageProvider.instance),
        ChangeNotifierProvider(create: (_) => OrderProvider()),
        ChangeNotifierProvider(create: (_) => SelectedPrinterProvider()),
        ChangeNotifierProvider(create: (_) => AppModeProvider()),
      ],
      child: MultiBlocProvider(
        providers: [
          BlocProvider(create: (_) => CartBloc()),
          BlocProvider(create: (_) => MenuBloc()),
          BlocProvider(create: (_) => OrderBloc()),
          BlocProvider(create: (_) => MenuControlBloc()),
        ],
        child: Consumer<LanguageProvider>(
          builder: (context, langProvider, _) => MaterialApp(
            title: 'BayTown Admin',
            debugShowCheckedModeBanner: false,
            theme: _buildLightTheme(),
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
            home: const PopScope(canPop: false, child: DashboardScreen()),
          ),
        ),
      ),
    );
  }

  ThemeData _buildLightTheme() {
    // Light theme with orange primary color
    const primaryOrange = Color(0xFFFFBF38); // #FFBF38
    const lightBackground = Color(0xFFF2F2F2); // Light gray background
    const cardBackground = Colors.white; // White cards
    const textPrimary = Color(0xFF212121); // Dark text
    const textSecondary = Color(0xFF757575); // Gray text
    const surfaceVariant = Color(0xFFF0F0F0); // Light surface variant

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      fontFamily: 'InterDisplay',

      // Color scheme
      colorScheme: const ColorScheme.light(
        primary: primaryOrange,
        secondary: Color(0xFFFF6B35), // Darker orange for secondary
        surface: cardBackground,
        background: lightBackground,
        error: Color(0xFFD32F2F),
        onPrimary: Colors.white,
        onSecondary: Colors.white,
        onSurface: textPrimary,
        onBackground: textPrimary,
        surfaceVariant: surfaceVariant,
      ),

      // Scaffold background
      scaffoldBackgroundColor: lightBackground,

      // AppBar theme
      appBarTheme: const AppBarTheme(
        backgroundColor: cardBackground,
        foregroundColor: textPrimary,
        elevation: 0,
        centerTitle: false,
        surfaceTintColor: Colors.transparent,
      ),

      // Card theme
      cardTheme: CardThemeData(
        color: cardBackground,
        elevation: 2,
        shadowColor: Colors.black.withOpacity(0.1),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),

      // Button themes
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: primaryOrange,
          foregroundColor: Colors.white,
          elevation: 2,
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
        ),
      ),

      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: primaryOrange,
          textStyle: const TextStyle(fontWeight: FontWeight.w600),
        ),
      ),

      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: primaryOrange,
          side: const BorderSide(color: primaryOrange, width: 2),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),

      // Input decoration theme
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: surfaceVariant,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.grey.shade300),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.grey.shade300),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: primaryOrange, width: 2),
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 16,
        ),
      ),

      // Icon theme
      iconTheme: IconThemeData(color: textSecondary, size: 24),

      // Text theme — Bistro-Tablet (Inter Display)
      textTheme: TextTheme(
        displayLarge: AppStyle.h1Bold.copyWith(color: textPrimary),
        displayMedium: AppStyle.h2Bold.copyWith(color: textPrimary),
        displaySmall: AppStyle.h3Bold.copyWith(color: textPrimary),
        headlineLarge: AppStyle.h3Semibold.copyWith(color: textPrimary),
        headlineMedium: AppStyle.h4Semibold.copyWith(color: textPrimary),
        headlineSmall: AppStyle.h5Semibold.copyWith(color: textPrimary),
        titleLarge: AppStyle.h5Semibold.copyWith(color: textPrimary),
        titleMedium: AppStyle.b1Medium.copyWith(color: textPrimary),
        titleSmall: AppStyle.b2Medium.copyWith(color: textPrimary),
        bodyLarge: AppStyle.b1Regular.copyWith(color: textPrimary),
        bodyMedium: AppStyle.b2Regular.copyWith(color: textPrimary),
        bodySmall: AppStyle.b3Regular.copyWith(color: textSecondary),
        labelLarge: AppStyle.b2Medium.copyWith(color: textPrimary),
      ),

      // Divider theme
      dividerTheme: DividerThemeData(
        color: Colors.grey.shade300,
        thickness: 1,
        space: 1,
      ),

      // Chip theme
      chipTheme: ChipThemeData(
        backgroundColor: surfaceVariant,
        selectedColor: primaryOrange,
        labelStyle: const TextStyle(color: textPrimary),
        secondaryLabelStyle: const TextStyle(color: Colors.white),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
    );
  }
}
