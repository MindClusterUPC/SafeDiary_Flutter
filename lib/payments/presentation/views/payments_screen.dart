import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import 'package:safediary_clinical/agenda/domain/models/agenda_models.dart';
import 'package:safediary_clinical/agenda/presentation/views/appointment_screen.dart';
import 'package:safediary_clinical/app/clinical_controller.dart';
import 'package:safediary_clinical/shared/domain/services/agenda_time.dart';
import 'package:safediary_clinical/shared/infrastructure/network/api_client.dart';
import 'package:safediary_clinical/shared/presentation/components/components.dart';
import 'package:safediary_clinical/shared/presentation/components/stripe_connect_webview_dialog.dart';
import 'package:safediary_clinical/shared/presentation/theme.dart';
import 'package:safediary_clinical/shared/presentation/views/profile_screen.dart';

class PaymentsScreen extends StatefulWidget {
  const PaymentsScreen({super.key, required this.controller});
  final ClinicalController controller;
  @override
  State<PaymentsScreen> createState() => _PaymentsScreenState();
}

class _PaymentsScreenState extends State<PaymentsScreen>
    with WidgetsBindingObserver {
  bool _loading = true;
  String? _lastOnboardingUrl;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _refresh();
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _refresh();
  }

  Future<void> _refresh() async {
    await widget.controller.payments.refresh();
    if (mounted) setState(() => _loading = false);
  }

  Future<void> _openExternalFallback(String url) async {
    final uri = Uri.tryParse(url);
    if (uri == null ||
        uri.scheme != 'https' ||
        !await launchUrl(uri, mode: LaunchMode.externalApplication)) {
      if (mounted) {
        showError(
          context,
          const ApiException(
            0,
            'No se pudo abrir Stripe Connect en el navegador externo.',
          ),
        );
      }
    }
  }

  Future<void> _connect() async {
    final user = widget.controller.user;
    if (user == null) return;
    try {
      final result = await widget.controller.payments.startOnboarding(user);
      if (!mounted || result == null) return;
      final url = result.url?.trim() ?? '';
      final uri = Uri.tryParse(url);
      if (uri == null || uri.scheme != 'https') {
        throw const ApiException(
          0,
          'No se pudo preparar la configuración de cobros. Inténtalo de nuevo.',
        );
      }
      _lastOnboardingUrl = url;

      final dialogResult = await showStripeConnectDialog(
        context,
        onboardingUrl: url,
      );
      if (!mounted) return;

      switch (dialogResult.outcome) {
        case StripeConnectOutcome.completed:
          widget.controller.payments.setFeedback(
            'Configuración enviada a Stripe. Actualizamos el estado de tu cuenta.',
          );
          await _refresh();
        case StripeConnectOutcome.simulated:
          widget.controller.payments.setFeedback(
            'Entorno de prueba detectado (Stripe simulado). Estado actualizado.',
          );
          await _refresh();
        case StripeConnectOutcome.expired:
          widget.controller.payments.setFeedback(
            'El enlace de Stripe Connect expiró. Puedes generar uno nuevo ahora.',
          );
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: const Text('El enlace de Stripe expiró.'),
                action: SnackBarAction(
                  label: 'Generar nuevo',
                  onPressed: _connect,
                ),
              ),
            );
          }
        case StripeConnectOutcome.failed:
          final msg =
              dialogResult.errorMessage ??
              'No se pudo cargar Stripe Connect dentro de la app.';
          widget.controller.payments.setFeedback(null);
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(msg),
                action: _lastOnboardingUrl != null
                    ? SnackBarAction(
                        label: 'Abrir en navegador',
                        onPressed: () =>
                            _openExternalFallback(_lastOnboardingUrl!),
                      )
                    : null,
              ),
            );
          }
        case StripeConnectOutcome.cancelled:
          await _refresh();
      }
    } catch (e) {
      if (mounted) showError(context, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    return ListenableBuilder(
      listenable: c,
      builder: (context, _) {
        final account = c.payments.account;
        final profile = c.profile;
        final working = c.payments.connecting;
        final appointments = c.agenda.appointments;
        final confirmed =
            appointments.where((a) => a.status == 'CONFIRMED').toList()
              ..sort((a, b) => b.start.compareTo(a.start));
        final held = appointments.where((a) => a.status == 'HELD').toList()
          ..sort((a, b) => b.start.compareTo(a.start));
        final recentBillable = [...held, ...confirmed].take(5).toList();

        return RefreshIndicator(
          onRefresh: _refresh,
          child: ListView(
        padding: const EdgeInsets.fromLTRB(18, 20, 18, 24),
        children: [
          const ClinicalHeading(
            'Tu práctica, en equilibrio',
            'Tu tarifa, tu cuenta Stripe Connect y el estado de cobro de tus citas.',
          ),
          const SizedBox(height: 22),
          Container(
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(22),
              gradient: const LinearGradient(
                colors: [
                  ClinicalColors.navy,
                  Color(0xFF153B50),
                  Color(0xFF033E3A),
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(
                      Icons.account_balance_wallet_outlined,
                      color: Color(0xFF9EE7D6),
                      size: 20,
                    ),
                    const SizedBox(width: 10),
                    const Expanded(
                      child: Text(
                        'CUENTA DE COBROS',
                        style: TextStyle(
                          fontSize: 11,
                          letterSpacing: 1.2,
                          color: Colors.white70,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    if (account?.maskedAccountId != null)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: .12),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          account!.maskedAccountId!,
                          style: const TextStyle(
                            fontSize: 11,
                            color: Color(0xFF9EE7D6),
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 20),
                Text(
                  _loading
                      ? 'Consultando…'
                      : c.payments.error != null
                      ? 'Estado no disponible'
                      : account?.ready == true
                      ? 'Lista para recibir'
                      : account?.pendingVerification == true
                      ? 'En verificación'
                      : 'Por configurar',
                  style: const TextStyle(
                    fontSize: 27,
                    height: 1.2,
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  account?.ready == true
                      ? 'Tu cuenta Stripe Express está activa para recibir pagos divididos y desembolsos.'
                      : account?.pendingVerification == true
                      ? 'Stripe está verificando tus datos. Puedes revisar o completar información pendiente.'
                      : 'Tu información bancaria se gestiona de forma segura en Stripe.',
                  style: const TextStyle(
                    fontSize: 12,
                    height: 1.5,
                    color: Colors.white70,
                  ),
                ),
                const SizedBox(height: 20),
                Row(
                  children: [
                    Expanded(
                      child: _AccountFlag(
                        'Datos',
                        account?.detailsSubmitted == true,
                        enabledLabel: 'Enviados',
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _AccountFlag(
                        'Cobros',
                        account?.chargesEnabled == true,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _AccountFlag(
                        'Desembolsos',
                        account?.payoutsEnabled == true,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    key: const Key('payments-connect-button'),
                    style: FilledButton.styleFrom(
                      backgroundColor: ClinicalColors.teal,
                    ),
                    onPressed: working || _loading ? null : _connect,
                    icon: const Icon(Icons.account_balance_outlined),
                    label: Text(
                      working
                          ? 'Preparando enlace…'
                          : account?.ready == true
                          ? 'Revisar cuenta de cobros'
                          : account?.pendingVerification == true
                          ? 'Continuar verificación'
                          : 'Configurar cuenta de cobros',
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                SizedBox(
                  width: double.infinity,
                  child: TextButton.icon(
                    key: const Key('payments-refresh-button'),
                    style: TextButton.styleFrom(
                      foregroundColor: Colors.white70,
                    ),
                    onPressed: working || _loading ? null : _refresh,
                    icon: const Icon(Icons.refresh, size: 18),
                    label: const Text('Actualizar estado'),
                  ),
                ),
              ],
            ),
          ),
          if (c.payments.feedbackMessage != null) ...[
            const SizedBox(height: 14),
            Notice(
              c.payments.feedbackMessage!,
              icon: Icons.check_circle_outline,
            ),
          ],
          if (c.payments.error != null) ...[
            const SizedBox(height: 14),
            Notice(c.payments.error!, error: true),
          ],
          const SizedBox(height: 26),
          Text(
            'Tu tarifa pública',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 8),
          const Text(
            'La información que ven los pacientes al explorar tu ficha.',
            style: TextStyle(color: ClinicalColors.secondary, fontSize: 12),
          ),
          const SizedBox(height: 14),
          if (profile != null)
            ClinicalCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const CircleAvatar(
                        backgroundColor: ClinicalColors.mint,
                        child: Icon(
                          Icons.timer_outlined,
                          color: ClinicalColors.teal,
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Consulta de ${profile.rate.minutes} minutos',
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                            const SizedBox(height: 5),
                            Text(
                              money(profile.rate.amount, profile.rate.currency),
                              style: const TextStyle(
                                fontSize: 24,
                                color: ClinicalColors.navy,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        tooltip: 'Editar tarifa y perfil',
                        onPressed: () => Navigator.push(
                          context,
                          MaterialPageRoute<void>(
                            builder: (_) => ProfileFormScreen(controller: c),
                          ),
                        ),
                        icon: const Icon(Icons.edit_outlined),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  StatusBadge.forStatus(profile.publication),
                  const SizedBox(height: 16),
                  Text(
                    profile.name,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 5),
                  Text(
                    profile.title,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Las citas acordadas conservan el importe que tenía su propuesta.',
                    style: TextStyle(
                      fontSize: 12,
                      color: ClinicalColors.secondary,
                    ),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 26),
          Text(
            'Resumen de citas de tu agenda',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 8),
          const Text(
            'Importes registrados en tus citas visibles del periodo actual.',
            style: TextStyle(color: ClinicalColors.secondary, fontSize: 12),
          ),
          const SizedBox(height: 14),
          if (confirmed.isEmpty && held.isEmpty)
            const EmptyState(
              'Sin citas con cobro en este periodo',
              'Cuando un paciente acepte una propuesta o confirme el pago de una cita, verás aquí el resumen de importes de tu agenda.',
              icon: Icons.receipt_long_outlined,
            )
          else ...[
            Row(
              children: [
                Expanded(
                  child: _SummaryMetricCard(
                    title: 'Confirmadas',
                    count: confirmed.length,
                    amountLabel: _sumLabel(confirmed),
                    accent: ClinicalColors.teal,
                    background: ClinicalColors.mint,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _SummaryMetricCard(
                    title: 'Pendientes de pago',
                    count: held.length,
                    amountLabel: _sumLabel(held),
                    accent: ClinicalColors.amber,
                    background: ClinicalColors.amberBg,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            ClinicalCard(
              padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 14),
              child: Column(
                children: [
                  for (var i = 0; i < recentBillable.length; i++) ...[
                    if (i > 0)
                      const Divider(height: 1, color: ClinicalColors.border),
                    _AppointmentPaymentRow(
                      appointment: recentBillable[i],
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute<void>(
                          builder: (_) => AppointmentScreen(
                            controller: c,
                            appointment: recentBillable[i],
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
          const SizedBox(height: 20),
          const Notice(
            'Los saldos netos, comisiones y transferencias bancarias se administran directamente en tu panel de Stripe. Configurar Stripe no realiza un cobro ni confirma una cita.',
            icon: Icons.shield_outlined,
          ),
        ],
      ),
    );
      },
    );
  }
}

String _sumLabel(List<Appointment> items) {
  if (items.isEmpty) return '—';
  final totals = <String, double>{};
  for (final item in items) {
    totals.update(
      item.currency,
      (v) => v + item.amount,
      ifAbsent: () => item.amount,
    );
  }
  return totals.entries.map((e) => money(e.value, e.key)).join(' · ');
}

class _AccountFlag extends StatelessWidget {
  const _AccountFlag(
    this.label,
    this.enabled, {
    this.enabledLabel = 'Habilitados',
  });
  final String label;
  final bool enabled;
  final String enabledLabel;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(11),
    decoration: BoxDecoration(
      color: Colors.white.withValues(alpha: .09),
      borderRadius: BorderRadius.circular(12),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(fontSize: 11, color: Colors.white70),
        ),
        const SizedBox(height: 6),
        Text(
          enabled ? enabledLabel : 'Pendiente',
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w600,
            color: enabled ? const Color(0xFF9EE7D6) : Colors.white,
          ),
        ),
      ],
    ),
  );
}

class _SummaryMetricCard extends StatelessWidget {
  const _SummaryMetricCard({
    required this.title,
    required this.count,
    required this.amountLabel,
    required this.accent,
    required this.background,
  });
  final String title;
  final int count;
  final String amountLabel;
  final Color accent;
  final Color background;

  @override
  Widget build(BuildContext context) => ClinicalCard(
    padding: const EdgeInsets.all(16),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color: background,
            borderRadius: BorderRadius.circular(999),
          ),
          child: Text(
            '$count ${count == 1 ? 'cita' : 'citas'}',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: accent,
            ),
          ),
        ),
        const SizedBox(height: 10),
        Text(
          title,
          style: const TextStyle(
            fontSize: 12,
            color: ClinicalColors.secondary,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          amountLabel,
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: ClinicalColors.navy,
          ),
        ),
      ],
    ),
  );
}

class _AppointmentPaymentRow extends StatelessWidget {
  const _AppointmentPaymentRow({
    required this.appointment,
    required this.onTap,
  });
  final Appointment appointment;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    borderRadius: BorderRadius.circular(12),
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 4),
      child: Row(
        children: [
          CircleAvatar(
            radius: 18,
            backgroundColor: appointment.confirmed
                ? ClinicalColors.mint
                : ClinicalColors.amberBg,
            child: Icon(
              appointment.confirmed
                  ? Icons.check_circle_outline
                  : Icons.schedule_outlined,
              size: 18,
              color: appointment.confirmed
                  ? ClinicalColors.teal
                  : ClinicalColors.amber,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Paciente #${appointment.patientId}',
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    color: ClinicalColors.navy,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '${appointmentLabel(appointment.start)} · ${appointment.minutes} min',
                  style: const TextStyle(
                    fontSize: 12,
                    color: ClinicalColors.secondary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                money(appointment.amount, appointment.currency),
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  color: ClinicalColors.navy,
                ),
              ),
              const SizedBox(height: 4),
              StatusBadge.forStatus(appointment.status),
            ],
          ),
        ],
      ),
    ),
  );
}
