import 'dart:async';

import 'package:flutter/material.dart';
import 'package:safediary_clinical/agenda/domain/models/agenda_models.dart';
import 'package:safediary_clinical/app/clinical_controller.dart';
import 'package:safediary_clinical/patients/domain/models/patients_models.dart';
import 'package:safediary_clinical/shared/domain/services/agenda_time.dart';
import 'package:safediary_clinical/shared/presentation/components/components.dart';
import 'package:safediary_clinical/shared/presentation/theme.dart';

class ProposalScreen extends StatefulWidget {
  const ProposalScreen({
    super.key,
    required this.controller,
    required this.request,
  });
  final ClinicalController controller;
  final ContactRequest request;
  @override
  State<ProposalScreen> createState() => _ProposalScreenState();
}

class _ProposalScreenState extends State<ProposalScreen>
    with WidgetsBindingObserver {
  DateTime _day = limaToday();
  List<BookableSlot> _slots = [];
  BookableSlot? _selected;
  bool _loading = false, _working = false;
  String? _error, _selectionError;
  int _loadId = 0;
  Timer? _timer;
  @override
  void initState() {
    super.initState();
    final agendaDay = widget.controller.agenda.selectedDay;
    if (agendaDay.isAfter(_day)) _day = agendaDay;
    WidgetsBinding.instance.addObserver(this);
    _load();
    _startUpdates();
  }

  void _startUpdates() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 15), (_) {
      if (mounted && !_working && ModalRoute.of(context)?.isCurrent == true) {
        _load(preserve: true, silent: true);
      }
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _load(preserve: true);
      _startUpdates();
    } else {
      _timer?.cancel();
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  Future<void> _load({bool preserve = false, bool silent = false}) async {
    if (silent && _loading) return;
    final clinician = widget.controller.profile?.id;
    if (clinician == null) return;
    final id = ++_loadId;
    final selected = preserve ? _selected : null;
    setState(() {
      _loading = !silent;
      _error = null;
      if (!preserve) {
        _selected = null;
        _selectionError = null;
      }
    });
    try {
      final slots = await widget.controller.agenda.repository.slots(
        clinician,
        _day,
      );
      if (mounted && id == _loadId) {
        final fresh = slots
            .where((s) => s.start == selected?.start && s.free)
            .firstOrNull;
        setState(() {
          _slots = slots;
          _selected = fresh;
          if (selected != null && fresh == null) {
            _selectionError = 'Ese rango ya no está libre. Elige otro horario.';
          }
        });
      }
    } catch (_) {
      if (mounted && id == _loadId) {
        setState(() {
          _error = 'No se pudieron consultar los horarios. Revisa tu conexión y tu disponibilidad.';
          _selected = null;
        });
      }
    } finally {
      if (mounted && id == _loadId) setState(() => _loading = false);
    }
  }

  Future<void> _pickDay() async {
    final date = await showDatePicker(
      context: context,
      initialDate: _day,
      firstDate: limaToday(),
      lastDate: limaToday().add(const Duration(days: 365)),
    );
    if (date != null && mounted) {
      setState(() => _day = date);
      await _load();
    }
  }

  Future<void> _pickTime() async {
    final first = _selected ?? _slots.where((s) => s.free).firstOrNull;
    final local = first == null ? null : inLima(first.start);
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(
        hour: local?.hour ?? 9,
        minute: local?.minute ?? 0,
      ),
      initialEntryMode: TimePickerEntryMode.input,
      helpText: 'ELIGE LA HORA DE INICIO',
    );
    if (time == null || !mounted) return;
    await _load(preserve: true);
    if (!mounted || _error != null) return;
    final start = limaInstant(_day, time.hour, time.minute);
    final slot = _slots.where((s) => s.start == start).firstOrNull;
    setState(() {
      _selected = slot?.free == true ? slot : null;
      _selectionError = slot == null
          ? 'La consulta completa debe estar dentro de tu disponibilidad. Puedes modificarla desde Agenda.'
          : !slot.free
          ? 'Ese rango está ocupado, reservado o ya no admite nuevas citas. Elige otra hora.'
          : null;
    });
  }

  String _slotStatus(BookableSlot slot) => switch (slot.availability) {
    'FREE' => 'Libre',
    'HELD' => 'Reservado',
    'CONFIRMED' => 'Ocupado',
    _ => 'No disponible',
  };
  Future<void> _propose() async {
    final slot = _selected;
    if (slot == null) return;
    final rate = widget.controller.profile!.rate;
    if (!await confirmAction(
      context,
      '¿Enviar esta propuesta?',
      '${widget.request.patientLabel}\n${fullDay(_day)} · ${hourLabel(slot.start)}\n${rate.minutes} minutos · ${money(rate.amount, rate.currency)}\n\nNo se reservará el horario ni se hará un cobro.',
      confirm: 'Enviar propuesta',
    )) {
      return;
    }
    if (!mounted) return;
    setState(() => _working = true);
    try {
      final appointment = await widget.controller.agenda.repository.propose(
        widget.request.id,
        slot.start,
      );
      await widget.controller.refresh();
      if (mounted) {
        showMessage(context, 'Propuesta enviada al paciente.');
        Navigator.pop(context, appointment);
      }
    } catch (e) {
      if (mounted) {
        showError(context, e);
        await _load();
      }
    } finally {
      if (mounted) setState(() => _working = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final suggested = _slots
        .where(
          (s) =>
              inLima(s.start).minute % 15 == 0 || s.start == _selected?.start,
        )
        .toList();
    return PageScaffold(
      title: 'Proponer horario',
      bottom: FilledButton.icon(
        key: const Key('proposal-send'),
        onPressed: _selected == null || _working || _loading || _error != null
            ? null
            : _propose,
        icon: const Icon(Icons.send_outlined),
        label: Text(
          _working
              ? 'Enviando…'
              : _selected == null
              ? 'Selecciona un horario libre'
              : 'Proponer ${hourLabel(_selected!.start)} – ${hourLabel(_selected!.end)}',
        ),
      ),
      child: ListView(
        padding: const EdgeInsets.all(18),
        children: [
          ClinicalHeading(
            'Encuentren un momento',
            'Coordina con ${widget.request.patientLabel.toLowerCase()}. Todos los horarios usan la hora de Lima.',
          ),
          const SizedBox(height: 20),
          ClinicalCard(
            child: Row(
              children: [
                const Icon(Icons.event_outlined, color: ClinicalColors.teal),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    fullDay(_day),
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                IconButton(
                  tooltip: 'Elegir día',
                  onPressed: _working ? null : _pickDay,
                  icon: const Icon(Icons.edit_calendar_outlined),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          OutlinedButton.icon(
            key: const Key('choose-time'),
            onPressed: _working || _loading || _error != null
                ? null
                : _pickTime,
            icon: const Icon(Icons.schedule),
            label: const Text('Elegir una hora'),
          ),
          const SizedBox(height: 8),
          Text(
            'Consulta de ${widget.controller.profile?.rate.minutes ?? 50} minutos. Puedes elegir la hora y los minutos dentro de tu disponibilidad.',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          if (_selectionError != null) ...[
            const SizedBox(height: 12),
            Notice(_selectionError!, error: true),
          ],
          if (_selected != null) ...[
            const SizedBox(height: 12),
            Notice(
              '${hourLabel(_selected!.start)} – ${hourLabel(_selected!.end)} · horario seleccionado',
              icon: Icons.check_circle_outline,
            ),
          ],
          const SizedBox(height: 22),
          Text(
            'Horarios sugeridos',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 14),
          if (_loading)
            const Center(
              child: Padding(
                padding: EdgeInsets.all(30),
                child: CircularProgressIndicator(),
              ),
            )
          else if (_error != null)
            EmptyState(
              'No se pudo cargar',
              _error!,
              action: OutlinedButton(
                onPressed: _load,
                child: const Text('Reintentar'),
              ),
            )
          else if (_slots.isEmpty)
            const EmptyState(
              'No hay horarios este día',
              'Elige otro día o configura tu disponibilidad desde la agenda.',
            )
          else
            LayoutBuilder(
              builder: (context, constraints) {
                final columns = constraints.maxWidth < 340 ? 2 : 3;
                return Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: suggested.map((slot) {
                    final selected = _selected?.start == slot.start;
                    return SizedBox(
                      width:
                          (constraints.maxWidth - 10 * (columns - 1)) / columns,
                      child: Semantics(
                        selected: selected,
                        button: true,
                        enabled: slot.free,
                        child: Material(
                          color: selected
                              ? ClinicalColors.teal
                              : slot.free
                              ? Colors.white
                              : ClinicalColors.soft,
                          borderRadius: BorderRadius.circular(14),
                          child: InkWell(
                            key: ValueKey('slot-${hourLabel(slot.start)}'),
                            borderRadius: BorderRadius.circular(14),
                            onTap: slot.free && !_working
                                ? () => setState(() {
                                    _selected = slot;
                                    _selectionError = null;
                                  })
                                : null,
                            child: Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                border: Border.all(
                                  color: selected
                                      ? ClinicalColors.teal
                                      : ClinicalColors.border,
                                ),
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    hourLabel(slot.start),
                                    style: TextStyle(
                                      fontSize: 17,
                                      fontWeight: FontWeight.w700,
                                      color: selected
                                          ? Colors.white
                                          : slot.free
                                          ? ClinicalColors.navy
                                          : ClinicalColors.secondary,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    'hasta ${hourLabel(slot.end)}',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: selected
                                          ? Colors.white70
                                          : ClinicalColors.secondary,
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    selected
                                        ? 'Seleccionado ✓'
                                        : _slotStatus(slot),
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: selected
                                          ? Colors.white
                                          : ClinicalColors.secondary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                );
              },
            ),
          const SizedBox(height: 24),
          const Notice(
            'La propuesta aparece en el chat. Al aceptarla el paciente, se bloquea todo el rango para evitar cruces. Durante las pruebas locales, la cita se confirma sin realizar un cobro.',
            icon: Icons.info_outline,
          ),
        ],
      ),
    );
  }
}
