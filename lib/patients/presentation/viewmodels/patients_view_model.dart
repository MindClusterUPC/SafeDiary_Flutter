import 'package:safediary_clinical/patients/domain/models/patients_models.dart';
import 'package:safediary_clinical/patients/domain/repositories/patients_repository.dart';
import 'package:safediary_clinical/shared/application/account_scope.dart';
import 'package:safediary_clinical/shared/presentation/viewmodels/session_bound_view_model.dart';

class PatientsViewModel extends SessionBoundViewModel {
  PatientsViewModel({required this.repository, required AccountScope scope})
    : super(scope);
  final PatientsRepository repository;
  List<ContactRequest> contacts = [];
  Future<void> refresh() => load((current) async {
    final result = await repository.contacts();
    if (current()) contacts = result;
  });
  List<ContactRequest> get pending =>
      contacts.where((r) => r.status == 'PENDING').toList();
  ContactRequest? contactById(int id) =>
      contacts.where((r) => r.id == id).firstOrNull;
  @override
  void clear() {
    super.clear();
    contacts = [];
    notifyListeners();
  }
}
