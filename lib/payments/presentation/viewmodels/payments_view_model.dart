import 'package:safediary_clinical/payments/domain/models/payments_models.dart';
import 'package:safediary_clinical/payments/domain/repositories/payments_repository.dart';
import 'package:safediary_clinical/shared/application/account_scope.dart';
import 'package:safediary_clinical/shared/presentation/viewmodels/session_bound_view_model.dart';

class PaymentsViewModel extends SessionBoundViewModel {
  PaymentsViewModel({required this.repository, required AccountScope scope})
    : super(scope);
  final PaymentsRepository repository;
  ConnectedAccount? account;
  Future<void> refresh() => load((current) async {
    final result = await repository.connectedAccount(scope.accountId!);
    if (current()) account = result;
  });
  @override
  void clear() {
    super.clear();
    account = null;
    notifyListeners();
  }
}
