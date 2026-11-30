import 'package:flutter/material.dart';

import 'package:safediary_clinical/app/clinical_controller.dart';
import 'package:safediary_clinical/patients/presentation/views/chat_screen.dart';
import 'package:safediary_clinical/shared/domain/services/agenda_time.dart';
import 'package:safediary_clinical/shared/presentation/components/components.dart';
import 'package:safediary_clinical/shared/presentation/theme.dart';
import 'package:safediary_clinical/shared/presentation/views/authorized_context_screen.dart';

class PatientsScreen extends StatefulWidget {
  const PatientsScreen({super.key, required this.controller});
  final ClinicalController controller;
  @override
  State<PatientsScreen> createState() => _PatientsScreenState();
}

class _PatientsScreenState extends State<PatientsScreen> {
  String _query = '';
  int _filter = 0;
  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    final patients = c.patients.contacts.map((r) => r.patientId).toSet();
    final filtered = c.patients.contacts
        .where(
          (r) => switch (_filter) {
            1 => r.status == 'PENDING',
            2 => !r.isOpen,
            _ => r.isOpen,
          },
        )
        .where(
          (r) => r.patientLabel.toLowerCase().contains(_query.toLowerCase()),
        )
        .toList();
    return RefreshIndicator(
      onRefresh: c.patients.refresh,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(18, 20, 18, 24),
        children: [
          if (c.patients.error != null) ...[
            Notice(c.patients.error!, error: true),
            const SizedBox(height: 16),
          ],
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Expanded(
                child: ClinicalHeading(
                  'Pacientes y solicitudes',
                  'Un lugar para escuchar, coordinar y acompañar.',
                ),
              ),
              const SizedBox(width: 8),
              StatusBadge('${patients.length}', icon: Icons.people_outline),
            ],
          ),
          const SizedBox(height: 22),
          TextField(
            key: const Key('patient-search'),
            onChanged: (value) => setState(() => _query = value),
            decoration: const InputDecoration(
              hintText: 'Buscar por identificador de paciente',
              prefixIcon: Icon(Icons.search),
            ),
          ),
          const SizedBox(height: 16),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: List.generate(
                3,
                (index) => Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    selected: _filter == index,
                    onSelected: (_) => setState(() => _filter = index),
                    label: Text(
                      [
                        'Activos',
                        'Solicitudes (${c.patients.pending.length})',
                        'Archivados',
                      ][index],
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 22),
          Text(
            _filter == 1
                ? 'Nuevas solicitudes de contacto'
                : _filter == 2
                ? 'Conversaciones archivadas'
                : 'Tu espacio de coordinación',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 14),
          if (filtered.isEmpty)
            EmptyState(
              _query.isNotEmpty
                  ? 'Sin coincidencias'
                  : _filter == 1
                  ? 'Todo al día'
                  : 'Aún no hay conversaciones',
              _query.isNotEmpty ? 'Prueba con otro identificador de paciente.' : 'Las solicitudes enviadas desde la app de pacientes aparecerán aquí.',
              icon: Icons.forum_outlined,
            ),
          ...filtered.map((request) {
            final upcoming =
                c.agenda
                    .forContact(request.id)
                    .where((a) => a.confirmed && a.end.isAfter(DateTime.now()))
                    .toList()
                  ..sort((a, b) => a.start.compareTo(b.start));
            return Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: ClinicalCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        PatientAvatar(request.patientId),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                request.patientLabel,
                                style: Theme.of(context).textTheme.titleMedium,
                              ),
                              const SizedBox(height: 4),
                              StatusBadge.forStatus(request.status),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: ClinicalColors.soft,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'ÚLTIMO MENSAJE',
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              color: ClinicalColors.teal,
                              letterSpacing: .8,
                            ),
                          ),
                          const SizedBox(height: 7),
                          Text(
                            request.lastMessage?.body ?? 'Sin mensajes todavía',
                            maxLines: 3,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                    if (upcoming.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 12),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.event_available_outlined,
                              size: 17,
                              color: ClinicalColors.teal,
                            ),
                            const SizedBox(width: 7),
                            Expanded(
                              child: Text(
                                'Próxima cita: ${appointmentLabel(upcoming.first.start)}',
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                            ),
                          ],
                        ),
                      ),
                    const SizedBox(height: 16),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        onPressed: () => Navigator.push(
                          context,
                          MaterialPageRoute<void>(
                            builder: (_) =>
                                ChatScreen(controller: c, request: request),
                          ),
                        ),
                        icon: const Icon(Icons.chat_bubble_outline, size: 18),
                        label: Text(
                          request.status == 'PENDING'
                              ? 'Revisar solicitud'
                              : 'Abrir conversación',
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        key: Key('patient-context-${request.patientId}'),
                        onPressed: () => Navigator.push(
                          context,
                          MaterialPageRoute<void>(
                            builder: (_) => AuthorizedClinicalContextScreen(
                              controller: c,
                              patientId: request.patientId,
                            ),
                          ),
                        ),
                        icon: const Icon(Icons.psychology_outlined, size: 18),
                        label: const Text('Perfil IA y diario'),
                      ),
                    ),
                  ],
                ),
              ),
            );
          }),
          const SizedBox(height: 12),
          const Notice(
            'Este espacio es para coordinar la atención. El perfil IA y las notas normales del diario solo se abren si el paciente otorgó permiso.',
          ),
        ],
      ),
    );
  }
}
