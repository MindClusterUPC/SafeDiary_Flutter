import 'package:safediary_clinical/patients/domain/models/patients_models.dart';
import 'package:safediary_clinical/agenda/domain/models/agenda_models.dart';

import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:safediary_clinical/app/clinical_controller.dart';
import 'package:safediary_clinical/shared/infrastructure/network/api_client.dart';
import 'package:safediary_clinical/shared/domain/services/agenda_time.dart';
import 'package:safediary_clinical/shared/infrastructure/repositories/professional_access_repository.dart';
import 'package:safediary_clinical/shared/infrastructure/storage/session_store.dart';
import 'package:safediary_clinical/shared/domain/models/clinical_models.dart';

UserSession fixtureSession() => UserSession(
  accountId: 7,
  email: 'qa@example.test',
  token: 'header.payload.signature',
  expiresAt: DateTime.now().toUtc().add(const Duration(hours: 1)),
);
final profileJson = <String, dynamic>{
  'id': 9,
  'displayName': 'Ana de prueba',
  'professionalTitle': 'Psicología clínica',
  'bio': 'Acompañamiento emocional.',
  'specialties': ['Ansiedad', 'Estrés'],
  'rate': {'amount': 80.0, 'currency': 'PEN', 'durationMinutes': 50},
  'verificationStatus': 'APPROVED',
  'publicationStatus': 'PUBLISHED',
};
final contactJson = <String, dynamic>{
  'id': 12,
  'patientAccountId': 20,
  'clinicianId': 9,
  'status': 'PENDING',
  'createdAt': DateTime.now().toUtc().toIso8601String(),
  'lastMessage': {
    'id': 1,
    'contactRequestId': 12,
    'senderAccountId': 20,
    'body': 'Me gustaría coordinar una cita.',
    'sentAt': DateTime.now().toUtc().toIso8601String(),
  },
};
Json appointmentJson() {
  final start = limaInstant(limaToday(), 16);
  return {
    'id': 31,
    'contactRequestId': 12,
    'patientAccountId': 20,
    'clinicianId': 9,
    'startsAt': start.toIso8601String(),
    'endsAt': start.add(const Duration(minutes: 50)).toIso8601String(),
    'status': 'CONFIRMED',
    'amount': 80.0,
    'currency': 'PEN',
    'accessOpensAt': start
        .subtract(const Duration(minutes: 10))
        .toIso8601String(),
    'accessClosesAt': start.add(const Duration(minutes: 50)).toIso8601String(),
  };
}

class MemorySessions implements SessionStore {
  MemorySessions([this.value]);
  UserSession? value;
  @override
  Future<UserSession?> read() async => value;
  @override
  Future<void> write(UserSession session) async {
    value = session;
  }

  @override
  Future<void> clear() async {
    value = null;
  }
}

http.Response jsonResponse(Object? body, [int status = 200]) => http.Response(
  jsonEncode(body),
  status,
  headers: {'content-type': 'application/json; charset=utf-8'},
);
http.Response fixtureResponse(http.Request request) =>
    switch (request.url.path) {
      '/api/v1/clinicians/me' => jsonResponse(profileJson),
      '/api/v1/contact-requests' => jsonResponse([contactJson]),
      '/api/v1/schedule/agenda' => jsonResponse([appointmentJson()]),
      '/api/v1/contact-requests/12/messages' => jsonResponse([
        contactJson['lastMessage'],
      ]),
      '/api/v1/payments/connect/accounts/7' => jsonResponse({
        'code': 'NOT_FOUND',
      }, 404),
      '/api/v1/appointments/31/session' => jsonResponse({
        'id': 1,
        'appointmentId': 31,
        'status': 'SCHEDULED',
        'attendedMinutes': 0,
      }),
      '/api/v1/clinicians/9/verification' => jsonResponse({
        'status': 'APPROVED',
        'licenseNumber': 'DEMO',
        'specialty': 'Ansiedad',
        'documentRef': 'private://demo/license',
      }),
      '/api/v1/patients/20/authorized-context' => jsonResponse({
        'patientAccountId': 20,
        'consentRef': '91',
        'authorizedScopes': ['AI_CLINICAL_SUMMARIES', 'DIARY_ENTRIES'],
        'aiProfile': {
          'narrative':
              'Paciente constante que tiende a sobreexigirse antes de entregas.',
          'recurringPatterns': ['Cansancio los domingos', 'Sustentación de tesis'],
          'dominantEmotions': ['ANTICIPATION', 'TRUST'],
          'updatedAt': DateTime.now().toUtc().toIso8601String(),
        },
        'weeklySummary': null,
        'diaryEntries': [
          {
            'id': 5,
            'title': 'Caminata nocturna',
            'content': 'Hoy logré descansar mejor después de ordenar mis pendientes.',
            'entryDate': '2026-11-29T20:15:00Z',
          },
        ],
      }),
      _ => jsonResponse({'code': 'NOT_FOUND'}, 404),
    };
ClinicalController fixtureController({
  bool signedIn = true,
  bool booked = true,
}) {
  final api = ApiClient(
    baseUrl: 'http://localhost:8080',
    client: MockClient((r) async {
      if (!booked && r.url.path == '/api/v1/schedule/agenda') {
        return jsonResponse([]);
      }
      return fixtureResponse(r);
    }),
  );
  final controller = ClinicalController(
    repository: ProfessionalAccessRepository(api),
    sessions: MemorySessions(),
  );
  controller.restoring = false;
  if (signedIn) {
    controller.user = fixtureSession();
    controller.scope.bind(controller.user!.accountId);
    api.token = controller.user!.token;
    controller.profile = ProfessionalProfile.fromJson(profileJson);
    controller.patients.contacts = [ContactRequest.fromJson(contactJson)];
    controller.agenda.appointments = booked
        ? [Appointment.fromJson(appointmentJson())]
        : [];
  }
  return controller;
}
