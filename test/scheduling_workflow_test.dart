import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/testing.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:safediary_clinical/agenda/presentation/views/proposal_screen.dart';
import 'package:safediary_clinical/patients/presentation/views/chat_screen.dart';
import 'package:safediary_clinical/shared/domain/services/agenda_time.dart';
import 'package:safediary_clinical/shared/presentation/theme.dart';

import 'fixtures.dart';

Widget screen(Widget child) => MaterialApp(
  theme: clinicalTheme(),
  builder: (context, child) => MediaQuery(
    data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true),
    child: child!,
  ),
  home: child,
);

void main() {
  setUpAll(() => initializeDateFormatting('es_PE'));
  testWidgets(
    'new chat keeps the proposal action in the composer, outside the scroll',
    (tester) async {
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final c = fixtureController(
        client: MockClient((r) async {
          if (r.url.path.endsWith('/messages') ||
              r.url.path == '/api/v1/schedule/agenda') {
            return jsonResponse([]);
          }
          return fixtureResponse(r);
        }),
      );
      c.agenda.appointments = [];
      await tester.pumpWidget(
        screen(ChatScreen(controller: c, request: c.patients.contacts.single)),
      );
      await tester.pumpAndSettle();
      final action = find.byKey(const Key('chat-propose'));
      expect(action, findsOneWidget);
      expect(
        find.ancestor(of: action, matching: find.byType(Scrollable)),
        findsNothing,
      );
      expect(tester.getRect(action).top, greaterThan(500));
      tester.view.viewInsets = const FakeViewPadding(bottom: 300);
      addTearDown(tester.view.resetViewInsets);
      await tester.pumpAndSettle();
      expect(
        tester.getRect(find.byKey(const Key('chat-message'))).bottom,
        lessThanOrEqualTo(500),
      );
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
      c.dispose();
    },
  );

  testWidgets(
    'custom minutes are selectable and newly occupied ranges lose selection',
    (tester) async {
      tester.view.physicalSize = const Size(393, 852);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      var occupied = false;
      final c = fixtureController(
        client: MockClient((r) async {
          if (r.url.path.endsWith('/slots')) {
            expect(r.url.queryParameters['stepMinutes'], '1');
            final day = DateTime.parse(r.url.queryParameters['date']!);
            final start = limaInstant(day, 9);
            return jsonResponse(
              List.generate(131, (i) {
                final from = start.add(Duration(minutes: i));
                final end = from.add(const Duration(minutes: 50));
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
      await tester.pumpWidget(
        screen(
          ProposalScreen(controller: c, request: c.patients.contacts.single),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('choose-time')));
      await tester.pumpAndSettle();
      final fields = find.byType(TextFormField);
      expect(fields, findsNWidgets(2));
      await tester.enterText(fields.first, '11');
      await tester.enterText(fields.last, '07');
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
      expect(find.text('Proponer 11:07 – 11:57'), findsOneWidget);
      expect(
        tester
            .widget<FilledButton>(find.byKey(const Key('proposal-send')))
            .onPressed,
        isNotNull,
      );
      occupied = true;
      await tester.pump(const Duration(seconds: 15));
      await tester.pumpAndSettle();
      expect(
        find.text('Ese rango ya no está libre. Elige otro horario.'),
        findsOneWidget,
      );
      expect(
        tester
            .widget<FilledButton>(find.byKey(const Key('proposal-send')))
            .onPressed,
        isNull,
      );
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
      c.dispose();
    },
  );
}
