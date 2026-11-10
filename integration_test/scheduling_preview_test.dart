import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/testing.dart';
import 'package:integration_test/integration_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:safediary_clinical/agenda/domain/models/agenda_models.dart';
import 'package:safediary_clinical/agenda/presentation/views/appointment_screen.dart';
import 'package:safediary_clinical/patients/domain/models/patients_models.dart';
import 'package:safediary_clinical/patients/presentation/views/chat_screen.dart';
import 'package:safediary_clinical/shared/domain/services/agenda_time.dart';
import 'package:safediary_clinical/shared/presentation/theme.dart';

import '../test/fixtures.dart';

/// Visual regression flow using isolated fixtures; never changes real chats or bookings.
void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  binding.framePolicy = LiveTestWidgetsFlutterBindingFramePolicy.fullyLive;
  testWidgets(
    'preview new conversation, arbitrary hours, and occupied ranges',
    (tester) async {
      await initializeDateFormatting('es_PE');
      final contact = {
        ...contactJson,
        'status': 'ACCEPTED',
        'lastMessage': null,
      };
      final c = fixtureController(
        client: MockClient((r) async {
          if (r.url.path == '/api/v1/contact-requests') {
            return jsonResponse([contact]);
          }
          if (r.url.path.endsWith('/messages') ||
              r.url.path == '/api/v1/schedule/agenda') {
            return jsonResponse([]);
          }
          if (r.url.path.endsWith('/slots')) {
            final day = DateTime.parse(r.url.queryParameters['date']!);
            final start = limaInstant(day, 9), busy = limaInstant(day, 10);
            return jsonResponse(
              List.generate(131, (i) {
                final from = start.add(Duration(minutes: i)),
                    end = start.add(Duration(minutes: i + 50));
                final occupied =
                    from.isBefore(busy.add(const Duration(minutes: 50))) &&
                    end.isAfter(busy);
                return {
                  'startsAt': from.toIso8601String(),
                  'endsAt': end.toIso8601String(),
                  'availability': occupied ? 'CONFIRMED' : 'FREE',
                };
              }),
            );
          }
          return fixtureResponse(r);
        }),
      );
      c.agenda.appointments = [];
      c.agenda.selectedDay = limaToday().add(const Duration(days: 1));
      c.patients.contacts = [ContactRequest.fromJson(contact)];
      final key = GlobalKey();
      final screenshots = <Map<String, dynamic>>[];
      binding.reportData = {'screenshots': screenshots};
      Future<void> capture(String name) async {
        await tester.pumpAndSettle();
        final boundary =
            key.currentContext!.findRenderObject() as RenderRepaintBoundary;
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
        debugPrint('Scheduling preview: $name captured');
      }

      await tester.pumpWidget(
        RepaintBoundary(
          key: key,
          child: MaterialApp(
            theme: clinicalTheme(),
            locale: const Locale('es', 'PE'),
            supportedLocales: const [Locale('es', 'PE')],
            localizationsDelegates: GlobalMaterialLocalizations.delegates,
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context)
                  .copyWith(alwaysUse24HourFormat: true),
              child: child!,
            ),
            home: ChatScreen(
              controller: c,
              request: c.patients.contacts.single,
            ),
          ),
        ),
      );
      await capture('09-composer-preview');
      await tester.tap(find.byKey(const Key('chat-propose')));
      await capture('10-slot-preview');
      expect(find.text('Ocupado'), findsWidgets);
      await tester.tap(find.byKey(const Key('choose-time')));
      await capture('11-time-picker-preview');
      await tester.tap(find.text('Cancelar'));
      await tester.pumpAndSettle();
      final navigator = tester.state<NavigatorState>(
        find.byType(Navigator).first,
      );
      navigator.pop();
      await tester.pumpAndSettle();
      final start = limaInstant(limaToday().add(const Duration(days: 2)), 11);
      final appointment = Appointment.fromJson({
        ...appointmentJson(),
        'startsAt': start.toIso8601String(),
        'endsAt': start.add(const Duration(minutes: 50)).toIso8601String(),
      });
      c.agenda.appointments = [appointment];
      navigator.push(
        MaterialPageRoute<void>(
          builder: (_) =>
              AppointmentScreen(controller: c, appointment: appointment),
        ),
      );
      await tester.pumpAndSettle();
      final close = find.byKey(const Key('close-attention'));
      await tester.scrollUntilVisible(close, 100);
      expect(tester.widget<OutlinedButton>(close).onPressed, isNull);
      await capture('12-future-appointment');
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
      c.dispose();
    },
  );
}
