import 'package:flutter/material.dart';

import 'data/local_json_store.dart';
import 'state/expense_controller.dart';
import 'theme/app_theme.dart';
import 'widgets/responsive_shell.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  final controller = ExpenseController(
    storage: FileJsonStorageAdapter(),
  );
  controller.initialize();
  runApp(SmarTrackApp(controller: controller));
}

class SmarTrackApp extends StatelessWidget {
  const SmarTrackApp({
    super.key,
    required this.controller,
  });

  final ExpenseController controller;

  @override
  Widget build(BuildContext context) {
    return ExpenseScope(
      controller: controller,
      child: ListenableBuilder(
        listenable: controller,
        builder: (context, _) {
          return MaterialApp(
            title: 'smarTrack',
            debugShowCheckedModeBanner: false,
            theme: AppTheme.light(),
            darkTheme: AppTheme.dark(),
            themeMode: controller.settings.themeMode.themeMode,
            home: controller.isLoading
                ? const SplashView()
                : const ResponsiveShell(),
          );
        },
      ),
    );
  }
}

class SplashView extends StatelessWidget {
  const SplashView({super.key});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textSecondary = AppColors.textSecondary(context);

    return Scaffold(
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 68,
              height: 68,
              decoration: BoxDecoration(
                color: scheme.primary,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Icon(
                Icons.account_balance_wallet_rounded,
                size: 34,
                color: scheme.onPrimary,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'smarTrack',
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: 6),
            Text(
              'Loading local JSON storage…',
              style: TextStyle(
                fontSize: 13.5,
                color: textSecondary,
              ),
            ),
            const SizedBox(height: 20),
            const SizedBox(
              width: 24,
              height: 24,
              child: CircularProgressIndicator(strokeWidth: 2.5),
            ),
          ],
        ),
      ),
    );
  }
}
