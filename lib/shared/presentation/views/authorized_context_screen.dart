import 'package:flutter/material.dart';

import 'package:safediary_clinical/app/clinical_controller.dart';
import 'package:safediary_clinical/shared/domain/models/clinical_models.dart';
import 'package:safediary_clinical/shared/domain/services/agenda_time.dart';
import 'package:safediary_clinical/shared/infrastructure/network/api_client.dart';
import 'package:safediary_clinical/shared/presentation/components/components.dart';
import 'package:safediary_clinical/shared/presentation/theme.dart';

/// Audited reader for the patient's authorized AI personality profile, weekly summary,
/// and non-vaulted diary notes. Re-validates consent on open and resume.
class AuthorizedClinicalContextScreen extends StatefulWidget {
  const AuthorizedClinicalContextScreen({
    super.key,
    required this.controller,
    required this.patientId,
    this.initialTab = 0,
  });

  final ClinicalController controller;
  final int patientId;
  final int initialTab;

  @override
  State<AuthorizedClinicalContextScreen> createState() =>
      _AuthorizedClinicalContextScreenState();
}

class _AuthorizedClinicalContextScreenState
    extends State<AuthorizedClinicalContextScreen>
    with WidgetsBindingObserver {
  AuthorizedPatientContext? _contextData;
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
      setState(() => _contextData = null);
    }
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _contextData = null;
      _error = null;
    });
    try {
      final result = await widget.controller.repository
          .authorizedPatientContext(widget.patientId);
      if (mounted) setState(() => _contextData = result);
    } on ApiException catch (e) {
      if (mounted) {
        setState(
          () => _error = e.status == 403
              ? 'El paciente aún no autorizó compartir su contexto clínico o revocó el permiso. Su perfil IA y su diario permanecen privados.'
              : e.status == 404
              ? 'No encontramos información disponible para este paciente.'
              : e.message,
        );
      }
    } catch (_) {
      if (mounted) {
        setState(
          () => _error =
              'No pudimos consultar el contexto autorizado. Inténtalo de nuevo.',
        );
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) => DefaultTabController(
    length: 2,
    initialIndex: widget.initialTab,
    child: Scaffold(
      appBar: AppBar(
        title: Text(
          'Contexto · Paciente #${widget.patientId}',
          style: Theme.of(context).textTheme.titleLarge,
        ),
        actions: [
          IconButton(
            tooltip: 'Actualizar',
            onPressed: _loading ? null : _load,
            icon: const Icon(Icons.refresh),
          ),
        ],
        bottom: const TabBar(
          labelColor: ClinicalColors.teal,
          unselectedLabelColor: ClinicalColors.secondary,
          indicatorColor: ClinicalColors.teal,
          tabs: [
            Tab(text: 'Resumen y Perfil IA'),
            Tab(text: 'Notas del diario'),
          ],
        ),
      ),
      body: SafeArea(
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : _error != null
            ? ListView(
                padding: const EdgeInsets.all(18),
                children: [
                  const Notice(
                    'Cada lectura valida en tiempo real el permiso vigente del paciente y queda auditada.',
                  ),
                  const SizedBox(height: 20),
                  EmptyState(
                    'Contexto no disponible',
                    _error!,
                    icon: Icons.lock_outline,
                    action: OutlinedButton(
                      onPressed: _load,
                      child: const Text('Volver a consultar'),
                    ),
                  ),
                ],
              )
            : _contextData == null
            ? const SizedBox.shrink()
            : TabBarView(
                children: [
                  _AiProfileTab(data: _contextData!, onRefresh: _load),
                  _DiaryNotesTab(data: _contextData!, onRefresh: _load),
                ],
              ),
      ),
    ),
  );
}

class _AiProfileTab extends StatelessWidget {
  const _AiProfileTab({required this.data, required this.onRefresh});

  final AuthorizedPatientContext data;
  final Future<void> Function() onRefresh;

  @override
  Widget build(BuildContext context) {
    final ai = data.aiProfile;
    final weekly = data.weeklySummary;

    return RefreshIndicator(
      onRefresh: onRefresh,
      child: ListView(
        padding: const EdgeInsets.all(18),
        children: [
          const Notice(
            'Cada consulta valida el consentimiento activo del paciente y queda auditada. Esta síntesis no constituye un diagnóstico.',
          ),
          const SizedBox(height: 18),
          if (!data.hasAiAccess)
            const EmptyState(
              'Perfil IA no autorizado',
              'El paciente no ha incluido resúmenes ni perfil IA en su consentimiento actual.',
              icon: Icons.lock_outline,
            )
          else if (ai == null && weekly == null)
            const EmptyState(
              'Aún sin suficientes conversaciones',
              'Diarito todavía no cuenta con suficiente contexto emocional en las conversaciones de este paciente.',
              icon: Icons.psychology_outlined,
            )
          else ...[
            if (ai != null) ...[
              ClinicalCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: ClinicalColors.mint,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Icon(
                            Icons.psychology_outlined,
                            color: ClinicalColors.teal,
                            size: 20,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Perfil vivo observado por Diarito',
                                style: Theme.of(context).textTheme.titleMedium,
                              ),
                              if (ai.updatedAt != null)
                                Text(
                                  'Actualizado: ${fullDay(inLima(ai.updatedAt!))}',
                                  style: Theme.of(context).textTheme.bodySmall,
                                ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    if (ai.narrative.isNotEmpty) ...[
                      const SizedBox(height: 14),
                      Text(ai.narrative),
                    ],
                    if (ai.dominantEmotions.isNotEmpty) ...[
                      const SizedBox(height: 14),
                      const Text(
                        'EMOCIONES DOMINANTES',
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.7,
                          color: ClinicalColors.teal,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: ai.dominantEmotions
                            .map((e) => StatusBadge(e))
                            .toList(),
                      ),
                    ],
                  ],
                ),
              ),
              if (ai.recurringPatterns.isNotEmpty) ...[
                const SizedBox(height: 16),
                ClinicalCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Sucesos y patrones recurrentes',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 10),
                      ...ai.recurringPatterns.map(
                        (item) => Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                '• ',
                                style: TextStyle(
                                  color: ClinicalColors.teal,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              Expanded(child: Text(item)),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
            if (weekly != null) ...[
              const SizedBox(height: 18),
              ClinicalHeading(
                'Resumen semanal',
                '${weekly.from} – ${weekly.to}',
              ),
              const SizedBox(height: 12),
              ClinicalCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(weekly.narrative),
                    if (weekly.emotions.isNotEmpty) ...[
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: weekly.emotions
                            .map((e) => StatusBadge(e))
                            .toList(),
                      ),
                    ],
                  ],
                ),
              ),
              if (weekly.triggers.isNotEmpty) ...[
                const SizedBox(height: 12),
                ClinicalCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Detonantes clave',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 8),
                      ...weekly.triggers.map(
                        (t) => Padding(
                          padding: const EdgeInsets.only(bottom: 6),
                          child: Text('• $t'),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ],
        ],
      ),
    );
  }
}

class _DiaryNotesTab extends StatelessWidget {
  const _DiaryNotesTab({required this.data, required this.onRefresh});

  final AuthorizedPatientContext data;
  final Future<void> Function() onRefresh;

  @override
  Widget build(BuildContext context) => RefreshIndicator(
    onRefresh: onRefresh,
    child: ListView(
      padding: const EdgeInsets.all(18),
      children: [
        const Notice(
          'Solo se muestran entradas normales compartidas. Las notas marcadas en bóveda privada por el paciente nunca se exponen aquí.',
          icon: Icons.auto_stories_outlined,
        ),
        const SizedBox(height: 18),
        if (!data.hasDiaryAccess)
          const EmptyState(
            'Diario no autorizado',
            'El paciente no autorizó el acceso a sus notas del diario.',
            icon: Icons.lock_outline,
          )
        else if (data.diaryEntries.isEmpty)
          const EmptyState(
            'Sin notas compartidas aún',
            'El paciente aún no tiene entradas normales en su diario personal.',
            icon: Icons.edit_note_outlined,
          )
        else
          ...data.diaryEntries.map(
            (note) => Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: ClinicalCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            note.title,
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                        ),
                        if (note.entryDate != null)
                          Text(
                            hourLabel(note.entryDate!),
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                      ],
                    ),
                    if (note.entryDate != null) ...[
                      const SizedBox(height: 2),
                      Text(
                        fullDay(inLima(note.entryDate!)),
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                    const SizedBox(height: 10),
                    Text(
                      note.content.isBlankOrEmpty
                          ? '(Sin contenido escrito)'
                          : note.content,
                      style: const TextStyle(height: 1.5),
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

extension on String {
  bool get isBlankOrEmpty => trim().isEmpty;
}
