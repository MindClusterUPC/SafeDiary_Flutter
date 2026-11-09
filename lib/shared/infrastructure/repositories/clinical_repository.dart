import 'package:safediary_clinical/shared/infrastructure/network/api_client.dart';
import 'package:safediary_clinical/shared/domain/services/agenda_time.dart';
import 'package:safediary_clinical/shared/domain/models/clinical_models.dart';

class ClinicalRepository {
  ClinicalRepository(this.api);
  final ApiClient api;
  List<T> _list<T>(dynamic data, T Function(Json) parse) =>
      (data as List).map((row) => parse(row as Json)).toList();

  Future<UserSession> authenticate(
    String email,
    String password, {
    bool register = false,
  }) async {
    final result = await api.request(
      'POST',
      '/api/v1/authentication/${register ? 'sign-up' : 'sign-in'}',
      authenticated: false,
      body: {
        'email': email.trim(),
        'password': password,
        if (register) 'role': 'PSYCHOLOGIST',
      },
    );
    if ((result as Json)['role'] != 'PSYCHOLOGIST') {
      throw const ApiException(
        403,
        'Esta aplicación es para psicólogos. Usa la app de pacientes para esa cuenta.',
      );
    }
    return UserSession.fromJson(result);
  }

  Future<ProfessionalProfile> ownProfile() async =>
      ProfessionalProfile.fromJson(
        await api.request('GET', '/api/v1/clinicians/me') as Json,
      );
  Future<List<ContactRequest>> contacts() async => _list(
    await api.request('GET', '/api/v1/contact-requests'),
    ContactRequest.fromJson,
  );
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
  Future<List<BookableSlot>> slots(int clinician, DateTime day) async => _list(
    await api.request(
      'GET',
      '/api/v1/schedule/clinicians/$clinician/slots',
      query: {'date': isoDay(day)},
    ),
    BookableSlot.fromJson,
  );
  Future<List<CoordinationMessage>> messages(int contact) async => _list(
    await api.request('GET', '/api/v1/contact-requests/$contact/messages'),
    CoordinationMessage.fromJson,
  );
  Future<void> sendMessage(int contact, String body) async {
    await api.request(
      'POST',
      '/api/v1/contact-requests/$contact/messages',
      body: {'body': body.trim()},
    );
  }

  Future<void> decideContact(int id, bool accept) async {
    await api.request(
      'PATCH',
      '/api/v1/contact-requests/$id/decision',
      body: {'accept': accept},
    );
  }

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
  Future<void> saveAvailability(List<Json> windows) async {
    await api.request('PUT', '/api/v1/schedule/availability', body: windows);
  }

  Future<void> cancel(int appointment) async {
    await api.request('POST', '/api/v1/appointments/$appointment/cancellation');
  }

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

  Future<ClinicalSession> join(int id) async => ClinicalSession.fromJson(
    await api.request('POST', '/api/v1/appointments/$id/session/access')
        as Json,
  );
  Future<ClinicalSession> close(int id, String outcome) async =>
      ClinicalSession.fromJson(
        await api.request(
          'POST',
          '/api/v1/appointments/$id/session/closure',
          body: {'outcome': outcome},
        ) as Json,
      );
  Future<AuthorizedSummary> summary(int id) async => AuthorizedSummary.fromJson(
    await api.request('GET', '/api/v1/appointments/$id/authorized-summary')
        as Json,
  );
  Future<ProfessionalProfile> saveProfile(Json payload, {int? id}) async =>
      ProfessionalProfile.fromJson(
        await api.request(
          id == null ? 'POST' : 'PUT',
          id == null ? '/api/v1/clinicians' : '/api/v1/clinicians/$id',
          body: payload,
        ) as Json,
      );
  Future<void> publish(int id, bool publish) async {
    await api.request(
      publish ? 'POST' : 'DELETE',
      '/api/v1/clinicians/$id/publication',
    );
  }

  Future<Verification?> verification(int id) async {
    try {
      return Verification.fromJson(
        await api.request('GET', '/api/v1/clinicians/$id/verification') as Json,
      );
    } on ApiException catch (e) {
      if (e.status == 404) return null;
      rethrow;
    }
  }

  Future<void> requestVerification(int id, Json payload) async {
    await api.request(
      'POST',
      '/api/v1/clinicians/$id/verification-requests',
      body: payload,
    );
  }

  Future<ConnectedAccount?> connectedAccount(int account) async {
    try {
      return ConnectedAccount.fromJson(
        await api.request('GET', '/api/v1/payments/connect/accounts/$account')
            as Json,
      );
    } on ApiException catch (e) {
      if (e.status == 404) return null;
      rethrow;
    }
  }

  Future<ConnectedAccount> connect(UserSession user) async =>
      ConnectedAccount.fromJson(
        await api.request(
          'POST',
          '/api/v1/payments/connect/accounts',
          body: {
            'psychologistAccountId': user.accountId,
            'email': user.email,
            'refreshUrl': '${api.baseUrl}/api/v1/payments/connect/refresh',
            'returnUrl': '${api.baseUrl}/api/v1/payments/connect/return',
          },
        ) as Json,
      );
}
