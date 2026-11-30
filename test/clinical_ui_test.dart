import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/testing.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'package:safediary_clinical/app/clinical_controller.dart';
import 'package:safediary_clinical/main.dart';
import 'package:safediary_clinical/patients/presentation/views/chat_screen.dart';
import 'package:safediary_clinical/shared/infrastructure/network/api_client.dart';
import 'package:safediary_clinical/shared/infrastructure/repositories/professional_access_repository.dart';
import 'package:safediary_clinical/shared/presentation/theme.dart';

import 'fixtures.dart';

void main() {
  setUpAll(() => initializeDateFormatting('es_PE'));
  testWidgets(
    'professional destinations fit a small phone and show real data states',
    (tester) async {
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final c = fixtureController();
      await tester.pumpWidget(SafeDiaryClinicalApp(controller: c));
      await tester.pumpAndSettle();
      expect(find.text('Tu agenda, en calma'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.tap(find.text('Pacientes').last);
      await tester.pumpAndSettle();
      expect(find.text('Pacientes y solicitudes'), findsOneWidget);
      expect(find.text('Paciente #20'), findsWidgets);
      expect(tester.takeException(), isNull);
      await tester.tap(find.text('Pagos').last);
      await tester.pumpAndSettle();
      expect(find.text('Por configurar'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.tap(find.byKey(const Key('open-profile')));
      await tester.pumpAndSettle();
      expect(find.text('Ana de prueba'), findsWidgets);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
      c.dispose();
    },
  );
  testWidgets('login and registration remain scrollable at larger text size', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 720);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 1.3;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final c = fixtureController(signedIn: false);
    await tester.pumpWidget(SafeDiaryClinicalApp(controller: c));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('auth-email')), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.ensureVisible(find.text('Crear cuenta'));
    await tester.tap(find.text('Crear cuenta'));
    await tester.pumpAndSettle();
    expect(find.text('Confirmar contraseña'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
    c.dispose();
  });
  testWidgets(
    'proposal action stays docked above the composer with and without keyboard',
    (tester) async {
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final c = fixtureController(booked: false);
      await tester.pumpWidget(
        MaterialApp(
          theme: clinicalTheme(),
          home: ChatScreen(controller: c, request: c.patients.contacts.single),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Me gustaría coordinar una cita.'), findsOneWidget);
      final propose = find.byKey(const Key('chat-propose'));
      final message = find.byKey(const Key('chat-message'));
      expect(propose.hitTestable(), findsOneWidget);
      final initialAction = tester.getRect(propose);
      final initialField = tester.getRect(message);
      expect(initialField.top - initialAction.bottom, inInclusiveRange(12, 24));
      await tester.drag(find.byType(ListView), const Offset(0, -200));
      await tester.pumpAndSettle();
      expect(tester.getRect(propose), initialAction);
      await tester.enterText(
        find.byKey(const Key('chat-message')),
        'Disponibilidad por la mañana',
      );
      await tester.pump();
      tester.view.viewInsets = const FakeViewPadding(bottom: 300);
      addTearDown(tester.view.resetViewInsets);
      await tester.pumpAndSettle();
      final field = tester.getRect(find.byKey(const Key('chat-message')));
      expect(field.bottom, lessThanOrEqualTo(500));
      expect(propose.hitTestable(), findsOneWidget);
      expect(
        field.top - tester.getRect(propose).bottom,
        inInclusiveRange(12, 24),
      );
      expect(tester.takeException(), isNull);
      expect(find.text('Disponibilidad por la mañana'), findsOneWidget);
      expect(find.text('Actualizar conversación'), findsNothing);
      await tester.pumpWidget(const SizedBox());
      c.dispose();
    },
  );

  testWidgets(
    'prominent agenda availability CTA opens editor with quick presets',
    (tester) async {
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final c = fixtureController();
      await tester.pumpWidget(SafeDiaryClinicalApp(controller: c));
      await tester.pumpAndSettle();

      final cta = find.byKey(const Key('agenda-availability-cta'));
      await tester.ensureVisible(cta);
      expect(cta, findsOneWidget);
      await tester.tap(cta);
      await tester.pumpAndSettle();

      expect(find.text('Disponibilidad semanal'), findsOneWidget);
      expect(find.byKey(const Key('availability-day-0')), findsOneWidget);
      await tester.tap(find.byKey(const Key('preset-lv-morning')));
      await tester.pumpAndSettle();

      expect(find.text('5 franjas · 5 d'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
      c.dispose();
    },
  );

  testWidgets(
    'psychologist onboarding guides Steps 1-4 and opens credential info sheet',
    (tester) async {
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      var created = false;
      final api = ApiClient(
        baseUrl: 'http://localhost:8080',
        client: MockClient((r) async {
          if (r.url.path == '/api/v1/clinicians' && r.method == 'POST') {
            created = true;
            return jsonResponse(profileJson, 201);
          }
          if (r.url.path == '/api/v1/clinicians/me') {
            return created
                ? jsonResponse(profileJson)
                : jsonResponse({'code': 'NOT_FOUND'}, 404);
          }
          return fixtureResponse(r);
        }),
      );
      final c = ClinicalController(
        repository: ProfessionalAccessRepository(api),
        sessions: MemorySessions(),
      );
      c.restoring = false;
      c.user = fixtureSession();
      c.scope.bind(c.user!.accountId);
      api.token = c.user!.token;
      c.profileMissing = true;

      await tester.pumpWidget(SafeDiaryClinicalApp(controller: c));
      await tester.pumpAndSettle();

      expect(find.text('Paso 1 de 4'), findsOneWidget);
      expect(find.text('Presenta tu práctica'), findsOneWidget);

      await tester.enterText(
        find.byKey(const Key('onboarding-name')),
        'Dra. Ana de prueba',
      );
      await tester.enterText(
        find.byKey(const Key('onboarding-title')),
        'Psicóloga Clínica',
      );
      await tester.enterText(
        find.byKey(const Key('onboarding-bio')),
        'Acompañamiento basado en evidencia.',
      );
      await tester.drag(find.byType(ListView), const Offset(0, -260));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Ansiedad'));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('onboarding-save-profile')));
      await tester.pumpAndSettle();

      expect(find.text('Paso 2 de 4'), findsOneWidget);
      expect(find.text('Valida tus credenciales'), findsOneWidget);

      await tester.tap(find.byKey(const Key('onboarding-info-document')));
      await tester.pumpAndSettle();

      expect(find.text('¿Cómo completar cada campo?'), findsOneWidget);
      expect(
        find.text('private://credenciales/cpsp-41892.pdf'),
        findsWidgets,
      );
      expect(find.text('C.Ps.P. 41892'), findsOneWidget);
      expect(find.text('Entendido'), findsOneWidget);

      await tester.tap(find.text('Entendido'));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('onboarding-skip-verification')));
      await tester.pumpAndSettle();
      expect(find.text('Paso 3 de 4'), findsOneWidget);

      await tester.tap(find.byKey(const Key('onboarding-skip-availability')));
      await tester.pumpAndSettle();
      expect(find.text('Paso 4 de 4'), findsOneWidget);

      await tester.tap(find.byKey(const Key('onboarding-finish')));
      await tester.pumpAndSettle();
      expect(find.text('Tu agenda, en calma'), findsOneWidget);
      expect(tester.takeException(), isNull);

      await tester.pumpWidget(const SizedBox());
      c.dispose();
    },
  );

  testWidgets(
    'onboarding keeps entered state across background timers and silent refresh',
    (tester) async {
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      var refreshCalls = 0;
      final api = ApiClient(
        baseUrl: 'http://localhost:8080',
        client: MockClient((r) async {
          if (r.url.path == '/api/v1/clinicians/me') {
            refreshCalls++;
            return jsonResponse({'code': 'NOT_FOUND'}, 404);
          }
          return fixtureResponse(r);
        }),
      );
      final c = ClinicalController(
        repository: ProfessionalAccessRepository(api),
        sessions: MemorySessions(),
      );
      c.restoring = false;
      c.user = fixtureSession();
      c.scope.bind(c.user!.accountId);
      api.token = c.user!.token;
      c.profileMissing = true;

      await tester.pumpWidget(SafeDiaryClinicalApp(controller: c));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(const Key('onboarding-name')),
        'Dra. Valeria Persistente',
      );
      await tester.pump();

      // Advance past multiple 15s polling windows and force an explicit silent refresh.
      await tester.pump(const Duration(seconds: 16));
      await tester.pump(const Duration(seconds: 16));
      await c.refresh(silent: true);
      await tester.pumpAndSettle();

      expect(refreshCalls, 1);
      expect(find.text('Paso 1 de 4'), findsOneWidget);
      expect(find.text('Dra. Valeria Persistente'), findsOneWidget);
      expect(tester.takeException(), isNull);

      await tester.pumpWidget(const SizedBox());
      c.dispose();
    },
  );

  testWidgets(
    'psychologist opens authorized AI profile and shared diary notes from patients tab',
    (tester) async {
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final c = fixtureController();
      await tester.pumpWidget(SafeDiaryClinicalApp(controller: c));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Pacientes').last);
      await tester.pumpAndSettle();

      final ctxBtn = find.byKey(const Key('patient-context-20'));
      await tester.drag(find.byType(ListView).last, const Offset(0, -260));
      await tester.pumpAndSettle();
      await tester.ensureVisible(ctxBtn);
      await tester.tap(ctxBtn);
      await tester.pumpAndSettle();

      expect(find.text('Contexto · Paciente #20'), findsOneWidget);
      expect(find.text('Perfil vivo observado por Diarito'), findsOneWidget);
      expect(
        find.text('Paciente constante que tiende a sobreexigirse antes de entregas.'),
        findsOneWidget,
      );

      await tester.tap(find.text('Notas del diario'));
      await tester.pumpAndSettle();
      expect(find.text('Caminata nocturna'), findsOneWidget);
      expect(tester.takeException(), isNull);

      await tester.pumpWidget(const SizedBox());
      c.dispose();
    },
  );
}
