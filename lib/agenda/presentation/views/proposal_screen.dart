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

class _ProposalScreenState extends State<ProposalScreen> {
  DateTime _day = limaToday();
  List<BookableSlot> _slots = [];
  BookableSlot? _selected;
  bool _loading = false, _working = false;
  String? _error;
  int _loadId = 0;
  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final clinician = widget.controller.profile?.id;
    if (clinician == null) return;
    final id = ++_loadId;
    setState(() {
      _loading = true;
      _error = null;
      _selected = null;
    });
    try {
      final slots = await widget.controller.agenda.repository.slots(
        clinician,
        _day,
      );
      if (mounted && id == _loadId) setState(() => _slots = slots);
    } catch (e) {
      if (mounted && id == _loadId) {
        setState(
          () => _error = 'No se pudieron consultar los horarios. Revisa tu conexión y el estado de publicación de tu perfil.',
        );
      }
    } finally {
      if (mounted && id == _loadId) setState(() => _loading = false);
    }
  }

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
  Widget build(BuildContext context) => PageScaffold(
    title: 'Proponer horario',
    bottom: FilledButton.icon(
      onPressed: _selected == null || _working || _loading ? null : _propose,
      icon: const Icon(Icons.send_outlined),
      label: Text(
        _working
            ? 'Enviando…'
            : _selected == null
            ? 'Selecciona un horario libre'
            : 'Proponer ${hourLabel(_selected!.start)}',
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
                onPressed: _working
                    ? null
                    : () async {
                        final date = await showDatePicker(
                          context: context,
                          initialDate: _day,
                          firstDate: limaToday(),
                          lastDate: limaToday().add(const Duration(days: 365)),
                        );
                        if (date != null) {
                          setState(() => _day = date);
                          await _load();
                        }
                      },
                icon: const Icon(Icons.edit_calendar_outlined),
              ),
            ],
          ),
        ),
        const SizedBox(height: 22),
        Text(
          'Horarios disponibles',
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
                children: _slots.map((slot) {
                  final selected = _selected?.start == slot.start;
                  return SizedBox(
                    width:
                        (constraints.maxWidth - 10 * (columns - 1)) / columns,
                    child: Semantics(
                      selected: selected,
                      child: Material(
                        color: selected
                            ? ClinicalColors.teal
                            : slot.free
                            ? Colors.white
                            : ClinicalColors.soft,
                        borderRadius: BorderRadius.circular(14),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(14),
                          onTap: slot.free && !_working
                              ? () => setState(() => _selected = slot)
                              : null,
                          child: Container(
                            padding: const EdgeInsets.all(13),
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
                                        : ClinicalColors.navy,
                                  ),
                                ),
                                const SizedBox(height: 5),
                                Text(
                                  selected
                                      ? 'Seleccionado ✓'
                                      : statusLabel(slot.availability),
                                  style: TextStyle(
                                    fontSize: 11,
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
          'La propuesta aparecerá en el chat. El horario se retiene cuando el paciente lo acepta; la cita se confirma después del pago aprobado.',
          icon: Icons.info_outline,
        ),
      ],
    ),
  );
}
