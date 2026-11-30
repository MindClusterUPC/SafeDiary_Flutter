import 'package:safediary_clinical/payments/domain/models/payments_models.dart';
import 'package:safediary_clinical/shared/domain/models/clinical_models.dart';

abstract interface class PaymentsRepository {
  Future<ConnectedAccount?> connectedAccount(int account);
  Future<ConnectedAccount> connect(UserSession user);
}
