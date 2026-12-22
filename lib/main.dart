import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';
import 'package:workmanager/workmanager.dart';
import 'core/theme/app_theme.dart';
import 'presentation/navigation/main_shell.dart';
import 'presentation/providers/app_providers.dart';
import 'presentation/screens/setup/setup_wizard_screen.dart';
import 'services/notification_service.dart';
import 'services/sync_worker.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await NotificationService().init();
  await Workmanager().initialize(callbackDispatcher, isInDebugMode: false);
  await Workmanager().registerPeriodicTask(
    'dairy_sync_periodic',
    syncTaskName,
    frequency: const Duration(hours: 6),
    constraints: Constraints(networkType: NetworkType.connected),
  );
  runApp(const ProviderScope(child: DairyManagerApp()));
}

class DairyManagerApp extends ConsumerWidget {
  const DairyManagerApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settingsAsync = ref.watch(appSettingsStreamProvider);
    final langCode = settingsAsync.value?.languageCode ?? 'en';
    final setupDone = settingsAsync.value?.setupCompleted ?? false;

    return MaterialApp(
      title: 'DairyManager',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      locale: Locale(langCode),
      supportedLocales: const [Locale('en'), Locale('mr')],
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      home: settingsAsync.isLoading
          ? const Scaffold(body: Center(child: CircularProgressIndicator()))
          : (setupDone ? const MainShell() : const SetupWizardScreen()),
    );
  }
}