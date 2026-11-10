import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:safediary_clinical/patients/presentation/views/chat_screen.dart';
import 'package:safediary_clinical/shared/domain/services/agenda_time.dart';
import 'package:safediary_clinical/main.dart' as app;

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  binding.framePolicy = LiveTestWidgetsFlutterBindingFramePolicy.fullyLive;
  testWidgets('professional app authenticates and reads the shared backend', (
    tester,
  ) async {
    const email = String.fromEnvironment('TEST_EMAIL');
    const password = String.fromEnvironment('TEST_PASSWORD');
    if (email.isEmpty || password.isEmpty) {
      fail('Provide TEST_EMAIL and TEST_PASSWORD for a local test account.');
    }
    await app.main();
    await tester.pumpAndSettle();
    final application = tester.widget<app.SafeDiaryClinicalApp>(
      find.byType(app.SafeDiaryClinicalApp),
    );
    final captureKey = GlobalKey();
    await tester.pumpWidget(
      RepaintBoundary(key: captureKey, child: application),
    );
    final screenshots = <Map<String, dynamic>>[];
    binding.reportData = {'screenshots': screenshots};
    // Capture Flutter directly without changing Android's rendering surface.
    Future<void> capture(String name) async {
      await tester.pumpAndSettle();
      final boundary =
          captureKey.currentContext!.findRenderObject()
              as RenderRepaintBoundary;
      await tester.runAsync(() async {
        final image = await boundary.toImage(
          pixelRatio: tester.view.devicePixelRatio,
        );
        final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
        screenshots.add({
          'screenshotName': name,
          'bytes': bytes!.buffer.asUint8List(),
        });
        image.dispose();
      });
      debugPrint('Clinical integration: $name captured');
    }

    Future<void> waitFor(Finder finder) async {
      for (var i = 0; i < 80 && finder.evaluate().isEmpty; i++) {
        await tester.pump(const Duration(milliseconds: 250));
      }
      expect(finder, findsWidgets);
    }

    await tester.pumpAndSettle();
    if (find.byKey(const Key('auth-email')).evaluate().isNotEmpty) {
      await tester.enterText(find.byKey(const Key('auth-email')), email);
      await tester.enterText(find.byKey(const Key('auth-password')), password);
      await tester.ensureVisible(find.byKey(const Key('auth-submit')));
      await tester.tap(find.byKey(const Key('auth-submit')));
    }
    await waitFor(find.text('Tu agenda, en calma'));
    await tester.pumpAndSettle();
    await capture('01-agenda');
    final c = application.controller;
    final candidate = c.patients.contacts
        .where(
          (r) =>
              r.isOpen &&
              !c.agenda
                  .forContact(r.id)
                  .any((a) => a.confirmed || a.status == 'HELD'),
        )
        .firstOrNull;
    DateTime? availableDay;
    if (candidate != null && c.profile != null) {
      for (var days = 1; days <= 7; days++) {
        final day = limaToday().add(Duration(days: days));
        final slots = await c.agenda.repository.slots(c.profile!.id, day);
        if (slots.any((s) => s.free)) {
          availableDay = day;
          break;
        }
      }
    }
    if (candidate != null && availableDay != null) {
      await c.agenda.selectDay(availableDay);
      final navigator = tester.state<NavigatorState>(
        find.byType(Navigator).first,
      );
      navigator.push(
        MaterialPageRoute<void>(
          builder: (_) => ChatScreen(controller: c, request: candidate),
        ),
      );
      await waitFor(find.byKey(const Key('chat-propose')));
      await capture('06-chat-composer');
      await tester.tap(find.byKey(const Key('chat-propose')));
      await waitFor(find.byKey(const Key('choose-time')));
      await capture('07-flexible-slots');
      await tester.tap(find.byKey(const Key('choose-time')));
      await tester.pumpAndSettle();
      await capture('08-time-picker');
      await tester.tap(find.text('Cancelar'));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
    }
    await tester.tap(find.text('Pacientes').last);
    await tester.pumpAndSettle();
    expect(find.text('Pacientes y solicitudes'), findsOneWidget);
    await capture('02-pacientes');
    final openChat = find.text('Abrir conversación');
    if (openChat.evaluate().isNotEmpty) {
      await tester.ensureVisible(openChat.first);
      await tester.tap(openChat.first);
      await waitFor(find.byKey(const Key('chat-message')));
      await tester.pumpAndSettle();
      await capture('03-chat');
      await tester.tap(find.byTooltip('Atrás'));
      await tester.pumpAndSettle();
    }
    await tester.tap(find.text('Pagos').last);
    await tester.pumpAndSettle();
    expect(find.text('Tu práctica, en equilibrio'), findsOneWidget);
    await capture('04-pagos');
    await tester.tap(find.byKey(const Key('open-profile')));
    await tester.pumpAndSettle();
    expect(find.text('Perfil profesional'), findsOneWidget);
    await capture('05-perfil');
    expect(tester.takeException(), isNull);
  });
}
