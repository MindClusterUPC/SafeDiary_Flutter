import 'package:flutter/material.dart';

import 'package:safediary_clinical/app/clinical_controller.dart';
import 'package:safediary_clinical/shared/domain/models/clinical_models.dart';
import 'package:safediary_clinical/shared/presentation/components/availability_editor.dart';
import 'package:safediary_clinical/shared/presentation/components/components.dart';

class AvailabilityScreen extends StatefulWidget {
  const AvailabilityScreen({super.key, required this.controller});
  final ClinicalController controller;
  @override
  State<AvailabilityScreen> createState() => _AvailabilityScreenState();
}

class _AvailabilityScreenState extends State<AvailabilityScreen> {
  List<Json> _windows = [];
  bool _working = false;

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
        const SizedBox(height: 18),
        const Notice(
          'Esta lista reemplaza tu disponibilidad semanal anterior al guardar. Agrega todos los días que quieras ofrecer.',
          icon: Icons.schedule,
        ),
        const SizedBox(height: 18),
        AvailabilityEditor(
          windows: _windows,
          enabled: !_working,
          onChanged: (next) => setState(() => _windows = next),
        ),
      ],
    ),
  );
}
