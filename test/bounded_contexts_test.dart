import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:safediary_clinical/app/clinical_controller.dart';
import 'package:safediary_clinical/shared/domain/services/agenda_time.dart';
import 'package:safediary_clinical/shared/infrastructure/network/api_client.dart';
import 'package:safediary_clinical/shared/infrastructure/repositories/professional_access_repository.dart';

import 'fixtures.dart';

ClinicalController workspace(http.Client client) {
  final api = ApiClient(baseUrl: 'http://localhost:8080', client: client);
  final c = ClinicalController(
    repository: ProfessionalAccessRepository(api),
    sessions: MemorySessions(),
  );
  c.user = fixtureSession();
  c.scope.bind(c.user!.accountId);
  api.token = c.user!.token;
  c.restoring = false;
  return c;
}

void main() {
  test(
    'domain and REST adapters depend only on their context and shared kernel',
    () {
      const contexts = ['agenda', 'patients', 'payments'];
      for (final context in contexts) {
        for (final layer in ['domain', 'infrastructure']) {
          final files = Directory('lib/$context/$layer')
              .listSync(recursive: true)
              .whereType<File>()
              .where((f) => f.path.endsWith('.dart'));
          expect(files, isNotEmpty);
          for (final file in files) {
            final source = file.readAsStringSync();
            for (final other in contexts.where((c) => c != context)) {
              expect(
                source,
                isNot(contains('package:safediary_clinical/$other/')),
                reason: file.path,
              );
            }
            expect(
              source,
              isNot(contains('/app/clinical_controller.dart')),
              reason: file.path,
            );
            if (layer == 'domain') {
              expect(
                source,
                isNot(contains('package:flutter/')),
                reason: file.path,
              );
              expect(
                source,
                isNot(contains('/infrastructure/')),
                reason: file.path,
              );
            }
          }
        }
      }
      for (final file
          in Directory('lib/shared')
              .listSync(recursive: true)
              .whereType<File>()
              .where((f) => f.path.endsWith('.dart'))) {
        final source = file.readAsStringSync();
        for (final context in contexts) {
          expect(
            source,
            isNot(contains('package:safediary_clinical/$context/')),
            reason: file.path,
          );
        }
      }
    },
  );

  test(
    'an agenda outage does not prevent patients or payments from refreshing',
    () async {
      final c = workspace(
        MockClient(
          (r) async => r.url.path == '/api/v1/schedule/agenda'
              ? jsonResponse({}, 503)
              : fixtureResponse(r),
        ),
      );
      addTearDown(c.dispose);
      await c.refresh();
      await c.payments.refresh();
      expect(c.agenda.error, isNotNull);
      expect(c.patients.error, isNull);
      expect(c.patients.contacts.single.patientId, 20);
      expect(c.payments.error, isNull);
      expect(c.agenda.appointments, isEmpty);
    },
  );

  test(
    'logout clears every context and drops outstanding old-account results',
    () async {
      final lateResponse = Completer<http.Response>();
      final requested = Completer<void>();
      final c = workspace(
        MockClient((r) {
          if (r.url.path == '/api/v1/contact-requests') {
            requested.complete();
            return lateResponse.future;
          }
          return Future.value(fixtureResponse(r));
        }),
      );
      addTearDown(c.dispose);
      await c.agenda.refresh();
      final reading = c.patients.refresh();
      await requested.future;
      expect(c.agenda.appointments, isNotEmpty);
      await c.signOut();
      lateResponse.complete(jsonResponse([contactJson]));
      await reading;
      expect(c.user, isNull);
      expect(c.scope.authenticated, isFalse);
      expect(c.agenda.appointments, isEmpty);
      expect(c.patients.contacts, isEmpty);
      expect(c.payments.account, isNull);
      expect([
        c.agenda.loading,
        c.patients.loading,
        c.payments.loading,
      ], everyElement(isFalse));
    },
  );

  test('rapid calendar changes ignore the previous date response', () async {
    final first = Completer<http.Response>();
    final second = Completer<http.Response>();
    final firstRequested = Completer<void>();
    final secondRequested = Completer<void>();
    var calls = 0;
    final c = workspace(
      MockClient((r) {
        if (++calls == 1) {
          firstRequested.complete();
          return first.future;
        }
        secondRequested.complete();
        return second.future;
      }),
    );
    addTearDown(c.dispose);
    final oldRead = c.agenda.selectDay(DateTime(2026, 11, 9));
    await firstRequested.future;
    final newRead = c.agenda.selectDay(DateTime(2026, 12, 9));
    await secondRequested.future;
    second.complete(
      jsonResponse([
        {...appointmentJson(), 'id': 99},
      ]),
    );
    await newRead;
    first.complete(jsonResponse([appointmentJson()]));
    await oldRead;
    expect(isoDay(c.agenda.selectedDay), '2026-12-09');
    expect(c.agenda.appointments.single.id, 99);
  });
}
