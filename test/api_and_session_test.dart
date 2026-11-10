import 'package:safediary_clinical/patients/domain/models/patients_models.dart';
import 'package:safediary_clinical/agenda/infrastructure/repositories/rest_agenda_repository.dart';

import 'package:safediary_clinical/agenda/domain/models/agenda_models.dart';

import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:safediary_clinical/app/clinical_controller.dart';
import 'package:safediary_clinical/shared/infrastructure/network/api_client.dart';
import 'package:safediary_clinical/shared/domain/services/agenda_time.dart';
import 'package:safediary_clinical/shared/infrastructure/repositories/professional_access_repository.dart';
import 'package:safediary_clinical/shared/domain/models/clinical_models.dart';

import 'fixtures.dart';

void main() {
  test('agenda times are Lima civil dates even across UTC midnight', () {
    final instant = DateTime.utc(2026, 11, 14, 2, 30);
    expect(hourLabel(instant), '21:30');
    expect(sameLimaDay(instant, DateTime(2026, 11, 13)), isTrue);
    expect(
      limaInstant(DateTime(2026, 11, 13), 11),
      DateTime.utc(2026, 11, 13, 16),
    );
  });
  test(
    'session parser rejects invented credentials and nonprofessional roles',
    () {
      expect(
        () => UserSession.fromJson({
          ...fixtureSession().toJson(),
          'accessToken': '',
        }),
        throwsFormatException,
      );
      expect(
        () => UserSession.fromJson({
          ...fixtureSession().toJson(),
          'role': 'PATIENT',
        }),
        throwsFormatException,
      );
    },
  );
  test(
    'bearer token and proposal UTC payload match the backend contract',
    () async {
      late http.Request sent;
      final api = ApiClient(
        baseUrl: 'http://localhost:8080',
        client: MockClient((request) async {
          sent = request;
          return jsonResponse(appointmentJson());
        }),
      )..token = 'a.b.c';
      await RestAgendaRepository(api)
          .propose(12, limaInstant(DateTime(2026, 11, 13), 11));
      expect(sent.url.path, '/api/v1/schedule/proposals');
      expect(sent.headers['Authorization'], 'Bearer a.b.c');
      expect(jsonDecode(sent.body), {
        'contactRequestId': 12,
        'startsAt': '2026-11-13T16:00:00.000Z',
      });
      api.dispose();
    },
  );
  test(
    'weekly availability sends an array, never an invented endpoint',
    () async {
      final windows = [
        {'dayOfWeek': 'MONDAY', 'startTime': '09:00', 'endTime': '12:00'},
      ];
      final api = ApiClient(
        baseUrl: 'http://localhost:8080',
        client: MockClient((request) async {
          expect(request.method, 'PUT');
          expect(request.url.path, '/api/v1/schedule/availability');
          expect(jsonDecode(request.body), windows);
          return jsonResponse([]);
        }),
      )..token = 'a.b.c';
      await RestAgendaRepository(api).saveAvailability(windows);
      api.dispose();
    },
  );
  test('stale responses cannot expire a newer account session', () async {
    final response = Completer<http.Response>();
    var expired = false;
    final api = ApiClient(
      baseUrl: 'http://localhost:8080',
      client: MockClient((_) => response.future),
    )..token = 'old.token.signature';
    api.onUnauthorized = () => expired = true;
    final call = api.request('GET', '/api/v1/contact-requests');
    final expectation = expectLater(
      call,
      throwsA(isA<SessionChangedException>()),
    );
    api.token = 'new.token.signature';
    response.complete(jsonResponse({}, 401));
    await expectation;
    expect(expired, isFalse);
    api.dispose();
  });
  test('real 401 clears account data and saved access', () async {
    final sessions = MemorySessions(fixtureSession());
    final api = ApiClient(
      baseUrl: 'http://localhost:8080',
      client: MockClient((_) async => jsonResponse({}, 401)),
    );
    final controller = ClinicalController(
      repository: ProfessionalAccessRepository(api),
      sessions: sessions,
    );
    controller.user = fixtureSession();
    controller.scope.bind(controller.user!.accountId);
    api.token = controller.user!.token;
    controller.profile = ProfessionalProfile.fromJson(profileJson);
    controller.patients.contacts = [ContactRequest.fromJson(contactJson)];
    await controller.refresh();
    await Future<void>.delayed(Duration.zero);
    expect(controller.user, isNull);
    expect(controller.profile, isNull);
    expect(controller.patients.contacts, isEmpty);
    expect(sessions.value, isNull);
    controller.dispose();
  });
  test(
    'patient login cannot persist a session in the professional app',
    () async {
      final sessions = MemorySessions();
      final api = ApiClient(
        baseUrl: 'http://localhost:8080',
        client: MockClient(
          (_) async =>
              jsonResponse({...fixtureSession().toJson(), 'role': 'PATIENT'}),
        ),
      );
      final c = ClinicalController(
        repository: ProfessionalAccessRepository(api),
        sessions: sessions,
      )..restoring = false;
      expect(await c.signIn('patient@example.test', 'password'), isFalse);
      expect(c.user, isNull);
      expect(sessions.value, isNull);
      expect(c.authError, contains('pacientes'));
      c.dispose();
    },
  );
  test('slot acceptance is controlled by actual appointment status and access window', () {
    final appointment = Appointment.fromJson(appointmentJson());
    expect(
      appointment.canJoin(
        appointment.start.subtract(const Duration(minutes: 11)),
      ),
      isFalse,
    );
    expect(
      appointment.canJoin(
        appointment.start.subtract(const Duration(minutes: 10)),
      ),
      isTrue,
    );
    expect(
      appointment.canJoin(appointment.end.add(const Duration(seconds: 1))),
      isFalse,
    );
    final proposed = Appointment.fromJson({
      ...appointmentJson(),
      'status': 'REQUESTED',
    });
    expect(proposed.canJoin(appointment.start), isFalse);
  });
}
