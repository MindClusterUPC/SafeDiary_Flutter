import 'package:safediary_clinical/agenda/domain/models/agenda_models.dart';
import 'package:safediary_clinical/shared/domain/models/clinical_models.dart';

abstract interface class AgendaRepository {
  Future<List<Appointment>> agenda(DateTime from, DateTime to);
  Future<List<BookableSlot>> slots(int clinician, DateTime day);
  Future<Appointment> propose(int contact, DateTime start);
  Future<void> saveAvailability(List<Json> windows);
  Future<void> cancel(int appointment);
  Future<ClinicalSession?> session(int appointment);
  Future<ClinicalSession> join(int id);
  Future<ClinicalSession> close(int id, String outcome);
  Future<AuthorizedSummary> summary(int id);
}
