import 'dart:async';

import 'package:flutter/material.dart';

import 'package:safediary_clinical/agenda/domain/models/agenda_models.dart';
import 'package:safediary_clinical/agenda/presentation/components/appointment_tile.dart';
import 'package:safediary_clinical/agenda/presentation/views/appointment_screen.dart';
import 'package:safediary_clinical/agenda/presentation/views/proposal_screen.dart';
import 'package:safediary_clinical/app/clinical_controller.dart';
import 'package:safediary_clinical/patients/domain/models/patients_models.dart';
import 'package:safediary_clinical/shared/domain/services/agenda_time.dart';
import 'package:safediary_clinical/shared/presentation/components/components.dart';
import 'package:safediary_clinical/shared/presentation/theme.dart';
import 'package:safediary_clinical/shared/presentation/views/authorized_context_screen.dart';

class ChatScreen extends StatefulWidget {
  const ChatScreen({
    super.key,
    required this.controller,
    required this.request,
  });
  final ClinicalController controller;
  final ContactRequest request;
  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> with WidgetsBindingObserver {
  final _message = TextEditingController(), _scroll = ScrollController();
  List<CoordinationMessage> _messages = [];
  bool _loading = false, _working = false;
  String? _error;
  Timer? _timer;
  ContactRequest get _request =>
      widget.controller.patients.contactById(widget.request.id) ??
      widget.request;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _load();
    _startTimer();
  }

  void _startTimer() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 8), (_) {
      if (mounted && ModalRoute.of(context)?.isCurrent == true && !_working) {
        _load(silent: true);
      }
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _load(silent: true);
      _startTimer();
    } else {
      _timer?.cancel();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _timer?.cancel();
    _message.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _toEnd() => WidgetsBinding.instance.addPostFrameCallback((_) {
    if (mounted && _scroll.hasClients) {
      _scroll.jumpTo(_scroll.position.maxScrollExtent);
    }
  });
  Future<void> _load({bool silent = false, bool forceScroll = false}) async {
    if (_loading) return;
    final wasNearEnd =
        !_scroll.hasClients || _scroll.position.extentAfter < 100;
    _loading = true;
    if (!silent && mounted) setState(() => _error = null);
    try {
      final messages = await widget.controller.patients.repository.messages(
        widget.request.id,
      );
      await widget.controller.refresh(silent: true);
      if (!mounted) return;
      final changed = messages.lastOrNull?.id != _messages.lastOrNull?.id;
      setState(() {
        _messages = messages;
        _error = null;
      });
      if (forceScroll || changed && wasNearEnd) _toEnd();
    } catch (e) {
      if (mounted && !silent) {
        setState(
          () => _error =
              'No pudimos cargar la conversación. Vuelve a intentarlo.',
        );
      }
    } finally {
      _loading = false;
      if (mounted) setState(() {});
    }
  }

  Future<void> _send() async {
    if (_working || _message.text.trim().isEmpty) return;
    setState(() => _working = true);
    try {
      await widget.controller.patients.repository.sendMessage(
        _request.id,
        _message.text,
      );
      if (!mounted) return;
      _message.clear();
      await _load(forceScroll: true);
    } catch (e) {
      if (mounted) showError(context, e);
    } finally {
      if (mounted) setState(() => _working = false);
    }
  }

  Future<void> _decide(bool accept) async {
    if (!accept &&
        !await confirmAction(
          context,
          '¿Rechazar solicitud?',
          'Se cerrará esta solicitud sin crear una cita ni un cobro.',
          confirm: 'Rechazar',
          destructive: true,
        )) {
      return;
    }
    if (!mounted) return;
    setState(() => _working = true);
    try {
      await widget.controller.patients.repository.decideContact(
        _request.id,
        accept,
      );
      await _load();
    } catch (e) {
      if (mounted) showError(context, e);
    } finally {
      if (mounted) setState(() => _working = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    final related = c.agenda.forContact(_request.id);
    final proposal = related.where((a) => a.status == 'REQUESTED').firstOrNull;
    final booked = related
        .where((a) => a.status == 'HELD' || a.confirmed)
        .firstOrNull;
    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Chat de coordinación',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
            ),
            Text(
              _request.patientLabel,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
        actions: [
          IconButton(
            key: const Key('chat-clinical-context'),
            tooltip: 'Ver perfil IA y diario compartido',
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute<void>(
                builder: (_) => AuthorizedClinicalContextScreen(
                  controller: widget.controller,
                  patientId: _request.patientId,
                ),
              ),
            ),
            icon: const Icon(Icons.psychology_outlined),
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(16, 8, 16, 12),
              child: Notice(
                'Solo tú y el paciente ven esta conversación. Puedes abrir su perfil IA y diario arriba si te dio permiso.',
              ),
            ),
            if (_loading && _messages.isEmpty)
              const LinearProgressIndicator(minHeight: 2),
            Expanded(
              child: ListView(
                controller: _scroll,
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                children: [
                  if (_error != null)
                    EmptyState(
                      'Conversación no disponible',
                      _error!,
                      action: OutlinedButton(
                        onPressed: _load,
                        child: const Text('Reintentar'),
                      ),
                    ),
                  if (_request.status == 'PENDING') ...[
                    ClinicalCard(
                      color: ClinicalColors.soft,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const StatusBadge('NUEVA SOLICITUD'),
                          const SizedBox(height: 10),
                          const Text(
                            'Al responder o proponer un horario abres el contacto. Todavía no se reserva una cita.',
                          ),
                          const SizedBox(height: 14),
                          Row(
                            children: [
                              Expanded(
                                child: OutlinedButton(
                                  onPressed: _working
                                      ? null
                                      : () => _decide(false),
                                  child: const Text('Rechazar'),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: FilledButton(
                                  onPressed: _working
                                      ? null
                                      : () => _decide(true),
                                  child: const Text('Aceptar'),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 18),
                  ],
                  ..._messages.map((message) {
                    final mine = message.senderId == c.user?.accountId;
                    return Align(
                      alignment: mine
                          ? Alignment.centerRight
                          : Alignment.centerLeft,
                      child: Container(
                        constraints: BoxConstraints(
                          maxWidth: MediaQuery.sizeOf(context).width * .82,
                        ),
                        margin: const EdgeInsets.only(bottom: 14),
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: mine ? ClinicalColors.navy : Colors.white,
                          border: mine
                              ? null
                              : Border.all(color: ClinicalColors.border),
                          borderRadius: BorderRadius.only(
                            topLeft: const Radius.circular(18),
                            topRight: const Radius.circular(18),
                            bottomLeft: Radius.circular(mine ? 18 : 5),
                            bottomRight: Radius.circular(mine ? 5 : 18),
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              message.body,
                              style: TextStyle(
                                color: mine
                                    ? Colors.white
                                    : ClinicalColors.text,
                                height: 1.45,
                              ),
                            ),
                            const SizedBox(height: 5),
                            Text(
                              hourLabel(message.sentAt),
                              style: TextStyle(
                                fontSize: 10,
                                color: mine
                                    ? Colors.white70
                                    : ClinicalColors.secondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }),
                  if (proposal != null)
                    ClinicalCard(
                      color: ClinicalColors.soft,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          StatusBadge.forStatus(proposal.status),
                          const SizedBox(height: 12),
                          Text(
                            appointmentLabel(proposal.start),
                            style: Theme.of(context).textTheme.titleLarge,
                          ),
                          const SizedBox(height: 6),
                          Text(
                            '${proposal.minutes} minutos · ${money(proposal.amount, proposal.currency)}',
                          ),
                          const SizedBox(height: 10),
                          const Text(
                            'Esperando la aceptación del paciente. Aún no hay reserva ni cobro.',
                            style: TextStyle(
                              fontSize: 12,
                              color: ClinicalColors.secondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  if (booked != null) ...[
                    const SizedBox(height: 12),
                    AppointmentTile(
                      booked,
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute<void>(
                          builder: (_) => AppointmentScreen(
                            controller: c,
                            appointment: booked,
                          ),
                        ),
                      ),
                    ),
                  ],
                  if (!_request.isOpen)
                    Padding(
                      padding: const EdgeInsets.only(top: 12),
                      child: Notice(
                        'Esta conversación está ${_request.status == 'REJECTED' ? 'rechazada' : 'cerrada'}.',
                        icon: Icons.info_outline,
                      ),
                    ),
                ],
              ),
            ),
            // Keep scheduling actions anchored to the composer while messages scroll.
            if (_request.isOpen)
              Container(
                decoration: const BoxDecoration(
                  color: ClinicalColors.background,
                  border: Border(top: BorderSide(color: ClinicalColors.border)),
                ),
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (booked == null) ...[
                      FilledButton.icon(
                        key: const Key('chat-propose'),
                        onPressed:
                            _working ||
                                c.profile?.approved != true ||
                                c.profile?.published != true
                            ? null
                            : () async {
                                await Navigator.push(
                                  context,
                                  MaterialPageRoute<Appointment>(
                                    builder: (_) => ProposalScreen(
                                      controller: c,
                                      request: _request,
                                    ),
                                  ),
                                );
                                if (mounted) {
                                  _load(silent: true, forceScroll: true);
                                }
                              },
                        icon: const Icon(Icons.event_available_outlined),
                        label: Text(
                          proposal == null
                              ? 'Proponer horario'
                              : 'Proponer otro horario',
                        ),
                      ),
                      const SizedBox(height: 12),
                    ],
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Expanded(
                          child: TextField(
                            key: const Key('chat-message'),
                            controller: _message,
                            enabled: !_working,
                            maxLines: 4,
                            minLines: 1,
                            maxLength: 500,
                            onChanged: (_) => setState(() {}),
                            decoration: const InputDecoration(
                              hintText: 'Escribe un mensaje…',
                              counterText: '',
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Padding(
                          padding: const EdgeInsets.only(bottom: 3),
                          child: IconButton.filled(
                            tooltip: 'Enviar mensaje',
                            key: const Key('chat-send'),
                            style: IconButton.styleFrom(
                              backgroundColor: ClinicalColors.teal,
                              minimumSize: const Size(48, 48),
                            ),
                            onPressed: _working || _message.text.trim().isEmpty
                                ? null
                                : _send,
                            icon: _working
                                ? const SizedBox.square(
                                    dimension: 20,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Colors.white,
                                    ),
                                  )
                                : const Icon(Icons.send_outlined),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}
