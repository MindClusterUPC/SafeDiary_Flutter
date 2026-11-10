import 'package:safediary_clinical/patients/domain/models/patients_models.dart';

abstract interface class PatientsRepository {
  Future<List<ContactRequest>> contacts();
  Future<List<CoordinationMessage>> messages(int contact);
  Future<void> sendMessage(int contact, String body);
  Future<void> decideContact(int id, bool accept);
}
