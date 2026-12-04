import 'package:safediary_clinical/payments/domain/models/payments_models.dart';
import 'package:safediary_clinical/payments/domain/repositories/payments_repository.dart';
import 'package:safediary_clinical/shared/application/account_scope.dart';
import 'package:safediary_clinical/shared/domain/models/clinical_models.dart';
import 'package:safediary_clinical/shared/presentation/viewmodels/session_bound_view_model.dart';

class PaymentsViewModel extends SessionBoundViewModel {
  PaymentsViewModel({required this.repository, required AccountScope scope})
    : super(scope);

  final PaymentsRepository repository;
  ConnectedAccount? account;
  bool connecting = false;
  String? feedbackMessage;

  Future<void> refresh() => load((current) async {
    final result = await repository.connectedAccount(scope.accountId!);
    if (current()) account = result;
  });

  Future<ConnectedAccount?> startOnboarding(UserSession user) async {
    final revision = scope.revision;
    connecting = true;
    error = null;
    feedbackMessage = null;
    notifyListeners();
    try {
      final result = await repository.connect(user);
      if (revision == scope.revision) {
        account = result;
        return result;
      }
      return null;
    } catch (e) {
      if (revision == scope.revision) {
        error = e.toString();
      }
      rethrow;
    } finally {
      if (revision == scope.revision) {
        connecting = false;
        notifyListeners();
      }
    }
  }

  void setFeedback(String? message) {
    feedbackMessage = message;
    notifyListeners();
  }

  @override
  void clear() {
    super.clear();
    account = null;
    connecting = false;
    feedbackMessage = null;
    notifyListeners();
  }
}
