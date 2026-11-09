import 'package:flutter/material.dart';

import 'package:safediary_clinical/shared/infrastructure/network/api_client.dart';
import 'package:safediary_clinical/shared/domain/services/agenda_time.dart';
import 'package:safediary_clinical/shared/domain/models/clinical_models.dart';
import 'package:safediary_clinical/shared/presentation/theme.dart';

class ClinicalCard extends StatelessWidget {
  const ClinicalCard({
    super.key,
    required this.child,
    this.color = Colors.white,
    this.padding = const EdgeInsets.all(18),
  });
  final Widget child;
  final Color color;
  final EdgeInsets padding;
  @override
  Widget build(BuildContext context) => Card(
    color: color,
    child: Padding(padding: padding, child: child),
  );
}

class StatusBadge extends StatelessWidget {
  const StatusBadge(
    this.label, {
    super.key,
    this.color = ClinicalColors.teal,
    this.background = ClinicalColors.mint,
    this.icon,
  });
  final String label;
  final Color color, background;
  final IconData? icon;
  factory StatusBadge.forStatus(String status) {
    final pending = ['PENDING', 'HELD', 'REQUESTED', 'DRAFT'].contains(status);
    final negative = [
      'REJECTED',
      'CANCELLED',
      'EXPIRED',
      'NO_SHOW',
    ].contains(status);
    return StatusBadge(
      statusLabel(status),
      color: negative
          ? ClinicalColors.error
          : pending
          ? ClinicalColors.amber
          : ClinicalColors.teal,
      background: negative
          ? const Color(0xFFFFEDEE)
          : pending
          ? ClinicalColors.amberBg
          : ClinicalColors.mint,
    );
  }
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
    decoration: BoxDecoration(
      color: background,
      borderRadius: BorderRadius.circular(20),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (icon != null) ...[
          Icon(icon, size: 14, color: color),
          const SizedBox(width: 5),
        ],
        Flexible(
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12,
              color: color,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    ),
  );
}

class ClinicalHeading extends StatelessWidget {
  const ClinicalHeading(this.title, this.subtitle, {super.key, this.eyebrow});
  final String title, subtitle;
  final String? eyebrow;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      if (eyebrow != null) ...[
        Text(
          eyebrow!,
          style: const TextStyle(
            fontSize: 11,
            letterSpacing: 1.3,
            color: ClinicalColors.teal,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 6),
      ],
      Text(title, style: Theme.of(context).textTheme.headlineMedium),
      const SizedBox(height: 6),
      Text(subtitle, style: Theme.of(context).textTheme.bodySmall),
    ],
  );
}

class EmptyState extends StatelessWidget {
  const EmptyState(
    this.title,
    this.message, {
    super.key,
    this.icon = Icons.event_available_outlined,
    this.action,
  });
  final String title, message;
  final IconData icon;
  final Widget? action;
  @override
  Widget build(BuildContext context) => ClinicalCard(
    child: Column(
      children: [
        CircleAvatar(
          radius: 28,
          backgroundColor: ClinicalColors.mint,
          child: Icon(icon, size: 28, color: ClinicalColors.teal),
        ),
        const SizedBox(height: 16),
        Text(
          title,
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 8),
        Text(
          message,
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.bodySmall,
        ),
        if (action != null) ...[const SizedBox(height: 16), action!],
      ],
    ),
  );
}

class Notice extends StatelessWidget {
  const Notice(
    this.text, {
    super.key,
    this.error = false,
    this.icon = Icons.lock_outline,
  });
  final String text;
  final bool error;
  final IconData icon;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: error ? const Color(0xFFFFEEEE) : ClinicalColors.mint,
      borderRadius: BorderRadius.circular(16),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(
          error ? Icons.info_outline : icon,
          size: 18,
          color: error ? ClinicalColors.error : ClinicalColors.teal,
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            text,
            style: TextStyle(
              fontSize: 12,
              height: 1.5,
              color: error ? ClinicalColors.error : ClinicalColors.teal,
            ),
          ),
        ),
      ],
    ),
  );
}

class PatientAvatar extends StatelessWidget {
  const PatientAvatar(this.id, {super.key, this.radius = 23});
  final int id;
  final double radius;
  @override
  Widget build(BuildContext context) => CircleAvatar(
    radius: radius,
    backgroundColor: ClinicalColors.mint,
    child: Text(
      'P$id',
      style: const TextStyle(
        color: ClinicalColors.teal,
        fontSize: 13,
        fontWeight: FontWeight.w700,
      ),
    ),
  );
}

class AppointmentTile extends StatelessWidget {
  const AppointmentTile(this.appointment, {super.key, required this.onTap});
  final Appointment appointment;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Card(
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 58,
              padding: const EdgeInsets.symmetric(vertical: 10),
              decoration: BoxDecoration(
                color: ClinicalColors.soft,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Column(
                children: [
                  Text(
                    hourLabel(appointment.start),
                    style: const TextStyle(
                      color: ClinicalColors.navy,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 6),
                  const Icon(
                    Icons.videocam_outlined,
                    color: ClinicalColors.teal,
                    size: 18,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Paciente #${appointment.patientId}',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 5),
                  Text(
                    fullDay(inLima(appointment.start)),
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  const SizedBox(height: 5),
                  Text(
                    '${appointment.minutes} min · ${money(appointment.amount, appointment.currency)}',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  const SizedBox(height: 9),
                  StatusBadge.forStatus(appointment.status),
                ],
              ),
            ),
            const Icon(Icons.chevron_right, color: ClinicalColors.secondary),
          ],
        ),
      ),
    ),
  );
}

class BrandTitle extends StatelessWidget {
  const BrandTitle({super.key, this.section});
  final String? section;
  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      ClipRRect(
        borderRadius: BorderRadius.circular(6),
        child: Image.asset(
          'assets/branding/safediary_logo.jpg',
          width: 30,
          height: 34,
          fit: BoxFit.cover,
        ),
      ),
      const SizedBox(width: 9),
      Flexible(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'SafeDiary',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: ClinicalColors.navy,
              ),
            ),
            Text(
              section ?? 'ESPACIO PROFESIONAL',
              style: const TextStyle(
                fontSize: 10,
                letterSpacing: .6,
                color: ClinicalColors.teal,
              ),
            ),
          ],
        ),
      ),
    ],
  );
}

class PageScaffold extends StatelessWidget {
  const PageScaffold({
    super.key,
    required this.title,
    required this.child,
    this.bottom,
    this.actions,
  });
  final String title;
  final Widget child;
  final Widget? bottom;
  final List<Widget>? actions;
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(title, style: Theme.of(context).textTheme.titleLarge),
      actions: actions,
    ),
    body: SafeArea(child: child),
    bottomNavigationBar: bottom == null
        ? null
        : Padding(
            padding: EdgeInsets.only(
              bottom: MediaQuery.viewInsetsOf(context).bottom,
            ),
            child: SafeArea(
              top: false,
              child: Padding(padding: const EdgeInsets.all(16), child: bottom),
            ),
          ),
  );
}

void showError(BuildContext context, Object error) {
  if (!context.mounted || error is SessionChangedException) return;
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Text(
        error is ApiException
            ? error.message
            : 'No se pudo completar la acción. Inténtalo de nuevo.',
      ),
    ),
  );
}

void showMessage(BuildContext context, String text) {
  if (context.mounted) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }
}

Future<bool> confirmAction(
  BuildContext context,
  String title,
  String message, {
  String confirm = 'Confirmar',
  bool destructive = false,
}) async =>
    await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Volver'),
          ),
          FilledButton(
            style: destructive
                ? FilledButton.styleFrom(backgroundColor: ClinicalColors.error)
                : null,
            onPressed: () => Navigator.pop(context, true),
            child: Text(confirm),
          ),
        ],
      ),
    ) ??
    false;
