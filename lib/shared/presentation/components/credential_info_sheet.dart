import 'package:flutter/material.dart';

import 'package:safediary_clinical/shared/presentation/theme.dart';

/// Topics covered by the credential verification helper bottom sheet.
enum CredentialFieldTopic { license, specialty, documentRef }

/// Label row paired with a high-contrast `(i)` button that opens field help.
class CredentialFieldLabel extends StatelessWidget {
  const CredentialFieldLabel({
    super.key,
    required this.label,
    required this.onInfoTap,
    this.infoButtonKey,
    this.tooltip,
  });

  final String label;
  final VoidCallback onInfoTap;
  final Key? infoButtonKey;
  final String? tooltip;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(
        child: Text(
          label.toUpperCase(),
          style: const TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.4,
            color: ClinicalColors.secondary,
          ),
        ),
      ),
      const SizedBox(width: 8),
      Tooltip(
        message: tooltip ?? 'Ver formato y dónde obtener este dato',
        child: Material(
          color: ClinicalColors.mint,
          shape: const CircleBorder(),
          child: InkWell(
            key: infoButtonKey,
            customBorder: const CircleBorder(),
            onTap: onInfoTap,
            child: const Padding(
              padding: EdgeInsets.all(6),
              child: Icon(
                Icons.info_outline,
                size: 18,
                color: ClinicalColors.teal,
              ),
            ),
          ),
        ),
      ),
    ],
  );
}

/// Shows a modal bottom sheet explaining expected format and where to obtain
/// each credential verification field.
Future<void> showCredentialInfoSheet(
  BuildContext context, {
  CredentialFieldTopic? highlighted,
}) => showModalBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  backgroundColor: Colors.white,
  shape: const RoundedRectangleBorder(
    borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
  ),
  builder: (sheetContext) => SafeArea(
    top: false,
    child: ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(sheetContext).height * 0.86,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 38,
                    height: 4,
                    decoration: BoxDecoration(
                      color: const Color(0xFFCBD5E1),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '¿Cómo completar cada campo?',
                            style: Theme.of(sheetContext).textTheme.titleLarge,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Formato esperado y dónde obtener tu información oficial',
                            style: Theme.of(sheetContext).textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton(
                      tooltip: 'Cerrar',
                      onPressed: () => Navigator.pop(sheetContext),
                      style: IconButton.styleFrom(
                        backgroundColor: ClinicalColors.soft,
                        foregroundColor: ClinicalColors.navy,
                      ),
                      icon: const Icon(Icons.close, size: 18),
                    ),
                  ],
                ),
              ],
            ),
          ),
          Flexible(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _CredentialGuideCard(
                    title: '1. Número de colegiatura o licencia',
                    example: 'C.Ps.P. 41892',
                    source:
                        'Dónde obtenerlo: Carné físico o constancia de habilitación vigente en el portal de tu Colegio de Psicólogos.',
                    highlighted: highlighted == CredentialFieldTopic.license,
                  ),
                  const SizedBox(height: 12),
                  _CredentialGuideCard(
                    title: '2. Especialidad acreditada',
                    example: 'Psicología Clínica y de la Salud (RNE 04821)',
                    source:
                        'Dónde obtenerlo: Título de segunda especialidad o registro oficial emitido por tu universidad o entidad reguladora.',
                    highlighted: highlighted == CredentialFieldTopic.specialty,
                  ),
                  const SizedBox(height: 12),
                  _CredentialGuideCard(
                    title: '3. Documento de respaldo (private://)',
                    example: 'private://credenciales/cpsp-41892.pdf',
                    source:
                        'Dónde obtenerlo: Referencia privada asignada por el equipo de verificación SafeDiary tras validar tu constancia PDF por correo.',
                    highlighted:
                        highlighted == CredentialFieldTopic.documentRef,
                  ),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 18),
            child: FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: ClinicalColors.teal,
              ),
              onPressed: () => Navigator.pop(sheetContext),
              child: const Text('Entendido'),
            ),
          ),
        ],
      ),
    ),
  ),
);

class _CredentialGuideCard extends StatelessWidget {
  const _CredentialGuideCard({
    required this.title,
    required this.example,
    required this.source,
    required this.highlighted,
  });

  final String title;
  final String example;
  final String source;
  final bool highlighted;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: highlighted ? Colors.white : ClinicalColors.soft,
      borderRadius: BorderRadius.circular(14),
      border: Border.all(
        color: highlighted ? ClinicalColors.teal : ClinicalColors.border,
        width: highlighted ? 1.5 : 1,
      ),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                title,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: ClinicalColors.navy,
                ),
              ),
            ),
            if (highlighted) ...[
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: ClinicalColors.mint,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: const Text(
                  'Campo seleccionado',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: ClinicalColors.teal,
                  ),
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: 8),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          decoration: BoxDecoration(
            color: highlighted ? ClinicalColors.soft : Colors.white,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            runSpacing: 4,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: ClinicalColors.mint,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: const Text(
                  'Ejemplo',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: ClinicalColors.teal,
                  ),
                ),
              ),
              Text(
                example,
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: ClinicalColors.text,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        Text(
          source,
          style: const TextStyle(
            fontSize: 12,
            height: 1.45,
            color: ClinicalColors.secondary,
          ),
        ),
      ],
    ),
  );
}
