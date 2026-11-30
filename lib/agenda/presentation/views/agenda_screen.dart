import 'package:flutter/material.dart';

import 'package:safediary_clinical/agenda/domain/models/agenda_models.dart';
import 'package:safediary_clinical/agenda/presentation/components/appointment_tile.dart';
import 'package:safediary_clinical/agenda/presentation/views/appointment_screen.dart';
import 'package:safediary_clinical/agenda/presentation/views/availability_screen.dart';
import 'package:safediary_clinical/app/clinical_controller.dart';
import 'package:safediary_clinical/patients/presentation/views/chat_screen.dart';
import 'package:safediary_clinical/shared/domain/services/agenda_time.dart';
import 'package:safediary_clinical/shared/presentation/components/components.dart';
import 'package:safediary_clinical/shared/presentation/theme.dart';

class AgendaScreen extends StatelessWidget {
  const AgendaScreen({super.key, required this.controller});
  final ClinicalController controller;
  Future<void> _pickDate(BuildContext context) async {
    final date = await showDatePicker(
      context: context,
      initialDate: controller.agenda.selectedDay,
      firstDate: limaToday().subtract(const Duration(days: 365)),
      lastDate: limaToday().add(const Duration(days: 365)),
    );
    if (date != null) await controller.agenda.selectDay(date);
  }

  @override
  Widget build(BuildContext context) {
    final date = controller.agenda.selectedDay;
    final monday = date.subtract(Duration(days: date.weekday - 1));
    final appointments = controller.agenda.dayAppointments;
    final confirmed = appointments.where((a) => a.confirmed).toList();
    final upcoming =
        controller.agenda.appointments
            .where((a) => a.confirmed && a.end.isAfter(DateTime.now()))
            .toList()
          ..sort((a, b) => a.start.compareTo(b.start));
    final next =
        confirmed.where((a) => a.end.isAfter(DateTime.now())).firstOrNull ??
        upcoming.firstOrNull;
    return RefreshIndicator(
      onRefresh: controller.agenda.refresh,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(18, 20, 18, 24),
        children: [
          if (controller.agenda.error != null) ...[
            Notice(controller.agenda.error!, error: true),
            const SizedBox(height: 16),
          ],
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: ClinicalHeading(
                  'Tu agenda, en calma',
                  fullDay(date),
                  eyebrow: 'AGENDA CLÍNICA',
                ),
              ),
              IconButton(
                tooltip: 'Elegir fecha',
                onPressed: () => _pickDate(context),
                icon: const Icon(Icons.date_range_outlined),
              ),
            ],
          ),
          const SizedBox(height: 22),
          Row(
            children: List.generate(7, (index) {
              final day = monday.add(Duration(days: index));
              final active = isoDay(day) == isoDay(date);
              final hasAppointments = controller.agenda.appointments.any(
                (a) => sameLimaDay(a.start, day),
              );
              return Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 2),
                  child: Semantics(
                    selected: active,
                    label: fullDay(day),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(16),
                      onTap: () => controller.agenda.selectDay(day),
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        decoration: BoxDecoration(
                          color: active
                              ? ClinicalColors.navy
                              : ClinicalColors.soft,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Column(
                          children: [
                            Text(
                              const ['L', 'M', 'X', 'J', 'V', 'S', 'D'][index],
                              style: TextStyle(
                                fontSize: 11,
                                color: active
                                    ? Colors.white70
                                    : ClinicalColors.secondary,
                              ),
                            ),
                            const SizedBox(height: 7),
                            Text(
                              '${day.day}',
                              style: TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.w700,
                                color: active
                                    ? Colors.white
                                    : ClinicalColors.navy,
                              ),
                            ),
                            const SizedBox(height: 7),
                            Icon(
                              Icons.circle,
                              size: 5,
                              color: hasAppointments
                                  ? active
                                        ? const Color(0xFF99E5D5)
                                        : ClinicalColors.teal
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
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: ClinicalColors.teal.withValues(alpha: 0.35),
                width: 1.5,
              ),
              boxShadow: [
                BoxShadow(
                  color: ClinicalColors.navy.withValues(alpha: 0.04),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: ClinicalColors.mint,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(
                        Icons.event_available_rounded,
                        color: ClinicalColors.teal,
                        size: 22,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Disponibilidad semanal',
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Configura tus días y horarios de atención (hora de Lima)',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                FilledButton.icon(
                  key: const Key('agenda-availability-cta'),
                  style: FilledButton.styleFrom(
                    backgroundColor: ClinicalColors.teal,
                  ),
                  onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute<void>(
                      builder: (_) =>
                          AvailabilityScreen(controller: controller),
                    ),
                  ),
                  icon: const Icon(Icons.edit_calendar_outlined, size: 18),
                  label: const Text('Configurar horarios'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          ClinicalCard(
            child: Row(
              children: [
                const CircleAvatar(
                  backgroundColor: ClinicalColors.blue,
                  child: Icon(
                    Icons.calendar_today_outlined,
                    color: ClinicalColors.navy,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${appointments.length} ${appointments.length == 1 ? 'cita' : 'citas'} en tu agenda',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 3),
                      Text(
                        '${confirmed.length} confirmadas · hora de Lima',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          if (next != null) ...[
            _NextAppointment(next, controller),
            const SizedBox(height: 24),
          ],
          Row(
            children: [
              Expanded(
                child: Text(
                  'Durante el día',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ),
              TextButton.icon(
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute<void>(
                    builder: (_) => AvailabilityScreen(controller: controller),
                  ),
                ),
                icon: const Icon(Icons.tune, size: 18),
                label: const Text('Disponibilidad'),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (appointments.isEmpty)
            const EmptyState(
              'Un espacio para organizarte',
              'No hay citas para este día. Revisa las solicitudes de tus pacientes o configura tu disponibilidad.',
            ),
          ...appointments.map(
            (a) => Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: AppointmentTile(
                a,
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute<void>(
                    builder: (_) => AppointmentScreen(
                      controller: controller,
                      appointment: a,
                    ),
                  ),
                ),
              ),
            ),
          ),
          if (controller.patients.pending.isNotEmpty) ...[
            const SizedBox(height: 24),
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Solicitudes por revisar',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ),
                StatusBadge('${controller.patients.pending.length} nuevas'),
              ],
            ),
            const SizedBox(height: 12),
            ...controller.patients.pending
                .take(3)
                .map(
                  (request) => Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: ClinicalCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              PatientAvatar(request.patientId),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  request.patientLabel,
                                  style: Theme.of(context)
                                      .textTheme
                                      .titleMedium,
                                ),
                              ),
                              StatusBadge.forStatus(request.status),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Text(
                            request.lastMessage?.body ??
                                'Nueva solicitud de contacto',
                            maxLines: 3,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                          const SizedBox(height: 14),
                          SizedBox(
                            width: double.infinity,
                            child: FilledButton.tonal(
                              onPressed: () => Navigator.push(
                                context,
                                MaterialPageRoute<void>(
                                  builder: (_) => ChatScreen(
                                    controller: controller,
                                    request: request,
                                  ),
                                ),
                              ),
                              child: const Text('Revisar solicitud'),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
          ],
          const SizedBox(height: 20),
          const Notice(
            'Tu agenda usa la hora de Lima. Las propuestas no reservan el horario: la cita se confirma cuando el paciente acepta y se aprueba el pago.',
            icon: Icons.schedule,
          ),
        ],
      ),
    );
  }
}

class _NextAppointment extends StatelessWidget {
  const _NextAppointment(this.appointment, this.controller);
  final Appointment appointment;
  final ClinicalController controller;
  @override
  Widget build(BuildContext context) => ClinicalCard(
    color: ClinicalColors.soft,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 12,
          runSpacing: 10,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            const StatusBadge(
              'PRÓXIMA ATENCIÓN',
              icon: Icons.videocam_outlined,
            ),
            Text(
              appointmentLabel(appointment.start),
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: ClinicalColors.teal,
              ),
            ),
          ],
        ),
        const SizedBox(height: 20),
        Row(
          children: [
            PatientAvatar(appointment.patientId, radius: 27),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Paciente #${appointment.patientId}',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 5),
                  Text(
                    'Consulta por videollamada · ${appointment.minutes} min',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 20),
        SizedBox(
          width: double.infinity,
          child: FilledButton.icon(
            style: FilledButton.styleFrom(backgroundColor: ClinicalColors.teal),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute<void>(
                builder: (_) => AppointmentScreen(
                  controller: controller,
                  appointment: appointment,
                ),
              ),
            ),
            icon: const Icon(Icons.videocam_outlined),
            label: Text(
              appointment.canJoin(DateTime.now())
                  ? 'Entrar a la sesión'
                  : 'Ver cita confirmada',
            ),
          ),
        ),
        const SizedBox(height: 8),
        const Text(
          'El acceso se habilita 10 minutos antes del horario acordado.',
          style: TextStyle(fontSize: 12, color: ClinicalColors.secondary),
        ),
      ],
    ),
  );
}
