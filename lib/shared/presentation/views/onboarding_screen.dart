import 'dart:async';

import 'package:flutter/material.dart';

import 'package:safediary_clinical/app/clinical_controller.dart';
import 'package:safediary_clinical/shared/domain/models/clinical_models.dart';
import 'package:safediary_clinical/shared/infrastructure/network/api_client.dart';
import 'package:safediary_clinical/shared/presentation/components/availability_editor.dart';
import 'package:safediary_clinical/shared/presentation/components/components.dart';
import 'package:safediary_clinical/shared/presentation/components/credential_info_sheet.dart';
import 'package:safediary_clinical/shared/presentation/components/stripe_connect_webview_dialog.dart';
import 'package:safediary_clinical/shared/presentation/theme.dart';

/// Guided 4-step wizard to configure a psychologist account end-to-end.
class PsychologistOnboardingScreen extends StatefulWidget {
  const PsychologistOnboardingScreen({super.key, required this.controller});

  final ClinicalController controller;

  @override
  State<PsychologistOnboardingScreen> createState() =>
      _PsychologistOnboardingScreenState();
}

class _PsychologistOnboardingScreenState
    extends State<PsychologistOnboardingScreen> {
  static const _quickSpecialties = [
    'Ansiedad',
    'Depresión',
    'Terapia Cognitivo-Conductual',
    'Autoestima',
    'Pareja',
  ];

  int _step = 0;
  bool _working = false;
  bool _verificationSent = false;
  bool _availabilitySaved = false;

  // Step 1: Profile & rate
  final _profileForm = GlobalKey<FormState>();
  late final TextEditingController _name,
      _title,
      _bio,
      _specialties,
      _amount,
      _currency,
      _duration;

  // Step 2: Verification credentials
  final _verificationForm = GlobalKey<FormState>();
  final _license = TextEditingController(),
      _credSpecialty = TextEditingController(),
      _documentRef = TextEditingController();

  // Step 3: Weekly availability windows
  List<Json> _windows = [];

  @override
  void initState() {
    super.initState();
    final p = widget.controller.profile;
    _name = TextEditingController(text: p?.name ?? '');
    _title = TextEditingController(text: p?.title ?? '');
    _bio = TextEditingController(text: p?.bio ?? '');
    _specialties = TextEditingController(text: p?.specialties.join(', ') ?? '');
    _amount = TextEditingController(
      text: p != null ? p.rate.amount.toStringAsFixed(2) : '90.00',
    );
    _currency = TextEditingController(text: p?.rate.currency ?? 'PEN');
    _duration = TextEditingController(text: '${p?.rate.minutes ?? 50}');
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(widget.controller.payments.refresh());
    });
  }

  @override
  void dispose() {
    for (final c in [
      _name,
      _title,
      _bio,
      _specialties,
      _amount,
      _currency,
      _duration,
      _license,
      _credSpecialty,
      _documentRef,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  String? _required(String? v) =>
      v == null || v.trim().isEmpty ? 'Completa este campo.' : null;

  List<String> _parsedSpecialties() => _specialties.text
      .split(',')
      .map((s) => s.trim())
      .where((s) => s.isNotEmpty)
      .toSet()
      .toList();

  void _toggleSpecialty(String item) {
    final current = _parsedSpecialties();
    if (current.contains(item)) {
      current.remove(item);
    } else if (current.length < 20) {
      current.add(item);
    }
    setState(() => _specialties.text = current.join(', '));
  }

  Future<void> _saveProfileAndContinue() async {
    if (!_profileForm.currentState!.validate()) return;
    widget.controller.retainOnboarding();
    setState(() => _working = true);
    try {
      await widget.controller.repository.saveProfile({
        'displayName': _name.text.trim(),
        'professionalTitle': _title.text.trim(),
        'bio': _bio.text.trim(),
        'specialties': _parsedSpecialties(),
        'amount': double.parse(_amount.text.replaceAll(',', '.')),
        'currency': _currency.text.trim().toUpperCase(),
        'durationMinutes': int.parse(_duration.text),
        'bannerRef': widget.controller.profile?.banner,
      }, id: widget.controller.profile?.id);
      await widget.controller.refresh();
      if (_credSpecialty.text.trim().isEmpty &&
          _parsedSpecialties().isNotEmpty) {
        _credSpecialty.text = _parsedSpecialties().first;
      }
      if (mounted) setState(() => _step = 1);
    } catch (e) {
      if (mounted) showError(context, e);
    } finally {
      if (mounted) setState(() => _working = false);
    }
  }

  Future<void> _sendVerificationAndContinue() async {
    if (!_verificationForm.currentState!.validate()) return;
    final profile = widget.controller.profile;
    if (profile == null) {
      showMessage(context, 'Primero guarda tu ficha profesional en el Paso 1.');
      setState(() => _step = 0);
      return;
    }
    setState(() => _working = true);
    try {
      await widget.controller.repository.requestVerification(profile.id, {
        'licenseNumber': _license.text.trim(),
        'specialty': _credSpecialty.text.trim(),
        'documentRef': _documentRef.text.trim(),
      });
      await widget.controller.refresh();
      if (mounted) {
        showMessage(context, 'Credenciales enviadas a revisión.');
        setState(() {
          _verificationSent = true;
          _step = 2;
        });
      }
    } catch (e) {
      if (mounted) showError(context, e);
    } finally {
      if (mounted) setState(() => _working = false);
    }
  }

  Future<void> _saveAvailabilityAndContinue() async {
    if (_windows.isEmpty) return;
    setState(() => _working = true);
    try {
      await widget.controller.agenda.repository.saveAvailability(_windows);
      await widget.controller.refresh();
      if (mounted) {
        showMessage(context, 'Disponibilidad guardada.');
        setState(() {
          _availabilitySaved = true;
          _step = 3;
        });
      }
    } catch (e) {
      if (mounted) showError(context, e);
    } finally {
      if (mounted) setState(() => _working = false);
    }
  }

  Future<void> _connectPayments() async {
    final user = widget.controller.user;
    if (user == null) return;
    setState(() => _working = true);
    try {
      final result = await widget.controller.payments.startOnboarding(user);
      if (!mounted || result == null) return;
      final url = result.url?.trim() ?? '';
      final uri = Uri.tryParse(url);
      if (uri == null || uri.scheme != 'https') {
        throw const ApiException(
          0,
          'No se pudo abrir la configuración de cobros. Inténtalo de nuevo.',
        );
      }
      final dialogResult = await showStripeConnectDialog(
        context,
        onboardingUrl: url,
      );
      if (!mounted) return;
      if (dialogResult.outcome == StripeConnectOutcome.failed) {
        showError(
          context,
          ApiException(
            0,
            dialogResult.errorMessage ??
                'No se pudo cargar Stripe Connect. Inténtalo de nuevo.',
          ),
        );
      } else {
        await widget.controller.payments.refresh();
      }
    } catch (e) {
      if (mounted) showError(context, e);
    } finally {
      if (mounted) setState(() => _working = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final profile = widget.controller.profile;
    final account = widget.controller.payments.account;
    final verificationDone =
        _verificationSent ||
        profile?.verification == 'PENDING' ||
        profile?.verification == 'APPROVED';

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 12, 18, 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      if (_step > 0)
                        IconButton(
                          tooltip: 'Paso anterior',
                          onPressed: _working
                              ? null
                              : () => setState(() => _step--),
                          icon: const Icon(Icons.arrow_back_rounded),
                        ),
                      Expanded(
                        child: Text(
                          'SafeDiary · Configuración inicial',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                      ),
                      StatusBadge('Paso ${_step + 1} de 4'),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: List.generate(4, (index) {
                      final active = index <= _step;
                      return Expanded(
                        child: Container(
                          height: 6,
                          margin: EdgeInsets.only(right: index < 3 ? 6 : 0),
                          decoration: BoxDecoration(
                            color: active
                                ? ClinicalColors.teal
                                : ClinicalColors.blue,
                            borderRadius: BorderRadius.circular(999),
                          ),
                        ),
                      );
                    }),
                  ),
                ],
              ),
            ),
            Expanded(
              child: switch (_step) {
                0 => _buildProfileStep(context),
                1 => _buildVerificationStep(context),
                2 => _buildAvailabilityStep(context),
                _ => _buildReadyStep(
                  context,
                  hasProfile: profile != null,
                  hasVerification: verificationDone,
                  hasAvailability: _availabilitySaved,
                  hasPayments: account?.ready == true,
                ),
              },
            ),
            Container(
              padding: const EdgeInsets.fromLTRB(18, 10, 18, 16),
              decoration: const BoxDecoration(
                color: ClinicalColors.background,
                border: Border(top: BorderSide(color: ClinicalColors.border)),
              ),
              child: _buildBottomActions(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildProfileStep(BuildContext context) {
    final selectedSpecialties = _parsedSpecialties();
    return Form(
      key: _profileForm,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(18, 12, 18, 24),
        children: [
          const ClinicalHeading(
            'Presenta tu práctica',
            'Estos datos aparecerán en tu ficha clínica para que tus pacientes te elijan con confianza.',
            eyebrow: 'PERFIL PROFESIONAL',
          ),
          const SizedBox(height: 18),
          ClinicalCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextFormField(
                  key: const Key('onboarding-name'),
                  controller: _name,
                  enabled: !_working,
                  maxLength: 160,
                  decoration: const InputDecoration(
                    labelText: 'Nombre completo profesional',
                    hintText: 'Ej.: Dra. Valeria Paredes',
                  ),
                  validator: _required,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  key: const Key('onboarding-title'),
                  controller: _title,
                  enabled: !_working,
                  maxLength: 120,
                  decoration: const InputDecoration(
                    labelText: 'Título o enfoque clínico',
                    hintText: 'Ej.: Psicóloga Clínica · TCC y Mindfulness',
                  ),
                  validator: _required,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  key: const Key('onboarding-bio'),
                  controller: _bio,
                  enabled: !_working,
                  maxLength: 2000,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    labelText: 'Sobre tu acompañamiento',
                    hintText:
                        'Resume tu experiencia y cómo son tus sesiones de terapia.',
                  ),
                  validator: _required,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  key: const Key('onboarding-specialties'),
                  controller: _specialties,
                  enabled: !_working,
                  decoration: const InputDecoration(
                    labelText: 'Especialidades (separadas por coma)',
                  ),
                  validator: (v) {
                    final list = (v ?? '')
                        .split(',')
                        .map((s) => s.trim())
                        .where((s) => s.isNotEmpty)
                        .toList();
                    return list.isEmpty || list.length > 20
                        ? 'Elige o escribe al menos una especialidad.'
                        : null;
                  },
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: _quickSpecialties.map((item) {
                    final selected = selectedSpecialties.contains(item);
                    return FilterChip(
                      selected: selected,
                      label: Text(item),
                      onSelected: _working
                          ? null
                          : (_) => _toggleSpecialty(item),
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          ClinicalCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Tarifa y duración de sesión',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 12),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: TextFormField(
                        key: const Key('onboarding-amount'),
                        controller: _amount,
                        enabled: !_working,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        decoration: const InputDecoration(labelText: 'Importe'),
                        validator: (v) {
                          final n = double.tryParse(
                            (v ?? '').replaceAll(',', '.'),
                          );
                          return n == null ||
                                  !n.isFinite ||
                                  n < 0 ||
                                  n >= 100000000
                              ? 'Importe válido.'
                              : null;
                        },
                      ),
                    ),
                    const SizedBox(width: 10),
                    SizedBox(
                      width: 86,
                      child: TextFormField(
                        controller: _currency,
                        enabled: !_working,
                        maxLength: 3,
                        textCapitalization: TextCapitalization.characters,
                        decoration: const InputDecoration(
                          labelText: 'Moneda',
                          counterText: '',
                        ),
                        validator: (v) =>
                            RegExp(r'^[A-Za-z]{3}$').hasMatch(v?.trim() ?? '')
                            ? null
                            : 'PEN',
                      ),
                    ),
                    const SizedBox(width: 10),
                    SizedBox(
                      width: 86,
                      child: TextFormField(
                        controller: _duration,
                        enabled: !_working,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(labelText: 'Min.'),
                        validator: (v) {
                          final n = int.tryParse(v ?? '');
                          return n == null || n < 1 || n > 480 ? '1–480' : null;
                        },
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildVerificationStep(BuildContext context) => Form(
    key: _verificationForm,
    child: ListView(
      padding: const EdgeInsets.fromLTRB(18, 12, 18, 24),
      children: [
        const ClinicalHeading(
          'Valida tus credenciales',
          'La verificación protege la confianza clínica antes de publicar tu ficha.',
          eyebrow: 'CREDENCIALES',
        ),
        const SizedBox(height: 18),
        ClinicalCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              CredentialFieldLabel(
                label: 'Número de colegiatura o licencia',
                infoButtonKey: const Key('onboarding-info-license'),
                onInfoTap: () => showCredentialInfoSheet(
                  context,
                  highlighted: CredentialFieldTopic.license,
                ),
              ),
              const SizedBox(height: 8),
              TextFormField(
                key: const Key('onboarding-license'),
                controller: _license,
                enabled: !_working,
                maxLength: 120,
                decoration: const InputDecoration(hintText: 'Ej.: C.Ps.P. 41892'),
                validator: _required,
              ),
              const SizedBox(height: 14),
              CredentialFieldLabel(
                label: 'Especialidad acreditada',
                infoButtonKey: const Key('onboarding-info-specialty'),
                onInfoTap: () => showCredentialInfoSheet(
                  context,
                  highlighted: CredentialFieldTopic.specialty,
                ),
              ),
              const SizedBox(height: 8),
              TextFormField(
                key: const Key('onboarding-cred-specialty'),
                controller: _credSpecialty,
                enabled: !_working,
                maxLength: 100,
                decoration: const InputDecoration(
                  hintText: 'Ej.: Psicología Clínica y de la Salud',
                ),
                validator: _required,
              ),
              const SizedBox(height: 14),
              CredentialFieldLabel(
                label: 'Documento de respaldo',
                infoButtonKey: const Key('onboarding-info-document'),
                onInfoTap: () => showCredentialInfoSheet(
                  context,
                  highlighted: CredentialFieldTopic.documentRef,
                ),
              ),
              const SizedBox(height: 8),
              TextFormField(
                key: const Key('onboarding-document'),
                controller: _documentRef,
                enabled: !_working,
                maxLength: 512,
                decoration: const InputDecoration(
                  hintText: 'private://credenciales/cpsp-41892.pdf',
                  helperText: 'Referencia privada segura (no se publica).',
                ),
                validator: (v) =>
                    v?.trim().startsWith('private://') == true &&
                        v!.trim().length > 10
                    ? null
                    : 'Usa una referencia privada válida (private://…).',
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        const Notice(
          'Puedes continuar configurando tu horario mientras el equipo revisa tus credenciales.',
          icon: Icons.verified_user_outlined,
        ),
      ],
    ),
  );

  Widget _buildAvailabilityStep(BuildContext context) => ListView(
    padding: const EdgeInsets.fromLTRB(18, 12, 18, 24),
    children: [
      const ClinicalHeading(
        'Tu horario semanal',
        'Elige cuándo quieres atender. Siempre podrás ajustarlo luego desde tu Agenda.',
        eyebrow: 'DISPONIBILIDAD SEMANAL',
      ),
      const SizedBox(height: 16),
      AvailabilityEditor(
        windows: _windows,
        enabled: !_working,
        onChanged: (next) => setState(() => _windows = next),
      ),
    ],
  );

  Widget _buildReadyStep(
    BuildContext context, {
    required bool hasProfile,
    required bool hasVerification,
    required bool hasAvailability,
    required bool hasPayments,
  }) => ListView(
    padding: const EdgeInsets.fromLTRB(18, 12, 18, 24),
    children: [
      const ClinicalHeading(
        'Resumen inicial',
        'Revisa tu progreso inicial y conecta Stripe cuando desees recibir pagos.',
        eyebrow: 'COBROS Y RESUMEN',
      ),
      const SizedBox(height: 18),
      ClinicalCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _ChecklistItem(
              label: 'Perfil profesional y tarifa',
              done: hasProfile,
              subtitle: hasProfile ? 'Guardado en tu ficha' : 'Pendiente',
            ),
            const Divider(height: 20),
            _ChecklistItem(
              label: 'Verificación de credenciales',
              done: hasVerification,
              subtitle: hasVerification
                  ? 'Enviada / registrada'
                  : 'Opcional por ahora',
            ),
            const Divider(height: 20),
            _ChecklistItem(
              label: 'Disponibilidad semanal',
              done: hasAvailability,
              subtitle: hasAvailability
                  ? '${_windows.length} franjas configuradas'
                  : 'Configurable desde Agenda',
            ),
            const Divider(height: 20),
            _ChecklistItem(
              label: 'Cuenta de cobros (Stripe)',
              done: hasPayments,
              subtitle: hasPayments
                  ? 'Lista para recibir pagos'
                  : 'Configúrala aquí o en Pagos',
            ),
          ],
        ),
      ),
      const SizedBox(height: 18),
      Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          gradient: const LinearGradient(
            colors: [ClinicalColors.navy, Color(0xFF033E3A)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'PASARELA DE COBROS',
              style: TextStyle(
                fontSize: 11,
                letterSpacing: 1.1,
                color: Colors.white70,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Conecta tu cuenta Stripe',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w700,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              'Tus datos bancarios se gestionan de forma segura en Stripe antes de confirmar sesiones pagadas.',
              style: TextStyle(fontSize: 12.5, color: Colors.white70),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: ClinicalColors.teal,
                ),
                onPressed: _working ? null : _connectPayments,
                icon: const Icon(Icons.account_balance_outlined),
                label: Text(
                  _working
                      ? 'Preparando enlace…'
                      : hasPayments
                      ? 'Revisar cuenta Stripe'
                      : 'Conectar cuenta Stripe',
                ),
              ),
            ),
          ],
        ),
      ),
    ],
  );

  Widget _buildBottomActions() => switch (_step) {
    0 => FilledButton(
      key: const Key('onboarding-save-profile'),
      onPressed: _working ? null : _saveProfileAndContinue,
      child: Text(_working ? 'Guardando…' : 'Guardar y continuar'),
    ),
    1 => Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FilledButton(
          key: const Key('onboarding-send-verification'),
          onPressed: _working ? null : _sendVerificationAndContinue,
          child: Text(_working ? 'Enviando…' : 'Enviar a revisión y seguir'),
        ),
        const SizedBox(height: 8),
        OutlinedButton(
          key: const Key('onboarding-skip-verification'),
          onPressed: _working ? null : () => setState(() => _step = 2),
          child: const Text('Omitir este paso por ahora'),
        ),
      ],
    ),
    2 => Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FilledButton(
          key: const Key('onboarding-save-availability'),
          onPressed: _working || _windows.isEmpty
              ? null
              : _saveAvailabilityAndContinue,
          child: Text(_working ? 'Guardando…' : 'Guardar horarios y seguir'),
        ),
        const SizedBox(height: 8),
        OutlinedButton(
          key: const Key('onboarding-skip-availability'),
          onPressed: _working ? null : () => setState(() => _step = 3),
          child: const Text('Configurar después'),
        ),
      ],
    ),
    _ => FilledButton(
      key: const Key('onboarding-finish'),
      style: FilledButton.styleFrom(backgroundColor: ClinicalColors.teal),
      onPressed: _working ? null : widget.controller.finishOnboarding,
      child: const Text('Ir a mi espacio clínico'),
    ),
  };
}

class _ChecklistItem extends StatelessWidget {
  const _ChecklistItem({
    required this.label,
    required this.done,
    required this.subtitle,
  });

  final String label;
  final bool done;
  final String subtitle;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      CircleAvatar(
        radius: 16,
        backgroundColor: done ? ClinicalColors.mint : ClinicalColors.soft,
        child: Icon(
          done ? Icons.check_rounded : Icons.schedule_rounded,
          size: 18,
          color: done ? ClinicalColors.teal : ClinicalColors.secondary,
        ),
      ),
      const SizedBox(width: 12),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: Theme.of(context).textTheme.titleMedium),
            Text(subtitle, style: Theme.of(context).textTheme.bodySmall),
          ],
        ),
      ),
    ],
  );
}
