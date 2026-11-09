typedef Json = Map<String, dynamic>;

int asInt(dynamic value) => (value as num).toInt();
DateTime? asDate(dynamic value) =>
    value == null ? null : DateTime.parse(value as String).toUtc();

class UserSession {
  const UserSession({
    required this.accountId,
    required this.email,
    required this.token,
    required this.expiresAt,
  });
  final int accountId;
  final String email;
  final String token;
  final DateTime expiresAt;

  factory UserSession.fromJson(Json json) {
    final token = json['accessToken'] as String? ?? '';
    final id = (json['accountId'] as num?)?.toInt() ?? 0;
    if (id <= 0 ||
        token.split('.').length != 3 ||
        json['role'] != 'PSYCHOLOGIST') {
      throw const FormatException(
        'La respuesta no corresponde a una sesión profesional válida.',
      );
    }
    return UserSession(
      accountId: id,
      email: json['email'] as String,
      token: token,
      expiresAt: DateTime.parse(json['expiresAt'] as String).toUtc(),
    );
  }
  bool get expired => !expiresAt.isAfter(DateTime.now().toUtc());
  Json toJson() => {
    'accountId': accountId,
    'email': email,
    'role': 'PSYCHOLOGIST',
    'accessToken': token,
    'expiresAt': expiresAt.toIso8601String(),
  };
}

class ConsultationRate {
  const ConsultationRate(this.amount, this.currency, this.minutes);
  final double amount;
  final String currency;
  final int minutes;
  factory ConsultationRate.fromJson(Json j) => ConsultationRate(
    (j['amount'] as num).toDouble(),
    j['currency'] as String,
    asInt(j['durationMinutes']),
  );
}

class ProfessionalProfile {
  const ProfessionalProfile({
    required this.id,
    required this.name,
    required this.title,
    required this.bio,
    required this.specialties,
    required this.rate,
    required this.verification,
    required this.publication,
    this.banner,
  });
  final int id;
  final String name, title, bio, verification, publication;
  final String? banner;
  final List<String> specialties;
  final ConsultationRate rate;
  bool get published => publication == 'PUBLISHED';
  bool get approved => verification == 'APPROVED';
  String get initials => name
      .replaceFirst(RegExp(r'^Demo\s*-\s*'), '')
      .split(RegExp(r'\s+'))
      .where((s) => s.isNotEmpty && !s.endsWith('.'))
      .take(2)
      .map((s) => s[0].toUpperCase())
      .join();
  factory ProfessionalProfile.fromJson(Json j) => ProfessionalProfile(
    id: asInt(j['id']),
    name: j['displayName'] as String,
    title: j['professionalTitle'] as String,
    bio: j['bio'] as String,
    banner: j['bannerRef'] as String?,
    specialties: List<String>.from(j['specialties'] as List),
    rate: ConsultationRate.fromJson(j['rate'] as Json),
    verification: j['verificationStatus'] as String,
    publication: j['publicationStatus'] as String,
  );
}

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

class Verification {
  const Verification(
    this.status,
    this.license,
    this.specialty,
    this.documentRef,
    this.rejection,
  );
  final String status, license, specialty, documentRef;
  final String? rejection;
  factory Verification.fromJson(Json j) => Verification(
    j['status'] as String,
    j['licenseNumber'] as String,
    j['specialty'] as String,
    j['documentRef'] as String,
    j['rejectionReason'] as String?,
  );
}

class ConnectedAccount {
  const ConnectedAccount({
    required this.ready,
    required this.detailsSubmitted,
    required this.chargesEnabled,
    required this.payoutsEnabled,
    this.url,
  });
  final bool ready, detailsSubmitted, chargesEnabled, payoutsEnabled;
  final String? url;
  factory ConnectedAccount.fromJson(Json j) => ConnectedAccount(
    ready: j['ready'] == true,
    detailsSubmitted: j['detailsSubmitted'] == true,
    chargesEnabled: j['chargesEnabled'] == true,
    payoutsEnabled: j['payoutsEnabled'] == true,
    url: j['onboardingUrl'] as String?,
  );
}
