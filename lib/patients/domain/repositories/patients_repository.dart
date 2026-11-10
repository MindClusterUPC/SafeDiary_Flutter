import 'package:safediary_clinical/patients/domain/models/patients_models.dart';
import 'package:safediary_clinical/shared/domain/models/clinical_models.dart';

abstract interface class PatientsRepository {
  Future<List<ContactRequest>> contacts();
  Future<List<CoordinationMessage>> messages(int contact);
  Future<void> sendMessage(int contact, String body);
  Future<void> decideContact(int id, bool accept);
}
