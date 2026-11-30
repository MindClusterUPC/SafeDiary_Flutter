import 'dart:async';

import 'package:flutter/material.dart';

import 'package:safediary_clinical/agenda/presentation/views/agenda_screen.dart';
import 'package:safediary_clinical/app/clinical_controller.dart';
import 'package:safediary_clinical/patients/presentation/views/patients_screen.dart';
import 'package:safediary_clinical/payments/presentation/views/payments_screen.dart';
import 'package:safediary_clinical/shared/presentation/components/components.dart';
import 'package:safediary_clinical/shared/presentation/theme.dart';
import 'package:safediary_clinical/shared/presentation/views/onboarding_screen.dart';
import 'package:safediary_clinical/shared/presentation/views/profile_screen.dart';

class ClinicalShell extends StatefulWidget {
  const ClinicalShell({super.key, required this.controller});
  final ClinicalController controller;
  @override
  State<ClinicalShell> createState() => _ClinicalShellState();
}

class _ClinicalShellState extends State<ClinicalShell>
    with WidgetsBindingObserver {
  int _tab = 0;
  Timer? _timer;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _startUpdates();
  }

  void _startUpdates() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 15), (_) {
      if (mounted && ModalRoute.of(context)?.isCurrent == true) {
        unawaited(widget.controller.refresh(silent: true));
      }
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      unawaited(widget.controller.refresh(silent: true));
      _startUpdates();
    } else {
      _timer?.cancel();
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  void _openProfile() => Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => ProfileScreen(controller: widget.controller),
    ),
  );
  @override
  Widget build(BuildContext context) {
    final controller = widget.controller;
    final initialLoading =
        controller.loading &&
        controller.profile == null &&
        controller.loadError == null;
    if (!initialLoading && controller.shouldShowOnboarding) {
      return PsychologistOnboardingScreen(controller: controller);
    }
    final initials = controller.profile?.initials;
    return Scaffold(
      appBar: AppBar(
        title: BrandTitle(
          section: ['AGENDA CLÍNICA', 'PACIENTES', 'PAGOS E INGRESOS'][_tab],
        ),
        actions: [
          IconButton(
            tooltip: 'Perfil profesional y configuración',
            key: const Key('open-profile'),
            onPressed: _openProfile,
            icon: CircleAvatar(
              radius: 19,
              backgroundColor: ClinicalColors.mint,
              child: Text(
                initials == null || initials.isEmpty ? 'PS' : initials,
                style: const TextStyle(
                  fontSize: 12,
                  color: ClinicalColors.teal,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
          const SizedBox(width: 10),
        ],
      ),
      body: SafeArea(
        child:
            controller.loading &&
                controller.profile == null &&
                controller.loadError == null
            ? const Center(child: CircularProgressIndicator())
            : controller.profileMissing
            ? Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  children: [
                    const ClinicalHeading(
                      'Tu práctica empieza aquí',
                      'Completa tu ficha profesional para abrir tu agenda y recibir solicitudes.',
                    ),
                    const SizedBox(height: 24),
                    EmptyState(
                      'Prepara tu perfil profesional',
                      'Agrega tu enfoque, especialidades y tarifa. La publicación requiere la aprobación de tus credenciales.',
                      icon: Icons.badge_outlined,
                      action: FilledButton(
                        onPressed: _openProfile,
                        child: const Text('Completar mi perfil'),
                      ),
                    ),
                  ],
                ),
              )
            : Column(
                children: [
                  if (controller.loading)
                    const LinearProgressIndicator(minHeight: 2),
                  if (controller.loadError != null)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                      child: Notice(controller.loadError!, error: true),
                    ),
                  Expanded(
                    child: IndexedStack(
                      index: _tab,
                      children: [
                        AgendaScreen(controller: controller),
                        PatientsScreen(controller: controller),
                        PaymentsScreen(controller: controller),
                      ],
                    ),
                  ),
                ],
              ),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: (index) {
          setState(() => _tab = index);
          if (index == 2) unawaited(controller.payments.refresh());
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.calendar_month_outlined),
            selectedIcon: Icon(Icons.calendar_month),
            label: 'Agenda',
          ),
          NavigationDestination(
            icon: Icon(Icons.people_outline),
            selectedIcon: Icon(Icons.people),
            label: 'Pacientes',
          ),
          NavigationDestination(
            icon: Icon(Icons.account_balance_wallet_outlined),
            selectedIcon: Icon(Icons.account_balance_wallet),
            label: 'Pagos',
          ),
        ],
      ),
    );
  }
}
