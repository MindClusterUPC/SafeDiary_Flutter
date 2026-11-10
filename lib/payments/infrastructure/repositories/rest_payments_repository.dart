import 'package:safediary_clinical/payments/domain/models/payments_models.dart';
import 'package:safediary_clinical/shared/domain/models/clinical_models.dart';
import 'package:safediary_clinical/payments/domain/repositories/payments_repository.dart';
import 'package:safediary_clinical/shared/infrastructure/network/api_client.dart';

class RestPaymentsRepository implements PaymentsRepository {
  RestPaymentsRepository(this.api);
  final ApiClient api;
  List<T> _list<T>(dynamic data, T Function(Json) parse) =>
      (data as List).map((row) => parse(row as Json)).toList();

  @override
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

  @override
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
