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

class AiPersonalityProfile {
  const AiPersonalityProfile({
    required this.narrative,
    required this.recurringPatterns,
    required this.dominantEmotions,
    this.updatedAt,
  });

  final String narrative;
  final List<String> recurringPatterns;
  final List<String> dominantEmotions;
  final DateTime? updatedAt;

  factory AiPersonalityProfile.fromJson(Json j) => AiPersonalityProfile(
    narrative: j['narrative'] as String? ?? '',
    recurringPatterns: List<String>.from(
      j['recurringPatterns'] as List? ?? const [],
    ),
    dominantEmotions: List<String>.from(
      j['dominantEmotions'] as List? ?? const [],
    ),
    updatedAt: asDate(j['updatedAt']),
  );
}

class WeeklySummarySnapshot {
  const WeeklySummarySnapshot({
    required this.from,
    required this.to,
    required this.emotions,
    required this.triggers,
    required this.narrative,
    required this.highlights,
  });

  final String from, to, narrative;
  final List<String> emotions, triggers, highlights;

  factory WeeklySummarySnapshot.fromJson(Json j) => WeeklySummarySnapshot(
    from: j['periodStart'] as String? ?? '',
    to: j['periodEnd'] as String? ?? '',
    emotions: List<String>.from(j['dominantEmotions'] as List? ?? const []),
    triggers: List<String>.from(j['keyTriggers'] as List? ?? const []),
    narrative: j['synthesisNarrative'] as String? ?? '',
    highlights: List<String>.from(j['highlights'] as List? ?? const []),
  );
}

class SharedDiaryNote {
  const SharedDiaryNote({
    required this.id,
    required this.title,
    required this.content,
    this.entryDate,
  });

  final int id;
  final String title, content;
  final DateTime? entryDate;

  factory SharedDiaryNote.fromJson(Json j) => SharedDiaryNote(
    id: asInt(j['id']),
    title: j['title'] as String? ?? 'Sin título',
    content: j['content'] as String? ?? '',
    entryDate: asDate(j['entryDate']),
  );
}

class AuthorizedPatientContext {
  const AuthorizedPatientContext({
    required this.patientAccountId,
    required this.consentRef,
    required this.authorizedScopes,
    this.aiProfile,
    this.weeklySummary,
    this.diaryEntries = const [],
  });

  final int patientAccountId;
  final String consentRef;
  final List<String> authorizedScopes;
  final AiPersonalityProfile? aiProfile;
  final WeeklySummarySnapshot? weeklySummary;
  final List<SharedDiaryNote> diaryEntries;

  bool get hasAiAccess => authorizedScopes.contains('AI_CLINICAL_SUMMARIES');
  bool get hasDiaryAccess => authorizedScopes.contains('DIARY_ENTRIES');

  factory AuthorizedPatientContext.fromJson(Json j) => AuthorizedPatientContext(
    patientAccountId: asInt(j['patientAccountId']),
    consentRef: j['consentRef'] as String? ?? '',
    authorizedScopes: List<String>.from(
      j['authorizedScopes'] as List? ?? const [],
    ),
    aiProfile: j['aiProfile'] == null
        ? null
        : AiPersonalityProfile.fromJson(j['aiProfile'] as Json),
    weeklySummary: j['weeklySummary'] == null
        ? null
        : WeeklySummarySnapshot.fromJson(j['weeklySummary'] as Json),
    diaryEntries: (j['diaryEntries'] as List? ?? const [])
        .map((row) => SharedDiaryNote.fromJson(row as Json))
        .toList(),
  );
}
