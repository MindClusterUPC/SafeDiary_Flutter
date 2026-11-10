import 'dart:async';

import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import 'package:safediary_clinical/agenda/domain/models/agenda_models.dart';
import 'package:safediary_clinical/app/clinical_controller.dart';
import 'package:safediary_clinical/shared/domain/services/agenda_time.dart';
import 'package:safediary_clinical/shared/infrastructure/network/api_client.dart';
import 'package:safediary_clinical/shared/presentation/components/components.dart';
import 'package:safediary_clinical/shared/presentation/theme.dart';

class AppointmentScreen extends StatefulWidget {
  const AppointmentScreen({
    super.key,
    required this.controller,
    required this.appointment,
  });
  final ClinicalController controller;
  final Appointment appointment;
  @override
  State<AppointmentScreen> createState() => _AppointmentScreenState();
}

class _AppointmentScreenState extends State<AppointmentScreen>
    with WidgetsBindingObserver {
  ClinicalSession? _session;
  bool _loading = false, _working = false;
  String? _error;
  Timer? _timer;
  DateTime _now = DateTime.now();
  Appointment get _appointment =>
      widget.controller.agenda.appointments
          .where((a) => a.id == widget.appointment.id)
          .firstOrNull ??
      widget.appointment;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _load();
    _timer = Timer.periodic(const Duration(seconds: 15), (_) {
      if (mounted) setState(() => _now = DateTime.now());
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _timer?.cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _load();
  }

  Future<void> _load() async {
    if (_loading) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final result = await widget.controller.agenda.repository.session(
        _appointment.id,
      );
      if (mounted) setState(() => _session = result);
    } catch (e) {
      if (mounted) {
        setState(
          () => _error = e is ApiException
              ? e.message
              : 'No pudimos consultar el estado de la sesión.',
        );
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _join() async {
    setState(() => _working = true);
    try {
      final session = await widget.controller.agenda.repository.join(
        _appointment.id,
      );
      if (!mounted) return;
      setState(() => _session = session);
      final uri = Uri.tryParse(session.joinUrl ?? '');
      if (uri == null ||
          !['https', 'http'].contains(uri.scheme) ||
          uri.host.isEmpty ||
          !await launchUrl(uri, mode: LaunchMode.externalApplication)) {
        throw const ApiException(
          0,
          'No se pudo abrir la videollamada. Revisa que tengas un navegador disponible.',
        );
      }
    } catch (e) {
      if (mounted) showError(context, e);
    } finally {
      if (mounted) setState(() => _working = false);
    }
  }

  Future<void> _cancel() async {
    if (!await confirmAction(
      context,
      '¿Cancelar la cita?',
      'Se liberará el horario y el paciente verá la cancelación. El estado del cobro o devolución lo gestiona el servicio de pagos.',
      confirm: 'Cancelar cita',
      destructive: true,
    )) {
      return;
    }
    if (!mounted) return;
    setState(() => _working = true);
    try {
      await widget.controller.agenda.repository.cancel(_appointment.id);
      await widget.controller.refresh();
      if (mounted) {
        showMessage(context, 'Cita cancelada.');
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) showError(context, e);
    } finally {
      if (mounted) setState(() => _working = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final a = _appointment;
    return PageScaffold(
      title: 'Detalle de la atención',
      child: ListView(
        padding: const EdgeInsets.all(18),
        children: [
          ClinicalHeading(
            'Un momento para acompañar',
            fullDay(inLima(a.start)),
          ),
          const SizedBox(height: 22),
          ClinicalCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    PatientAvatar(a.patientId, radius: 28),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Paciente #${a.patientId}',
                            style: Theme.of(context).textTheme.titleLarge,
                          ),
                          const SizedBox(height: 5),
                          Text(
                            'Cita #${a.id}',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                StatusBadge.forStatus(a.status),
                const SizedBox(height: 18),
                Row(
                  children: [
                    const Icon(
                      Icons.schedule,
                      size: 19,
                      color: ClinicalColors.teal,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        '${hourLabel(a.start)} – ${hourLabel(a.end)} · ${a.minutes} min',
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    const Icon(
                      Icons.payments_outlined,
                      size: 19,
                      color: ClinicalColors.teal,
                    ),
                    const SizedBox(width: 10),
                    Text(money(a.amount, a.currency)),
                  ],
                ),
                const SizedBox(height: 12),
                const Text(
                  'Videollamada · hora de Lima',
                  style: TextStyle(
                    fontSize: 12,
                    color: ClinicalColors.secondary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          if (_loading) const LinearProgressIndicator(),
          if (a.paymentBypassed) ...[
            const Notice(
              'Prueba local: el pago fue omitido. No se realizó ningún cobro.',
            ),
            const SizedBox(height: 16),
          ],
          if (_error != null) ...[
            Notice(_error!, error: true),
            TextButton(onPressed: _load, child: const Text('Reintentar')),
          ],
          if (_session != null) ...[
            ClinicalCard(
              color: ClinicalColors.soft,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Estado de la sesión',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 10),
                  if (_session!.status == 'IN_PROGRESS' &&
                      _session!.clinicianJoinedAt == null)
                    const StatusBadge('Pendiente de tu ingreso')
                  else
                    StatusBadge.forStatus(_session!.status),
                  if (_session!.startedAt != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 12),
                      child: Text(
                        'Inicio: ${hourLabel(_session!.startedAt!)}',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 20),
          ],
          if (a.confirmed) ...[
            Notice(
              a.canJoin(_now)
                  ? 'La sala está disponible. La videollamada se abrirá en tu navegador.'
                  : _now.isAfter(a.end)
                  ? 'La ventana de acceso a esta cita ya terminó.'
                  : 'Podrás entrar desde las ${a.accessOpens == null ? '10 minutos antes' : hourLabel(a.accessOpens!)}. El acceso lo valida SafeDiary.',
              icon: Icons.videocam_outlined,
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: _working || !a.canJoin(_now) ? null : _join,
              icon: const Icon(Icons.videocam_outlined),
              label: Text(
                _working
                    ? 'Abriendo…'
                    : _session?.clinicianJoinedAt != null
                    ? 'Volver a la sesión'
                    : 'Entrar a la videollamada',
              ),
            ),
            const SizedBox(height: 10),
            OutlinedButton.icon(
              key: const Key('close-attention'),
              onPressed:
                  _working ||
                      _loading ||
                      _error != null ||
                      !(a.canCloseAttention(_session) ||
                          a.canRecordUnperformed(_session, _now))
                  ? null
                  : () async {
                      await Navigator.push(
                        context,
                        MaterialPageRoute<void>(
                          builder: (_) => CloseSessionScreen(
                            controller: widget.controller,
                            appointment: a,
                            session: _session,
                          ),
                        ),
                      );
                      if (mounted) {
                        await widget.controller.refresh();
                        await _load();
                      }
                    },
              icon: const Icon(Icons.task_alt_outlined),
              label: Text(
                a.canRecordUnperformed(_session, _now)
                    ? 'Registrar atención no realizada'
                    : 'Cerrar la atención',
              ),
            ),
            if (_session != null &&
                _session!.clinicianJoinedAt == null &&
                _now.isBefore(a.end))
              const Padding(
                padding: EdgeInsets.only(top: 10),
                child: Text(
                  'El cierre se habilita después de acceder como psicólogo. Si la consulta no se realiza, podrás registrarlo al terminar su horario.',
                  style: TextStyle(
                    fontSize: 12,
                    color: ClinicalColors.secondary,
                  ),
                ),
              ),
          ],
          if (['CONFIRMED', 'COMPLETED'].contains(a.status)) ...[
            const SizedBox(height: 14),
            OutlinedButton.icon(
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute<void>(
                  builder: (_) => AuthorizedSummaryScreen(
                    controller: widget.controller,
                    appointment: a,
                  ),
                ),
              ),
              icon: const Icon(Icons.lock_outline),
              label: const Text('Consultar contexto autorizado'),
            ),
          ],
          if (['REQUESTED', 'HELD', 'CONFIRMED'].contains(a.status)) ...[
            const SizedBox(height: 22),
            TextButton.icon(
              style: TextButton.styleFrom(
                foregroundColor: ClinicalColors.error,
              ),
              onPressed: _working ? null : _cancel,
              icon: const Icon(Icons.event_busy_outlined),
              label: const Text('Cancelar cita'),
            ),
          ],
        ],
      ),
    );
  }
}

class CloseSessionScreen extends StatefulWidget {
  const CloseSessionScreen({
    super.key,
    required this.controller,
    required this.appointment,
    this.session,
  });
  final ClinicalController controller;
  final Appointment appointment;
  final ClinicalSession? session;
  @override
  State<CloseSessionScreen> createState() => _CloseSessionScreenState();
}

class _CloseSessionScreenState extends State<CloseSessionScreen> {
  String? _outcome;
  bool _working = false;
  Future<void> _close() async {
    if (_outcome == null ||
        !widget.appointment.canRecordOutcome(
          _outcome!,
          widget.session,
          DateTime.now(),
        )) {
      return;
    }
    if (!await confirmAction(
      context,
      '¿Cerrar la atención?',
      'Se guardará el resultado operativo seleccionado. Una atención completada habilita la valoración del paciente.',
      confirm: 'Cerrar atención',
    )) {
      return;
    }
    if (!mounted) return;
    setState(() => _working = true);
    try {
      await widget.controller.agenda.repository.close(
        widget.appointment.id,
        _outcome!,
      );
      await widget.controller.refresh();
      if (mounted) {
        showMessage(context, 'Resultado de la atención guardado.');
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) showError(context, e);
    } finally {
      if (mounted) setState(() => _working = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final canComplete = widget.appointment.canCloseAttention(widget.session);
    final canRecord =
        canComplete ||
        widget.appointment.canRecordUnperformed(widget.session, DateTime.now());
    return PageScaffold(
      title: canComplete
          ? 'Cerrar la atención'
          : 'Registrar atención no realizada',
      bottom: FilledButton.icon(
        onPressed: _outcome == null || _working || !canRecord ? null : _close,
        icon: const Icon(Icons.task_alt),
        label: Text(
          _working
              ? 'Guardando…'
              : canComplete
              ? 'Cerrar la atención'
              : 'Guardar resultado',
        ),
      ),
      child: ListView(
        padding: const EdgeInsets.all(18),
        children: [
          ClinicalHeading(
            canComplete
                ? 'Cierra este espacio con cuidado'
                : 'Registra lo que ocurrió',
            'Registra únicamente el resultado operativo de la cita.',
          ),
          const SizedBox(height: 22),
          ClinicalCard(
            child: Row(
              children: [
                PatientAvatar(widget.appointment.patientId),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Paciente #${widget.appointment.patientId}',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      Text(
                        appointmentLabel(widget.appointment.start),
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          Text(
            'Resultado de la cita',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 12),
          ...[
            (
              'COMPLETED',
              'Atención completada',
              'La sesión se realizó con normalidad.',
            ),
            (
              'NO_SHOW',
              'Paciente no asistió',
              'Se registrará como inasistencia.',
            ),
            (
              'NOT_HELD',
              'Sesión no realizada',
              'Cancelación o dificultad técnica.',
            ),
          ].map((option) {
            final disabled =
                _working ||
                !widget.appointment.canRecordOutcome(
                  option.$1,
                  widget.session,
                  DateTime.now(),
                );
            return Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Card(
                color: _outcome == option.$1
                    ? ClinicalColors.mint
                    : Colors.white,
                child: ListTile(
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 8,
                  ),
                  enabled: !disabled,
                  leading: Icon(
                    _outcome == option.$1
                        ? Icons.radio_button_checked
                        : Icons.radio_button_unchecked,
                    color: disabled
                        ? ClinicalColors.border
                        : ClinicalColors.teal,
                  ),
                  title: Text(
                    option.$2,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  subtitle: Text(option.$3),
                  onTap: disabled
                      ? null
                      : () => setState(() => _outcome = option.$1),
                ),
              ),
            );
          }),
          if (!canComplete)
            const Padding(
              padding: EdgeInsets.only(bottom: 16),
              child: Notice(
                'Para marcar una atención como completada, primero debes entrar a la sesión.',
                icon: Icons.info_outline,
              ),
            ),
          const Notice(
            'No registres notas clínicas aquí. Este resultado actualiza el estado de la cita y la elegibilidad de su reseña.',
            icon: Icons.shield_outlined,
          ),
        ],
      ),
    );
  }
}

class AuthorizedSummaryScreen extends StatefulWidget {
  const AuthorizedSummaryScreen({
    super.key,
    required this.controller,
    required this.appointment,
  });
  final ClinicalController controller;
  final Appointment appointment;
  @override
  State<AuthorizedSummaryScreen> createState() =>
      _AuthorizedSummaryScreenState();
}

class _AuthorizedSummaryScreenState extends State<AuthorizedSummaryScreen>
    with WidgetsBindingObserver {
  AuthorizedSummary? _summary;
  String? _error;
  bool _loading = false;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _load();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _load();
    } else if (mounted) {
      setState(() => _summary = null);
    }
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _summary = null;
      _error = null;
    });
    try {
      final result = await widget.controller.agenda.repository.summary(
        widget.appointment.id,
      );
      if (mounted) setState(() => _summary = result);
    } on ApiException catch (e) {
      if (mounted) {
        setState(
          () => _error = e.status == 403
              ? 'El paciente no ha autorizado este contexto o revocó el permiso. Su diario permanece privado.'
              : e.status == 404
              ? 'No hay un resumen disponible para esta cita.'
              : e.message,
        );
      }
    } catch (_) {
      if (mounted) {
        setState(
          () =>
              _error = 'No se pudo consultar el contexto. Vuelve a intentarlo.',
        );
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) => PageScaffold(
    title: 'Contexto autorizado',
    child: ListView(
      padding: const EdgeInsets.all(18),
      children: [
        const Notice(
          'Cada consulta comprueba el permiso vigente del paciente y queda registrada. Este resumen no es un diagnóstico.',
        ),
        const SizedBox(height: 22),
        if (_loading) const Center(child: CircularProgressIndicator()),
        if (_error != null)
          EmptyState(
            'Contexto no disponible',
            _error!,
            icon: Icons.lock_outline,
            action: OutlinedButton(
              onPressed: _load,
              child: const Text('Volver a consultar'),
            ),
          ),
        if (_summary case final summary?) ...[
          ClinicalHeading(
            'Resumen emocional compartido',
            '${summary.from} – ${summary.to}',
          ),
          const SizedBox(height: 18),
          ClinicalCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Síntesis',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 12),
                Text(summary.narrative),
                const SizedBox(height: 18),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: summary.emotions
                      .map((e) => StatusBadge(e))
                      .toList(),
                ),
              ],
            ),
          ),
          if (summary.triggers.isNotEmpty) ...[
            const SizedBox(height: 18),
            ClinicalCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Situaciones mencionadas',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 10),
                  ...summary.triggers.map(
                    (t) => Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Text('• $t'),
                    ),
                  ),
                ],
              ),
            ),
          ],
          if (summary.highlights.isNotEmpty) ...[
            const SizedBox(height: 18),
            ...summary.highlights.map(
              (t) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: ClinicalCard(child: Text(t)),
              ),
            ),
          ],
        ],
      ],
    ),
  );
}
