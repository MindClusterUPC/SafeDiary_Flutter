import 'package:safediary_clinical/agenda/infrastructure/repositories/rest_agenda_repository.dart';

import 'package:safediary_clinical/agenda/domain/models/agenda_models.dart';
import 'package:safediary_clinical/shared/domain/models/clinical_models.dart';
import 'package:safediary_clinical/agenda/domain/repositories/agenda_repository.dart';
import 'package:safediary_clinical/shared/infrastructure/network/api_client.dart';
import 'package:safediary_clinical/shared/domain/services/agenda_time.dart';

class RestAgendaRepository implements AgendaRepository {
  RestAgendaRepository(this.api);
  final ApiClient api;
  List<T> _list<T>(dynamic data, T Function(Json) parse) =>
      (data as List).map((row) => parse(row as Json)).toList();

  @override
  Future<List<Appointment>> agenda(DateTime from, DateTime to) async => _list(
    await api.request(
      'GET',
      '/api/v1/schedule/agenda',
      query: {
        'from': from.toUtc().toIso8601String(),
        'to': to.toUtc().toIso8601String(),
      },
    ),
    Appointment.fromJson,
  );
  @override
  Future<List<BookableSlot>> slots(int clinician, DateTime day) async => _list(
    await api.request(
      'GET',
      '/api/v1/schedule/clinicians/$clinician/slots',
      query: {'date': isoDay(day)},
    ),
    BookableSlot.fromJson,
  );
  @override
  Future<Appointment> propose(int contact, DateTime start) async =>
      Appointment.fromJson(
        await api.request(
          'POST',
          '/api/v1/schedule/proposals',
          body: {
            'contactRequestId': contact,
            'startsAt': start.toUtc().toIso8601String(),
          },
        ) as Json,
      );
  @override
  Future<void> saveAvailability(List<Json> windows) async {
    await api.request('PUT', '/api/v1/schedule/availability', body: windows);
  }

  @override
  Future<void> cancel(int appointment) async {
    await api.request('POST', '/api/v1/appointments/$appointment/cancellation');
  }

  @override
  Future<ClinicalSession?> session(int appointment) async {
    try {
      return ClinicalSession.fromJson(
        await api.request('GET', '/api/v1/appointments/$appointment/session')
            as Json,
      );
    } on ApiException catch (e) {
      if (e.status == 404) return null;
      rethrow;
    }
  }

  @override
  Future<ClinicalSession> join(int id) async => ClinicalSession.fromJson(
    await api.request('POST', '/api/v1/appointments/$id/session/access')
        as Json,
  );
  @override
  Future<ClinicalSession> close(int id, String outcome) async =>
      ClinicalSession.fromJson(
        await api.request(
          'POST',
          '/api/v1/appointments/$id/session/closure',
          body: {'outcome': outcome},
        ) as Json,
      );
  @override
  Future<AuthorizedSummary> summary(int id) async => AuthorizedSummary.fromJson(
    await api.request('GET', '/api/v1/appointments/$id/authorized-summary')
        as Json,
  );
}
