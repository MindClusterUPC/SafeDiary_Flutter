import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'application/clinical_controller.dart';
import 'core/api_client.dart';
import 'data/clinical_repository.dart';
import 'data/session_store.dart';
import 'presentation/screens/auth_screen.dart';
import 'presentation/screens/clinical_shell.dart';
import 'presentation/theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('es_PE');
  final controller = ClinicalController(
    repository: ClinicalRepository(
      ApiClient(baseUrl: ApiClient.defaultBaseUrl),
    ),
    sessions: SecureSessionStore(),
  );
  runApp(SafeDiaryClinicalApp(controller: controller));
  await controller.restore();
}

class SafeDiaryClinicalApp extends StatelessWidget {
  const SafeDiaryClinicalApp({super.key, required this.controller});
  final ClinicalController controller;
  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: controller,
    builder: (context, _) => MaterialApp(
      key: ValueKey(controller.sessionRevision),
      debugShowCheckedModeBanner: false,
      title: 'SafeDiary Clinical',
      theme: clinicalTheme(),
      locale: const Locale('es', 'PE'),
      supportedLocales: const [Locale('es', 'PE')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true),
        child: child!,
      ),
      home: controller.restoring
          ? const Scaffold(body: Center(child: CircularProgressIndicator()))
          : controller.user == null
          ? AuthScreen(controller: controller)
          : ClinicalShell(controller: controller),
    ),
  );
}
