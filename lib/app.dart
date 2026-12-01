import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'core/theme/app_colors.dart';
import 'core/theme/app_theme.dart';
import 'core/i18n/strings.dart';
import 'core/db/db_providers.dart';
import 'core/navigation/home_shell.dart';
import 'features/onboarding/application/onboarding_providers.dart';
import 'features/onboarding/presentation/onboarding_screen.dart';

class App extends ConsumerWidget {
  const App({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final db = ref.watch(databaseProvider);
    final mode = ref.watch(themeModeProvider);
    final amharic = ref.watch(localeAmharicProvider);
    // Keep the static palette in sync with the active mode before building.
    AppColors.brightness =
        mode == ThemeMode.dark ? Brightness.dark : Brightness.light;
    // Mirror the locale flag so tr() resolves for the whole tree this build.
    L10n.amharic = amharic;

    return MaterialApp(
      title: 'yeneSuq',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: mode,
      locale: amharic ? const Locale('am') : const Locale('en'),
      supportedLocales: const [Locale('en'), Locale('am')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      home: db.when(
        data: (_) {
          final onboarded = ref.watch(onboardedProvider);
          return onboarded.when(
            data: (done) => done ? const HomeShell() : const OnboardingScreen(),
            loading: () => const _SplashScreen(),
            error: (e, _) => _ErrorScreen(message: '$e'),
          );
        },
        loading: () => const _SplashScreen(),
        error: (e, _) => _ErrorScreen(message: '$e'),
      ),
    );
  }
}

class _SplashScreen extends StatelessWidget {
  const _SplashScreen();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.light.scaffoldBackgroundColor,
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            SvgPicture.asset(
              'assets/judiah_logo.svg',
              width: 220,
              semanticsLabel: 'yeneSuq',
            ),
            const SizedBox(height: 32),
            const CircularProgressIndicator(),
          ],
        ),
      ),
    );
  }
}

class _ErrorScreen extends StatelessWidget {
  final String message;

  const _ErrorScreen({required this.message});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.error_outline,
                size: 80,
                color: Colors.red.shade300,
              ),
              const SizedBox(height: 24),
              Text(
                'Error Loading Database',
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              const SizedBox(height: 12),
              Text(
                message,
                style: Theme.of(context).textTheme.bodyMedium,
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
