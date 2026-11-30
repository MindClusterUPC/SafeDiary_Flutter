import 'package:flutter/material.dart';

import 'package:safediary_clinical/app/clinical_controller.dart';
import 'package:safediary_clinical/shared/domain/models/clinical_models.dart';
import 'package:safediary_clinical/shared/domain/services/agenda_time.dart';
import 'package:safediary_clinical/shared/presentation/components/components.dart';
import 'package:safediary_clinical/shared/presentation/components/credential_info_sheet.dart';
import 'package:safediary_clinical/shared/presentation/theme.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key, required this.controller});
  final ClinicalController controller;
  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  bool _working = false;
  Future<void> _publish() async {
    final c = widget.controller, profile = widget.controller.profile!;
    if (profile.published &&
        !await confirmAction(
          context,
          '¿Ocultar tu ficha?',
          'Dejarás de aparecer en el directorio y no podrás recibir nuevas solicitudes. Tus citas y conversaciones se conservan.',
          confirm: 'Ocultar ficha',
        )) {
      return;
    }
    if (!mounted) return;
    setState(() => _working = true);
    try {
      await c.repository.publish(profile.id, !profile.published);
      await c.refresh();
    } catch (e) {
      if (mounted) showError(context, e);
    } finally {
      if (mounted) setState(() => _working = false);
    }
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.controller,
    builder: (context, _) {
      final c = widget.controller, profile = widget.controller.profile;
      return PageScaffold(
        title: 'Perfil profesional',
        child: ListView(
          padding: const EdgeInsets.all(18),
          children: [
            ClinicalCard(
              child: Column(
                children: [
                  CircleAvatar(
                    radius: 40,
                    backgroundColor: ClinicalColors.mint,
                    child: Text(
                      profile?.initials ?? 'PS',
                      style: const TextStyle(
                        fontSize: 25,
                        fontWeight: FontWeight.w700,
                        color: ClinicalColors.teal,
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    profile?.name ?? 'Tu perfil profesional',
                    style: Theme.of(context).textTheme.titleLarge,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 6),
                  Text(
                    c.user?.email ?? '',
                    style: Theme.of(context).textTheme.bodySmall,
                    textAlign: TextAlign.center,
                  ),
                  if (profile != null) ...[
                    const SizedBox(height: 14),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      alignment: WrapAlignment.center,
                      children: [
                        StatusBadge.forStatus(profile.verification),
                        StatusBadge.forStatus(profile.publication),
                      ],
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 22),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute<void>(
                    builder: (_) => ProfileFormScreen(controller: c),
                  ),
                ),
                icon: const Icon(Icons.edit_outlined),
                label: Text(
                  profile == null
                      ? 'Crear ficha profesional'
                      : 'Editar ficha y tarifa',
                ),
              ),
            ),
            const SizedBox(height: 20),
            if (profile != null) ...[
              ClinicalCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      profile.title,
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 10),
                    Text(profile.bio),
                    const SizedBox(height: 16),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: profile.specialties
                          .map(
                            (s) => StatusBadge(
                              s,
                              background: ClinicalColors.soft,
                              color: ClinicalColors.navy,
                            ),
                          )
                          .toList(),
                    ),
                    const SizedBox(height: 18),
                    Text(
                      '${money(profile.rate.amount, profile.rate.currency)} · ${profile.rate.minutes} minutos',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              ClinicalCard(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                child: ListTile(
                  leading: const Icon(
                    Icons.verified_user_outlined,
                    color: ClinicalColors.teal,
                  ),
                  title: const Text('Verificación profesional'),
                  subtitle: Text(statusLabel(profile.verification)),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute<void>(
                      builder: (_) => VerificationScreen(controller: c),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              ClinicalCard(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                child: ListTile(
                  key: const Key('reopen-onboarding'),
                  leading: const Icon(
                    Icons.auto_awesome_outlined,
                    color: ClinicalColors.navy,
                  ),
                  title: const Text('Guía de configuración inicial'),
                  subtitle: const Text(
                    'Revisa perfil, credenciales, horarios y cobros paso a paso',
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () {
                    c.startOnboarding();
                    Navigator.pop(context);
                  },
                ),
              ),
              const SizedBox(height: 18),
              if (profile.approved)
                OutlinedButton.icon(
                  onPressed: _working ? null : _publish,
                  icon: Icon(
                    profile.published
                        ? Icons.visibility_off_outlined
                        : Icons.public_outlined,
                  ),
                  label: Text(
                    _working
                        ? 'Guardando…'
                        : profile.published
                        ? 'Ocultar ficha del directorio'
                        : 'Publicar ficha en el directorio',
                  ),
                )
              else
                const Notice(
                  'Tu ficha debe estar verificada antes de publicarse en el directorio.',
                  icon: Icons.verified_user_outlined,
                ),
            ],
            const SizedBox(height: 24),
            const Notice(
              'Las conversaciones del paciente y sus entradas de diario no se comparten automáticamente contigo.',
            ),
            const SizedBox(height: 24),
            TextButton.icon(
              style: TextButton.styleFrom(
                foregroundColor: ClinicalColors.error,
              ),
              onPressed: () async {
                if (await confirmAction(
                  context,
                  '¿Cerrar sesión?',
                  'Tu información seguirá guardada en SafeDiary. Se quitará el acceso de este dispositivo.',
                  confirm: 'Cerrar sesión',
                )) {
                  await c.signOut();
                }
              },
              icon: const Icon(Icons.logout),
              label: const Text('Cerrar sesión'),
            ),
          ],
        ),
      );
    },
  );
}

class ProfileFormScreen extends StatefulWidget {
  const ProfileFormScreen({super.key, required this.controller});
  final ClinicalController controller;
  @override
  State<ProfileFormScreen> createState() => _ProfileFormScreenState();
}

class _ProfileFormScreenState extends State<ProfileFormScreen> {
  final _form = GlobalKey<FormState>();
  late final TextEditingController _name,
      _title,
      _bio,
      _specialties,
      _amount,
      _duration,
      _currency,
      _banner;
  bool _working = false;
  @override
  void initState() {
    super.initState();
    final p = widget.controller.profile;
    _name = TextEditingController(text: p?.name ?? '');
    _title = TextEditingController(text: p?.title ?? '');
    _bio = TextEditingController(text: p?.bio ?? '');
    _specialties = TextEditingController(text: p?.specialties.join(', ') ?? '');
    _amount = TextEditingController(
      text: p?.rate.amount.toStringAsFixed(2) ?? '',
    );
    _duration = TextEditingController(text: '${p?.rate.minutes ?? 50}');
    _currency = TextEditingController(text: p?.rate.currency ?? 'PEN');
    _banner = TextEditingController(text: p?.banner ?? '');
  }

  @override
  void dispose() {
    for (final c in [
      _name,
      _title,
      _bio,
      _specialties,
      _amount,
      _duration,
      _currency,
      _banner,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  String? _required(String? value) =>
      value == null || value.trim().isEmpty ? 'Completa este campo.' : null;
  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _working = true);
    try {
      await widget.controller.repository.saveProfile({
        'displayName': _name.text.trim(),
        'professionalTitle': _title.text.trim(),
        'bio': _bio.text.trim(),
        'specialties': _specialties.text
            .split(',')
            .map((s) => s.trim())
            .where((s) => s.isNotEmpty)
            .toSet()
            .toList(),
        'amount': double.parse(_amount.text.replaceAll(',', '.')),
        'currency': _currency.text.trim().toUpperCase(),
        'durationMinutes': int.parse(_duration.text),
        'bannerRef': _banner.text.trim().isEmpty ? null : _banner.text.trim(),
      }, id: widget.controller.profile?.id);
      await widget.controller.refresh();
      if (mounted) {
        showMessage(context, 'Ficha profesional guardada.');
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
    title: widget.controller.profile == null
        ? 'Crear ficha profesional'
        : 'Editar ficha profesional',
    bottom: FilledButton(
      onPressed: _working ? null : _save,
      child: Text(_working ? 'Guardando…' : 'Guardar ficha profesional'),
    ),
    child: Form(
      key: _form,
      child: ListView(
        padding: const EdgeInsets.all(18),
        children: [
          const ClinicalHeading(
            'Así te conocerán tus pacientes',
            'Presenta tu enfoque con claridad y a tu manera.',
          ),
          const SizedBox(height: 22),
          TextFormField(
            controller: _name,
            enabled: !_working,
            maxLength: 160,
            decoration: const InputDecoration(labelText: 'Nombre profesional'),
            validator: _required,
          ),
          const SizedBox(height: 14),
          TextFormField(
            controller: _title,
            enabled: !_working,
            maxLength: 120,
            decoration: const InputDecoration(labelText: 'Título profesional'),
            validator: _required,
          ),
          const SizedBox(height: 14),
          TextFormField(
            controller: _bio,
            enabled: !_working,
            maxLength: 2000,
            maxLines: 5,
            decoration: const InputDecoration(labelText: 'Sobre tu práctica'),
            validator: _required,
          ),
          const SizedBox(height: 14),
          TextFormField(
            controller: _specialties,
            enabled: !_working,
            decoration: const InputDecoration(
              labelText: 'Especialidades',
              helperText: 'Separa las especialidades con comas.',
            ),
            validator: (v) {
              final values = (v ?? '')
                  .split(',')
                  .map((s) => s.trim())
                  .where((s) => s.isNotEmpty)
                  .toList();
              return values.isEmpty ||
                      values.length > 20 ||
                      values.any((v) => v.length > 100)
                  ? 'Escribe entre 1 y 20 especialidades de hasta 100 caracteres.'
                  : null;
            },
          ),
          const SizedBox(height: 22),
          Text(
            'Tarifa de consulta',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 14),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: TextFormField(
                  controller: _amount,
                  enabled: !_working,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: const InputDecoration(labelText: 'Importe'),
                  validator: (v) {
                    final number = double.tryParse(
                      (v ?? '').replaceAll(',', '.'),
                    );
                    return number == null ||
                            !number.isFinite ||
                            number < 0 ||
                            number >= 100000000 ||
                            !RegExp(r'^\d+([.,]\d{1,2})?$').hasMatch(v ?? '')
                        ? 'Importe válido, hasta 2 decimales.'
                        : null;
                  },
                ),
              ),
              const SizedBox(width: 12),
              SizedBox(
                width: 100,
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
                      : 'Ej.: PEN',
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          TextFormField(
            controller: _duration,
            enabled: !_working,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(labelText: 'Duración en minutos'),
            validator: (v) {
              final n = int.tryParse(v ?? '');
              return n == null || n < 1 || n > 480
                  ? 'Entre 1 y 480 minutos.'
                  : null;
            },
          ),
          const SizedBox(height: 20),
          TextFormField(
            controller: _banner,
            enabled: !_working,
            maxLength: 512,
            decoration: const InputDecoration(
              labelText: 'Imagen de portada (URL HTTPS, opcional)',
            ),
            validator: (v) {
              if (v == null || v.trim().isEmpty) return null;
              final uri = Uri.tryParse(v.trim());
              return uri?.scheme == 'https' && uri!.host.isNotEmpty
                  ? null
                  : 'Usa una dirección HTTPS válida.';
            },
          ),
          const SizedBox(height: 20),
          const Notice(
            'Esta información será pública cuando tu ficha esté verificada y publicada. Las tarifas nuevas no modifican el importe de citas ya acordadas.',
            icon: Icons.public_outlined,
          ),
        ],
      ),
    ),
  );
}

class VerificationScreen extends StatefulWidget {
  const VerificationScreen({super.key, required this.controller});
  final ClinicalController controller;
  @override
  State<VerificationScreen> createState() => _VerificationScreenState();
}

class _VerificationScreenState extends State<VerificationScreen> {
  final _form = GlobalKey<FormState>();
  final _license = TextEditingController(),
      _specialty = TextEditingController(),
      _document = TextEditingController();
  Verification? _verification;
  bool _loading = true, _working = false;
  String? _error;
  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _license.dispose();
    _specialty.dispose();
    _document.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final result = await widget.controller.repository.verification(
        widget.controller.profile!.id,
      );
      if (mounted) {
        setState(() => _verification = result);
        _license.text = result?.license ?? '';
        _specialty.text = result?.specialty ?? '';
        _document.text = result?.documentRef ?? '';
      }
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'No se pudo consultar tu verificación.');
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _send() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _working = true);
    try {
      await widget.controller.repository.requestVerification(
        widget.controller.profile!.id,
        {
          'licenseNumber': _license.text.trim(),
          'specialty': _specialty.text.trim(),
          'documentRef': _document.text.trim(),
        },
      );
      await widget.controller.refresh();
      await _load();
      if (mounted) showMessage(context, 'Credenciales enviadas a revisión.');
    } catch (e) {
      if (mounted) showError(context, e);
    } finally {
      if (mounted) setState(() => _working = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final locked = ['APPROVED', 'PENDING'].contains(_verification?.status);
    return PageScaffold(
      title: 'Verificación profesional',
      child: Form(
        key: _form,
        child: ListView(
          padding: const EdgeInsets.all(18),
          children: [
            const ClinicalHeading(
              'Construyamos confianza',
              'La revisión de credenciales la realiza personal autorizado.',
            ),
            const SizedBox(height: 22),
            if (_loading)
              const Center(child: CircularProgressIndicator())
            else if (_error != null)
              EmptyState(
                'No pudimos cargar',
                _error!,
                action: OutlinedButton(
                  onPressed: () {
                    setState(() {
                      _error = null;
                      _loading = true;
                    });
                    _load();
                  },
                  child: const Text('Reintentar'),
                ),
              )
            else ...[
              if (_verification != null) ...[
                StatusBadge.forStatus(_verification!.status),
                const SizedBox(height: 18),
                if (_verification!.rejection?.isNotEmpty == true) ...[
                  Notice(_verification!.rejection!, error: true),
                  const SizedBox(height: 18),
                ],
              ],
              CredentialFieldLabel(
                label: 'Número de colegiatura o licencia',
                infoButtonKey: const Key('info-license'),
                onInfoTap: () => showCredentialInfoSheet(
                  context,
                  highlighted: CredentialFieldTopic.license,
                ),
              ),
              const SizedBox(height: 8),
              TextFormField(
                controller: _license,
                enabled: !locked && !_working,
                maxLength: 120,
                decoration: const InputDecoration(
                  hintText: 'Ej.: C.Ps.P. 41892',
                ),
                validator: (v) => v?.trim().isEmpty != false
                    ? 'Escribe tu número de licencia.'
                    : null,
              ),
              const SizedBox(height: 16),
              CredentialFieldLabel(
                label: 'Especialidad acreditada',
                infoButtonKey: const Key('info-specialty'),
                onInfoTap: () => showCredentialInfoSheet(
                  context,
                  highlighted: CredentialFieldTopic.specialty,
                ),
              ),
              const SizedBox(height: 8),
              TextFormField(
                controller: _specialty,
                enabled: !locked && !_working,
                maxLength: 100,
                decoration: const InputDecoration(
                  hintText: 'Ej.: Psicología Clínica y de la Salud',
                ),
                validator: (v) => v?.trim().isEmpty != false
                    ? 'Indica tu especialidad.'
                    : null,
              ),
              const SizedBox(height: 16),
              CredentialFieldLabel(
                label: 'Documento de respaldo',
                infoButtonKey: const Key('info-document'),
                onInfoTap: () => showCredentialInfoSheet(
                  context,
                  highlighted: CredentialFieldTopic.documentRef,
                ),
              ),
              const SizedBox(height: 8),
              TextFormField(
                controller: _document,
                enabled: !locked && !_working,
                maxLength: 512,
                decoration: const InputDecoration(
                  hintText: 'private://credenciales/…',
                ),
                validator: (v) =>
                    v?.trim().startsWith('private://') == true &&
                        v!.trim().length > 10
                    ? null
                    : 'Usa una referencia privada válida.',
              ),
              const SizedBox(height: 18),
              const Notice(
                'Usa la referencia privada proporcionada por el equipo de verificación. Esta pantalla registra esa referencia; no sube archivos ni publica tus documentos.',
                icon: Icons.description_outlined,
              ),
              const SizedBox(height: 22),
              if (!locked)
                FilledButton(
                  onPressed: _working ? null : _send,
                  child: Text(_working ? 'Enviando…' : 'Enviar a revisión'),
                ),
              if (_verification?.status == 'PENDING')
                const Notice(
                  'Tu solicitud está en revisión. Podrás publicar la ficha cuando se apruebe.',
                  icon: Icons.hourglass_top,
                ),
              if (_verification?.status == 'APPROVED')
                const Notice(
                  'Tus credenciales están aprobadas. Puedes publicar tu ficha desde el perfil.',
                  icon: Icons.verified_user_outlined,
                ),
            ],
          ],
        ),
      ),
    );
  }
}
