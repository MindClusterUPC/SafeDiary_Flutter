import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import 'package:safediary_clinical/app/clinical_controller.dart';
import 'package:safediary_clinical/shared/domain/services/agenda_time.dart';
import 'package:safediary_clinical/shared/infrastructure/network/api_client.dart';
import 'package:safediary_clinical/shared/presentation/components/components.dart';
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
  bool _loading = true, _working = false;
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

  Future<void> _connect() async {
    setState(() => _working = true);
    try {
      final result = await widget.controller.payments.repository.connect(
        widget.controller.user!,
      );
      final uri = Uri.tryParse(result.url ?? '');
      if (uri == null ||
          uri.scheme != 'https' ||
          !await launchUrl(uri, mode: LaunchMode.externalApplication)) {
        throw const ApiException(
          0,
          'No se pudo abrir la configuración de cobros. Inténtalo de nuevo.',
        );
      }
    } catch (e) {
      if (mounted) showError(context, e);
    } finally {
      if (mounted) setState(() => _working = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    final account = c.payments.account;
    final profile = c.profile;
    return RefreshIndicator(
      onRefresh: _refresh,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(18, 20, 18, 24),
        children: [
          const ClinicalHeading(
            'Tu práctica, en equilibrio',
            'Tu tarifa y la configuración de cobros, con claridad.',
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
                const Row(
                  children: [
                    Icon(
                      Icons.account_balance_wallet_outlined,
                      color: Color(0xFF9EE7D6),
                      size: 20,
                    ),
                    SizedBox(width: 10),
                    Text(
                      'CUENTA DE COBROS',
                      style: TextStyle(
                        fontSize: 11,
                        letterSpacing: 1.2,
                        color: Colors.white70,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                Text(
                  _loading
                      ? 'Consultando…'
                      : c.payments.error != null
                      ? 'Estado no disponible'
                      : account?.ready == true
                      ? 'Lista para recibir'
                      : account?.detailsSubmitted == true
                      ? 'En verificación'
                      : 'Por configurar',
                  style: const TextStyle(
                    fontSize: 27,
                    height: 1.2,
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 10),
                const Text(
                  'Tu información bancaria se gestiona de forma segura en Stripe.',
                  style: TextStyle(
                    fontSize: 12,
                    height: 1.5,
                    color: Colors.white70,
                  ),
                ),
                const SizedBox(height: 22),
                Row(
                  children: [
                    Expanded(
                      child: _AccountFlag(
                        'Cobros',
                        account?.chargesEnabled == true,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _AccountFlag(
                        'Desembolsos',
                        account?.payoutsEnabled == true,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 22),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: ClinicalColors.teal,
                    ),
                    onPressed: _working || _loading ? null : _connect,
                    icon: const Icon(Icons.account_balance_outlined),
                    label: Text(
                      _working
                          ? 'Preparando…'
                          : account?.ready == true
                          ? 'Revisar cuenta de cobros'
                          : 'Configurar cuenta de cobros',
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (c.payments.error != null) ...[
            const SizedBox(height: 16),
            Notice(c.payments.error!, error: true),
            TextButton(
              onPressed: _refresh,
              child: const Text('Reintentar consulta'),
            ),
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
            'Ingresos y retiros',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 14),
          const EmptyState(
            'Movimientos aún no disponibles',
            'SafeDiary todavía no dispone de consulta de saldos, historial de ingresos ni solicitudes de retiro para profesionales. Aquí no se muestran importes estimados.',
            icon: Icons.receipt_long_outlined,
          ),
          const SizedBox(height: 20),
          const Notice(
            'Configurar Stripe no realiza un cobro ni confirma una cita. Cada pago debe estar aprobado antes de confirmar la atención.',
            icon: Icons.shield_outlined,
          ),
        ],
      ),
    );
  }
}

class _AccountFlag extends StatelessWidget {
  const _AccountFlag(this.label, this.enabled);
  final String label;
  final bool enabled;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(12),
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
          enabled ? 'Habilitados' : 'Pendientes',
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: Colors.white,
          ),
        ),
      ],
    ),
  );
}
