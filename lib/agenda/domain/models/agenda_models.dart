import 'package:safediary_clinical/shared/domain/models/clinical_models.dart';

class Appointment {
  const Appointment({
    required this.id,
    required this.contactId,
    required this.patientId,
    required this.clinicianId,
    required this.start,
    required this.end,
    required this.status,
    required this.amount,
    required this.currency,
    this.accessOpens,
    this.accessCloses,
    this.holdExpires,
    this.paymentReference,
  });
  final int id, contactId, patientId, clinicianId;
  final DateTime start, end;
  final DateTime? accessOpens, accessCloses, holdExpires;
  final String status, currency;
  final String? paymentReference;
  bool get paymentBypassed =>
      paymentReference?.startsWith('dev-bypass-') == true;
  final double amount;
  int get minutes => end.difference(start).inMinutes;
  bool get confirmed => status == 'CONFIRMED';
  bool canJoin(DateTime now) =>
      confirmed &&
      accessOpens != null &&
      accessCloses != null &&
      !now.isBefore(accessOpens!) &&
      !now.isAfter(accessCloses!);
  bool canCloseAttention(ClinicalSession? session) =>
      confirmed &&
      session?.status == 'IN_PROGRESS' &&
      session?.clinicianJoinedAt != null;
  bool canRecordUnperformed(ClinicalSession? session, DateTime now) =>
      confirmed &&
      session != null &&
      ['SCHEDULED', 'IN_PROGRESS'].contains(session.status) &&
      session.clinicianJoinedAt == null &&
      !now.isBefore(end);
  bool canRecordOutcome(
    String outcome,
    ClinicalSession? session,
    DateTime now,
  ) => switch (outcome) {
    'COMPLETED' => canCloseAttention(session),
    'NO_SHOW' || 'NOT_HELD' =>
      canCloseAttention(session) || canRecordUnperformed(session, now),
    _ => false,
  };
  factory Appointment.fromJson(Json j) => Appointment(
    id: asInt(j['id']),
    contactId: asInt(j['contactRequestId']),
    patientId: asInt(j['patientAccountId']),
    clinicianId: asInt(j['clinicianId']),
    start: asDate(j['startsAt'])!,
    end: asDate(j['endsAt'])!,
    status: j['status'] as String,
    amount: (j['amount'] as num).toDouble(),
    currency: j['currency'] as String,
    accessOpens: asDate(j['accessOpensAt']),
    accessCloses: asDate(j['accessClosesAt']),
    holdExpires: asDate(j['holdExpiresAt']),
    paymentReference: j['paymentReference'] as String?,
  );
}

class BookableSlot {
  const BookableSlot(this.start, this.end, this.availability);
  final DateTime start, end;
  final String availability;
  bool get free => availability == 'FREE';
  factory BookableSlot.fromJson(Json j) => BookableSlot(
    asDate(j['startsAt'])!,
    asDate(j['endsAt'])!,
    j['availability'] as String,
  );
}

class ClinicalSession {
  const ClinicalSession(
    this.status,
    this.startedAt,
    this.endedAt,
    this.minutes,
    this.joinUrl, {
    this.clinicianJoinedAt,
  });
  final String status;
  final DateTime? startedAt, endedAt;
  final DateTime? clinicianJoinedAt;
  final int minutes;
  final String? joinUrl;
  factory ClinicalSession.fromJson(Json j) => ClinicalSession(
    j['status'] as String,
    asDate(j['startedAt']),
    asDate(j['endedAt']),
    asInt(j['attendedMinutes']),
    j['joinUrl'] as String?,
    clinicianJoinedAt: asDate(j['clinicianJoinedAt']),
  );
}

class AuthorizedSummary {
  const AuthorizedSummary(
    this.from,
    this.to,
    this.emotions,
    this.triggers,
    this.narrative,
    this.highlights,
  );
  final String from, to, narrative;
  final List<String> emotions, triggers, highlights;
  factory AuthorizedSummary.fromJson(Json j) => AuthorizedSummary(
    j['periodStart'] as String,
    j['periodEnd'] as String,
    List<String>.from(j['dominantEmotions'] as List),
    List<String>.from(j['keyTriggers'] as List),
    j['synthesisNarrative'] as String,
    List<String>.from(j['highlights'] as List),
  );
}
