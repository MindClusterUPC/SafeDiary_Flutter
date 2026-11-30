import 'package:flutter/material.dart';

import 'package:safediary_clinical/shared/domain/models/clinical_models.dart';
import 'package:safediary_clinical/shared/presentation/components/components.dart';
import 'package:safediary_clinical/shared/presentation/theme.dart';

/// Shared visual editor for weekly psychologist availability windows.
class AvailabilityEditor extends StatefulWidget {
  const AvailabilityEditor({
    super.key,
    required this.windows,
    required this.onChanged,
    this.enabled = true,
  });

  final List<Json> windows;
  final ValueChanged<List<Json>> onChanged;
  final bool enabled;

  static const days = [
    'MONDAY',
    'TUESDAY',
    'WEDNESDAY',
    'THURSDAY',
    'FRIDAY',
    'SATURDAY',
    'SUNDAY',
  ];

  static const shortLabels = ['L', 'M', 'X', 'J', 'V', 'S', 'D'];

  static const fullLabels = [
    'Lunes',
    'Martes',
    'Miércoles',
    'Jueves',
    'Viernes',
    'Sábado',
    'Domingo',
  ];

  @override
  State<AvailabilityEditor> createState() => _AvailabilityEditorState();
}

class _AvailabilityEditorState extends State<AvailabilityEditor> {
  int _day = 0;
  TimeOfDay _start = const TimeOfDay(hour: 9, minute: 0),
      _end = const TimeOfDay(hour: 13, minute: 0);
  String? _error;

  String _time(TimeOfDay t) =>
      '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

  bool _overlaps(List<Json> items, String day, String start, String end) =>
      items.any(
        (w) =>
            w['dayOfWeek'] == day &&
            start.compareTo(w['endTime'] as String) < 0 &&
            end.compareTo(w['startTime'] as String) > 0,
      );

  List<Json> _sorted(List<Json> items) {
    final copy = items.map((e) => Map<String, dynamic>.from(e)).toList();
    copy.sort((a, b) {
      final dayCmp = AvailabilityEditor.days
          .indexOf(a['dayOfWeek'] as String)
          .compareTo(
            AvailabilityEditor.days.indexOf(b['dayOfWeek'] as String),
          );
      if (dayCmp != 0) return dayCmp;
      return (a['startTime'] as String).compareTo(b['startTime'] as String);
    });
    return copy;
  }

  void _add() {
    final start = _time(_start), end = _time(_end);
    if (end.compareTo(start) <= 0) {
      setState(() => _error = 'La hora final debe ser posterior al inicio.');
      return;
    }
    if (widget.windows.length >= 50) {
      setState(() => _error = 'Puedes configurar hasta 50 franjas semanales.');
      return;
    }
    if (_overlaps(widget.windows, AvailabilityEditor.days[_day], start, end)) {
      setState(() => _error = 'Este horario se cruza con otro del mismo día.');
      return;
    }
    setState(() => _error = null);
    widget.onChanged(
      _sorted([
        ...widget.windows,
        {
          'dayOfWeek': AvailabilityEditor.days[_day],
          'startTime': start,
          'endTime': end,
        },
      ]),
    );
  }

  void _applyPreset(List<Json> preset) {
    setState(() => _error = null);
    widget.onChanged(_sorted(preset));
  }

  List<Json> _weekdayPreset(List<(String, String)> ranges) => [
    for (var d = 0; d < 5; d++)
      for (final (start, end) in ranges)
        {
          'dayOfWeek': AvailabilityEditor.days[d],
          'startTime': start,
          'endTime': end,
        },
  ];

  void _copySelectedDayToWeekdays() {
    final selectedDay = AvailabilityEditor.days[_day];
    final source = widget.windows
        .where((w) => w['dayOfWeek'] == selectedDay)
        .map((e) => Map<String, dynamic>.from(e))
        .toList();
    if (source.isEmpty) return;

    final next = widget.windows
        .where((w) {
          final idx = AvailabilityEditor.days.indexOf(w['dayOfWeek'] as String);
          return idx >= 5 || idx == _day;
        })
        .map((e) => Map<String, dynamic>.from(e))
        .toList();

    for (var d = 0; d < 5; d++) {
      if (d == _day) continue;
      for (final slot in source) {
        if (next.length >= 50) break;
        next.add({
          'dayOfWeek': AvailabilityEditor.days[d],
          'startTime': slot['startTime'],
          'endTime': slot['endTime'],
        });
      }
    }
    setState(() => _error = null);
    widget.onChanged(_sorted(next));
  }

  void _removeWindow(Json target) {
    final next = widget.windows
        .map((e) => Map<String, dynamic>.from(e))
        .toList();
    final index = next.indexWhere(
      (w) =>
          w['dayOfWeek'] == target['dayOfWeek'] &&
          w['startTime'] == target['startTime'] &&
          w['endTime'] == target['endTime'],
    );
    if (index >= 0) {
      next.removeAt(index);
      widget.onChanged(next);
    }
  }

  @override
  Widget build(BuildContext context) {
    final selectedCode = AvailabilityEditor.days[_day];
    final selectedHasSlots = widget.windows.any(
      (w) => w['dayOfWeek'] == selectedCode,
    );
    final configuredDays = widget.windows
        .map((w) => w['dayOfWeek'] as String)
        .toSet()
        .length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          'PLANTILLAS RÁPIDAS',
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.6,
            color: ClinicalColors.teal,
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            ActionChip(
              key: const Key('preset-lv-morning'),
              avatar: const Icon(Icons.wb_sunny_outlined, size: 16),
              label: const Text('L–V Mañanas (09:00–13:00)'),
              onPressed: widget.enabled
                  ? () => _applyPreset(_weekdayPreset([('09:00', '13:00')]))
                  : null,
            ),
            ActionChip(
              key: const Key('preset-lv-afternoon'),
              avatar: const Icon(Icons.nights_stay_outlined, size: 16),
              label: const Text('L–V Tardes (15:00–19:00)'),
              onPressed: widget.enabled
                  ? () => _applyPreset(_weekdayPreset([('15:00', '19:00')]))
                  : null,
            ),
            ActionChip(
              key: const Key('preset-lv-full'),
              avatar: const Icon(Icons.calendar_view_week_outlined, size: 16),
              label: const Text('L–V Completo'),
              onPressed: widget.enabled
                  ? () => _applyPreset(
                      _weekdayPreset([('09:00', '13:00'), ('15:00', '19:00')]),
                    )
                  : null,
            ),
            ActionChip(
              key: const Key('preset-saturday'),
              avatar: const Icon(Icons.weekend_outlined, size: 16),
              label: const Text('Sábados (09:00–13:00)'),
              onPressed: widget.enabled
                  ? () {
                      final next = [
                        ...widget.windows.where(
                          (w) => w['dayOfWeek'] != 'SATURDAY',
                        ),
                        {
                          'dayOfWeek': 'SATURDAY',
                          'startTime': '09:00',
                          'endTime': '13:00',
                        },
                      ];
                      _applyPreset(next);
                    }
                  : null,
            ),
          ],
        ),
        const SizedBox(height: 16),
        ClinicalCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'SELECCIONA EL DÍA',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.5,
                  color: ClinicalColors.secondary,
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: List.generate(7, (index) {
                  final active = _day == index;
                  final hasSlots = widget.windows.any(
                    (w) => w['dayOfWeek'] == AvailabilityEditor.days[index],
                  );
                  return Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 2),
                      child: Semantics(
                        selected: active,
                        label: AvailabilityEditor.fullLabels[index],
                        child: InkWell(
                          key: Key('availability-day-$index'),
                          borderRadius: BorderRadius.circular(14),
                          onTap: widget.enabled
                              ? () => setState(() {
                                  _day = index;
                                  _error = null;
                                })
                              : null,
                          child: Container(
                            padding: const EdgeInsets.symmetric(vertical: 10),
                            decoration: BoxDecoration(
                              color: active
                                  ? ClinicalColors.navy
                                  : ClinicalColors.soft,
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: Column(
                              children: [
                                Text(
                                  AvailabilityEditor.shortLabels[index],
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                    color: active
                                        ? Colors.white
                                        : ClinicalColors.navy,
                                  ),
                                ),
                                const SizedBox(height: 5),
                                Icon(
                                  Icons.circle,
                                  size: 6,
                                  color: hasSlots
                                      ? (active
                                            ? const Color(0xFF99E5D5)
                                            : ClinicalColors.teal)
                                      : Colors.transparent,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  );
                }),
              ),
              const SizedBox(height: 12),
              Text(
                'Franja para ${AvailabilityEditor.fullLabels[_day]}',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      icon: const Icon(Icons.access_time),
                      label: Text('De ${_time(_start)}'),
                      onPressed: !widget.enabled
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
                      onPressed: !widget.enabled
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
                  padding: const EdgeInsets.only(top: 10),
                  child: Text(
                    _error!,
                    style: const TextStyle(color: ClinicalColors.error),
                  ),
                ),
              const SizedBox(height: 12),
              FilledButton.tonalIcon(
                key: const Key('availability-add-slot'),
                onPressed: !widget.enabled || widget.windows.length >= 50
                    ? null
                    : _add,
                icon: const Icon(Icons.add),
                label: const Text('Agregar franja'),
              ),
              if (selectedHasSlots) ...[
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  onPressed: widget.enabled ? _copySelectedDayToWeekdays : null,
                  icon: const Icon(Icons.copy_all_outlined, size: 18),
                  label: const Text('Copiar día a L–V'),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 20),
        Row(
          children: [
            Expanded(
              child: Text(
                'Tu nueva semana',
                style: Theme.of(context).textTheme.titleLarge,
              ),
            ),
            StatusBadge(
              '${widget.windows.length} ${widget.windows.length == 1 ? 'franja' : 'franjas'} · $configuredDays d',
            ),
          ],
        ),
        const SizedBox(height: 12),
        if (widget.windows.isEmpty)
          const EmptyState(
            'Agrega tu primer horario',
            'Usa una plantilla rápida arriba o agrega franjas por día.',
          ),
        ...widget.windows.map(
          (slot) => Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: ClinicalCard(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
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
                          AvailabilityEditor.fullLabels[AvailabilityEditor.days
                              .indexOf(slot['dayOfWeek'] as String)],
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        Text(
                          '${slot['startTime']} – ${slot['endTime']}',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Quitar horario',
                    onPressed: widget.enabled
                        ? () => _removeWindow(slot)
                        : null,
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
    );
  }
}
