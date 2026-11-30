import 'package:flutter/foundation.dart';

import 'package:safediary_clinical/shared/application/account_scope.dart';
import 'package:safediary_clinical/shared/infrastructure/network/api_client.dart';

/// Cancels publication of old-account responses and owns each context's status.
abstract class SessionBoundViewModel extends ChangeNotifier {
  SessionBoundViewModel(this.scope);
  final AccountScope scope;
  bool loading = false;
  String? error;
  int _request = 0;
  bool _disposed = false;
  Future<void> load(
    Future<void> Function(bool Function() current) action,
  ) async {
    if (!scope.authenticated || loading || _disposed) return;
    final revision = scope.revision, request = ++_request;
    bool current() =>
        !_disposed && revision == scope.revision && request == _request;
    loading = true;
    error = null;
    notifyListeners();
    try {
      await action(current);
    } on SessionChangedException {
      /* The account changed while awaiting HTTP. */
    } on ApiException catch (e) {
      if (current() && e.status != 401) error = e.message;
    } catch (_) {
      if (current()) {
        error = 'No pudimos actualizar esta sección. Vuelve a intentarlo.';
      }
    } finally {
      if (current()) {
        loading = false;
        notifyListeners();
      }
    }
  }

  @mustCallSuper
  void clear() {
    _request++;
    loading = false;
    error = null;
  }

  @override
  void notifyListeners() {
    if (!_disposed) super.notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _request++;
    super.dispose();
  }
}
