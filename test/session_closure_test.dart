import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/testing.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:safediary_clinical/agenda/domain/models/agenda_models.dart';
import 'package:safediary_clinical/agenda/presentation/views/appointment_screen.dart';
import 'package:safediary_clinical/shared/presentation/theme.dart';

import 'fixtures.dart';

void main() {
  setUpAll(() => initializeDateFormatting('es_PE'));
  test('closing requires clinician access; a missed visit can only be recorded after its end', () {
    final now = DateTime.now().toUtc();
    final a = Appointment.fromJson({
      ...appointmentJson(),
      'startsAt': now.add(const Duration(hours: 2)).toIso8601String(),
      'endsAt': now.add(const Duration(hours: 3)).toIso8601String(),
    });
    const scheduled = ClinicalSession('SCHEDULED', null, null, 0, null);
    final patientOnly = ClinicalSession('IN_PROGRESS', now, null, 0, null);
    final clinician = ClinicalSession(
      'IN_PROGRESS',
      now,
      null,
      0,
      null,
      clinicianJoinedAt: now,
    );
    expect(a.canCloseAttention(null), isFalse);
    expect(a.canCloseAttention(scheduled), isFalse);
    expect(a.canCloseAttention(patientOnly), isFalse);
    expect(a.canCloseAttention(clinician), isTrue);
    expect(a.canRecordOutcome('NO_SHOW', scheduled, now), isFalse);
    expect(a.canRecordOutcome('NOT_HELD', patientOnly, now), isFalse);
    final after = a.end.add(const Duration(seconds: 1));
    expect(a.canRecordOutcome('COMPLETED', scheduled, after), isFalse);
    expect(a.canRecordOutcome('COMPLETED', patientOnly, after), isFalse);
    expect(a.canRecordOutcome('NO_SHOW', scheduled, after), isTrue);
    expect(a.canRecordOutcome('NOT_HELD', patientOnly, after), isTrue);
    expect(a.canRecordOutcome('unknown', clinician, now), isFalse);
  });

  for (final state in ['SCHEDULED', 'PATIENT_ONLY', 'CLINICIAN_JOINED']) {
    testWidgets('appointment close button follows $state access state', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(393, 852);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final now = DateTime.now().toUtc();
      final start = state == 'SCHEDULED'
          ? now.add(const Duration(days: 2))
          : now.subtract(const Duration(minutes: 5));
      final a = Appointment.fromJson({
        ...appointmentJson(),
        'startsAt': start.toIso8601String(),
        'endsAt': start.add(const Duration(minutes: 50)).toIso8601String(),
      });
      final c = fixtureController(
        client: MockClient((r) async {
          if (r.url.path.endsWith('/session')) {
            return jsonResponse({
              'status': state == 'SCHEDULED' ? 'SCHEDULED' : 'IN_PROGRESS',
              'startedAt': state == 'SCHEDULED' ? null : now.toIso8601String(),
              'clinicianJoinedAt': state == 'CLINICIAN_JOINED'
                  ? now.toIso8601String()
                  : null,
              'attendedMinutes': 0,
            });
          }
          return fixtureResponse(r);
        }),
      );
      c.agenda.appointments = [a];
      await tester.pumpWidget(
        MaterialApp(
          theme: clinicalTheme(),
          home: AppointmentScreen(controller: c, appointment: a),
        ),
      );
      await tester.pumpAndSettle();
      final close = find.byKey(const Key('close-attention'));
      await tester.scrollUntilVisible(close, 200);
      expect(
        tester.widget<OutlinedButton>(close).onPressed != null,
        state == 'CLINICIAN_JOINED',
      );
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
      c.dispose();
    });
  }

  testWidgets(
    'opening the closure screen directly cannot enable unstarted outcomes',
    (tester) async {
      final c = fixtureController();
      final now = DateTime.now().toUtc();
      final a = Appointment.fromJson({
        ...appointmentJson(),
        'startsAt': now.add(const Duration(days: 2)).toIso8601String(),
        'endsAt': now
            .add(const Duration(days: 2, minutes: 50))
            .toIso8601String(),
      });
      await tester.pumpWidget(
        MaterialApp(
          theme: clinicalTheme(),
          home: CloseSessionScreen(
            controller: c,
            appointment: a,
            session: const ClinicalSession('SCHEDULED', null, null, 0, null),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final button = find.widgetWithText(FilledButton, 'Guardar resultado');
      expect(tester.widget<FilledButton>(button).onPressed, isNull);
      for (final tile in tester.widgetList<ListTile>(find.byType(ListTile))) {
        expect(tile.onTap, isNull);
      }
      await tester.pumpWidget(const SizedBox());
      c.dispose();
    },
  );
}
