import 'dart:async';

import 'package:flutter/foundation.dart';

import 'package:safediary_clinical/shared/infrastructure/network/api_client.dart';
import 'package:safediary_clinical/shared/domain/services/agenda_time.dart';
import 'package:safediary_clinical/shared/infrastructure/repositories/clinical_repository.dart';
import 'package:safediary_clinical/shared/infrastructure/storage/session_store.dart';
import 'package:safediary_clinical/shared/domain/models/clinical_models.dart';

class ClinicalController extends ChangeNotifier {
  ClinicalController({required this.repository, required this.sessions}) {
    repository.api.onUnauthorized = () {
      unawaited(signOut(reason: 'Tu sesión venció. Inicia sesión de nuevo.'));
    };
  }
  final ClinicalRepository repository;
  final SessionStore sessions;
  UserSession? user;
  ProfessionalProfile? profile;
  List<ContactRequest> contacts = [];
  List<Appointment> appointments = [];
  ConnectedAccount? account;
  bool restoring = true,
      authenticating = false,
      loading = false,
      profileMissing = false;
  String? authError, loadError, accountError;
  int sessionRevision = 0;
  DateTime selectedDay = limaToday();
  DateTime? refreshedAt;
  bool _disposed = false;
  @override
  void notifyListeners() {
    if (!_disposed) super.notifyListeners();
  }

  Future<void> restore() async {
    try {
      final session = await sessions.read();
      if (session != null && !session.expired) {
        user = session;
        repository.api.token = session.token;
        sessionRevision++;
      } else if (session != null) {
        await sessions.clear();
        authError = 'Tu sesión venció. Inicia sesión de nuevo.';
      }
    } catch (_) {
      authError = 'No se pudo restaurar la sesión. Inicia sesión de nuevo.';
    }
    restoring = false;
    notifyListeners();
    if (user != null) await refresh();
  }

  Future<bool> signIn(
    String email,
    String password, {
    bool register = false,
  }) async {
    if (authenticating) return false;
    authenticating = true;
    authError = null;
    notifyListeners();
    try {
      final session = await repository.authenticate(
        email,
        password,
        register: register,
      );
      if (session.expired) {
        throw const ApiException(
          401,
          'La sesión recibida ya venció. Vuelve a ingresar.',
        );
      }
      await sessions.write(session);
      user = session;
      repository.api.token = session.token;
      sessionRevision++;
      authenticating = false;
      notifyListeners();
      await refresh();
      return user != null;
    } on ApiException catch (e) {
      authError = e.message;
    } on FormatException {
      authError =
          'El servidor devolvió una sesión inválida. Vuelve a intentarlo.';
    } catch (_) {
      authError =
          'No se pudo iniciar sesión. Revisa tu conexión e inténtalo de nuevo.';
    }
    authenticating = false;
    notifyListeners();
    return false;
  }

  Future<void> signOut({String? reason}) async {
    if (user == null && authenticating) return;
    repository.api.token = null;
    user = null;
    profile = null;
    contacts = [];
    appointments = [];
    account = null;
    profileMissing = false;
    loading = false;
    loadError = null;
    accountError = null;
    refreshedAt = null;
    selectedDay = limaToday();
    sessionRevision++;
    authError = reason;
    authenticating = true;
    notifyListeners();
    try {
      await sessions.clear();
    } catch (_) {
      authError =
          'No se pudo limpiar el acceso guardado. Vuelve a iniciar sesión.';
    }
    authenticating = false;
    notifyListeners();
  }

  Future<void> refresh({bool silent = false}) async {
    if (user == null || loading) return;
    final revision = sessionRevision;
    loading = true;
    if (!silent) loadError = null;
    notifyListeners();
    try {
      ProfessionalProfile? own;
      try {
        own = await repository.ownProfile();
      } on ApiException catch (e) {
        if (e.status != 404) rethrow;
      }
      if (revision != sessionRevision) return;
      profile = own;
      profileMissing = own == null;
      if (own != null) {
        final center = selectedDay;
        final from = center.subtract(const Duration(days: 15));
        final to = from.add(const Duration(days: 61));
        // Keep partial data from the same account when an individual service is unavailable.
        final results = await Future.wait<dynamic>([
          repository.contacts(),
          repository.agenda(limaInstant(from), limaInstant(to)),
        ]);
        if (revision != sessionRevision) return;
        contacts = results[0] as List<ContactRequest>;
        appointments = results[1] as List<Appointment>;
      } else {
        contacts = [];
        appointments = [];
      }
      loadError = null;
      refreshedAt = DateTime.now();
    } on SessionChangedException {
      return;
    } on ApiException catch (e) {
      if (revision == sessionRevision && e.status != 401) loadError = e.message;
    } catch (_) {
      if (revision == sessionRevision) {
        loadError = 'No pudimos actualizar tu espacio. Vuelve a intentarlo.';
      }
    } finally {
      if (revision == sessionRevision) {
        loading = false;
        notifyListeners();
      }
    }
  }

  Future<void> refreshAccount() async {
    final current = user;
    final revision = sessionRevision;
    if (current == null) return;
    try {
      final result = await repository.connectedAccount(current.accountId);
      if (revision == sessionRevision) {
        account = result;
        accountError = null;
        notifyListeners();
      }
    } on ApiException catch (e) {
      if (revision == sessionRevision && e.status != 401) {
        accountError = e.message;
        notifyListeners();
      }
    } on SessionChangedException {
      /* signed out */
    }
  }

  Future<void> selectDay(DateTime value) async {
    selectedDay = DateTime(value.year, value.month, value.day);
    notifyListeners();
    await refresh(silent: true);
  }

  List<ContactRequest> get pending =>
      contacts.where((r) => r.status == 'PENDING').toList();
  List<Appointment> get dayAppointments =>
      appointments.where((a) => sameLimaDay(a.start, selectedDay)).toList()
        ..sort((a, b) => a.start.compareTo(b.start));
  List<Appointment> forContact(int id) =>
      appointments.where((a) => a.contactId == id).toList()
        ..sort((a, b) => b.id.compareTo(a.id));
  ContactRequest? contactById(int id) {
    for (final r in contacts) {
      if (r.id == id) return r;
    }
    return null;
  }

  @override
  void dispose() {
    _disposed = true;
    repository.api.onUnauthorized = null;
    repository.api.dispose();
    super.dispose();
  }
}
