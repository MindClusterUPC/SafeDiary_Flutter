import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'package:safediary_clinical/main.dart';
import 'package:safediary_clinical/patients/presentation/views/chat_screen.dart';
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
}
