import 'package:safediary_clinical/shared/domain/models/clinical_models.dart';

class CoordinationMessage {
  const CoordinationMessage(this.id, this.senderId, this.body, this.sentAt);
  final int id, senderId;
  final String body;
  final DateTime sentAt;
  factory CoordinationMessage.fromJson(Json j) => CoordinationMessage(
    asInt(j['id']),
    asInt(j['senderAccountId']),
    j['body'] as String,
    asDate(j['sentAt'])!,
  );
}

class ContactRequest {
  const ContactRequest({
    required this.id,
    required this.patientId,
    required this.clinicianId,
    required this.status,
    required this.createdAt,
    this.lastMessage,
  });
  final int id, patientId, clinicianId;
  final String status;
  final DateTime createdAt;
  final CoordinationMessage? lastMessage;
  bool get isOpen => status == 'PENDING' || status == 'ACCEPTED';
  String get patientLabel => 'Paciente #$patientId';
  factory ContactRequest.fromJson(Json j) => ContactRequest(
    id: asInt(j['id']),
    patientId: asInt(j['patientAccountId']),
    clinicianId: asInt(j['clinicianId']),
    status: j['status'] as String,
    createdAt: asDate(j['createdAt'])!,
    lastMessage: j['lastMessage'] == null
        ? null
        : CoordinationMessage.fromJson(j['lastMessage'] as Json),
  );
}
