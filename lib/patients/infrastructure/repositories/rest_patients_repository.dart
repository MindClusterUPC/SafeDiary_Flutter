import 'package:safediary_clinical/patients/domain/models/patients_models.dart';
import 'package:safediary_clinical/shared/domain/models/clinical_models.dart';
import 'package:safediary_clinical/patients/domain/repositories/patients_repository.dart';
import 'package:safediary_clinical/shared/infrastructure/network/api_client.dart';

class RestPatientsRepository implements PatientsRepository {
  RestPatientsRepository(this.api);
  final ApiClient api;
  List<T> _list<T>(dynamic data, T Function(Json) parse) =>
      (data as List).map((row) => parse(row as Json)).toList();

  @override
  Future<List<ContactRequest>> contacts() async => _list(
    await api.request('GET', '/api/v1/contact-requests'),
    ContactRequest.fromJson,
  );
  @override
  Future<List<CoordinationMessage>> messages(int contact) async => _list(
    await api.request('GET', '/api/v1/contact-requests/$contact/messages'),
    CoordinationMessage.fromJson,
  );
  @override
  Future<void> sendMessage(int contact, String body) async {
    await api.request(
      'POST',
      '/api/v1/contact-requests/$contact/messages',
      body: {'body': body.trim()},
    );
  }

  @override
  Future<void> decideContact(int id, bool accept) async {
    await api.request(
      'PATCH',
      '/api/v1/contact-requests/$id/decision',
      body: {'accept': accept},
    );
  }
}
