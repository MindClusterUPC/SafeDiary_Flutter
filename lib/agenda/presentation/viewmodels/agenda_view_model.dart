import 'package:safediary_clinical/agenda/domain/models/agenda_models.dart';
import 'package:safediary_clinical/agenda/domain/repositories/agenda_repository.dart';
import 'package:safediary_clinical/shared/application/account_scope.dart';
import 'package:safediary_clinical/shared/domain/services/agenda_time.dart';
import 'package:safediary_clinical/shared/presentation/viewmodels/session_bound_view_model.dart';

class AgendaViewModel extends SessionBoundViewModel {
  AgendaViewModel({required this.repository, required AccountScope scope})
    : super(scope);
  final AgendaRepository repository;
  List<Appointment> appointments = [];
  DateTime selectedDay = limaToday();
  Future<void> refresh() => load((current) async {
    final from = selectedDay.subtract(const Duration(days: 15));
    final result = await repository.agenda(
      limaInstant(from),
      limaInstant(from.add(const Duration(days: 61))),
    );
    if (current()) appointments = result;
  });
  Future<void> selectDay(DateTime value) async {
    super.clear();
    selectedDay = DateTime(value.year, value.month, value.day);
    notifyListeners();
    await refresh();
  }

  List<Appointment> get dayAppointments =>
      appointments.where((a) => sameLimaDay(a.start, selectedDay)).toList()
        ..sort((a, b) => a.start.compareTo(b.start));
  List<Appointment> forContact(int id) =>
      appointments.where((a) => a.contactId == id).toList()
        ..sort((a, b) => b.id.compareTo(a.id));
  @override
  void clear() {
    super.clear();
    appointments = [];
    selectedDay = limaToday();
    notifyListeners();
  }
}
