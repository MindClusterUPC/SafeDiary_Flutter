import 'package:flutter/material.dart';

import 'package:safediary_clinical/app/clinical_controller.dart';
import 'package:safediary_clinical/shared/domain/models/clinical_models.dart';
import 'package:safediary_clinical/shared/presentation/components/components.dart';
import 'package:safediary_clinical/shared/presentation/theme.dart';

class AvailabilityScreen extends StatefulWidget {
  const AvailabilityScreen({super.key, required this.controller});
  final ClinicalController controller;
  @override
  State<AvailabilityScreen> createState() => _AvailabilityScreenState();
}

class _AvailabilityScreenState extends State<AvailabilityScreen> {
  final List<Json> _windows = [];
  static const _days = [
    'MONDAY',
    'TUESDAY',
    'WEDNESDAY',
    'THURSDAY',
    'FRIDAY',
    'SATURDAY',
    'SUNDAY',
  ];
  static const _labels = [
    'Lunes',
    'Martes',
    'Miércoles',
    'Jueves',
    'Viernes',
    'Sábado',
    'Domingo',
  ];
  int _day = 0;
  TimeOfDay _start = const TimeOfDay(hour: 9, minute: 0),
      _end = const TimeOfDay(hour: 12, minute: 0);
  bool _working = false;
  String? _error;
  String _time(TimeOfDay t) =>
      '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';
  void _add() {
    final start = _time(_start), end = _time(_end);
    if (end.compareTo(start) <= 0) {
      setState(() => _error = 'La hora final debe ser posterior al inicio.');
      return;
    }
    if (_windows.any(
      (w) =>
          w['dayOfWeek'] == _days[_day] &&
          start.compareTo(w['endTime'] as String) < 0 &&
          end.compareTo(w['startTime'] as String) > 0,
    )) {
      setState(() => _error = 'Este horario se cruza con otro del mismo día.');
      return;
    }
    setState(() {
      _error = null;
      _windows.add({
        'dayOfWeek': _days[_day],
        'startTime': start,
        'endTime': end,
      });
    });
  }

  Future<void> _save() async {
    if (!await confirmAction(
      context,
      '¿Guardar la nueva disponibilidad?',
      'Se reemplazarán todos tus horarios semanales por los ${_windows.length} intervalos de esta lista. Las citas confirmadas se conservan.',
      confirm: 'Guardar horarios',
    )) {
      return;
    }
    if (!mounted) return;
    setState(() => _working = true);
    try {
      await widget.controller.agenda.repository.saveAvailability(_windows);
      await widget.controller.refresh();
      if (mounted) {
        showMessage(context, 'Disponibilidad guardada.');
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) showError(context, e);
    } finally {
      if (mounted) setState(() => _working = false);
    }
  }

  @override
  Widget build(BuildContext context) => PageScaffold(
    title: 'Disponibilidad semanal',
    bottom: FilledButton(
      onPressed: _working || _windows.isEmpty ? null : _save,
      child: Text(_working ? 'Guardando…' : 'Guardar disponibilidad'),
    ),
    child: ListView(
      padding: const EdgeInsets.all(18),
      children: [
        const ClinicalHeading(
          'Haz espacio para acompañar',
          'Define tu semana completa en hora de Lima.',
        ),
        const SizedBox(height: 20),
        const Notice(
          'Esta lista es una nueva configuración: al guardar reemplaza tu disponibilidad semanal anterior. Agrega todos los días que quieras ofrecer.',
          icon: Icons.schedule,
        ),
        const SizedBox(height: 20),
        ClinicalCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              DropdownButtonFormField<int>(
                initialValue: _day,
                decoration: const InputDecoration(labelText: 'Día'),
                items: List.generate(
                  7,
                  (i) => DropdownMenuItem(value: i, child: Text(_labels[i])),
                ),
                onChanged: _working ? null : (v) => setState(() => _day = v!),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      icon: const Icon(Icons.access_time),
                      label: Text('De ${_time(_start)}'),
                      onPressed: _working
                          ? null
                          : () async {
                              final time = await showTimePicker(
                                context: context,
                                initialTime: _start,
                              );
                              if (time != null) setState(() => _start = time);
                            },
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton.icon(
                      icon: const Icon(Icons.access_time),
                      label: Text('A ${_time(_end)}'),
                      onPressed: _working
                          ? null
                          : () async {
                              final time = await showTimePicker(
                                context: context,
                                initialTime: _end,
                              );
                              if (time != null) setState(() => _end = time);
                            },
                    ),
                  ),
                ],
              ),
              if (_error != null)
                Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: Text(
                    _error!,
                    style: const TextStyle(color: ClinicalColors.error),
                  ),
                ),
              const SizedBox(height: 14),
              FilledButton.tonalIcon(
                onPressed: _working || _windows.length >= 50 ? null : _add,
                icon: const Icon(Icons.add),
                label: const Text('Agregar horario'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 22),
        Text('Tu nueva semana', style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 12),
        if (_windows.isEmpty)
          const EmptyState(
            'Agrega tu primer horario',
            'Puedes añadir varios intervalos para un mismo día.',
          ),
        ..._windows.asMap().entries.map(
          (entry) => Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: ClinicalCard(
              child: Row(
                children: [
                  const Icon(
                    Icons.event_available_outlined,
                    color: ClinicalColors.teal,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _labels[_days.indexOf(
                            entry.value['dayOfWeek'] as String,
                          )],
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        Text(
                          '${entry.value['startTime']} – ${entry.value['endTime']}',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Quitar horario',
                    onPressed: _working
                        ? null
                        : () => setState(() => _windows.removeAt(entry.key)),
                    icon: const Icon(
                      Icons.delete_outline,
                      color: ClinicalColors.error,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    ),
  );
}
