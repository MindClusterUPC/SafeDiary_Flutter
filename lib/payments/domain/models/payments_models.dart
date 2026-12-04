import 'package:safediary_clinical/shared/domain/models/clinical_models.dart';

class ConnectedAccount {
  const ConnectedAccount({
    required this.ready,
    required this.detailsSubmitted,
    required this.chargesEnabled,
    required this.payoutsEnabled,
    this.psychologistAccountId,
    this.stripeAccountId,
    this.url,
  });

  final int? psychologistAccountId;
  final String? stripeAccountId;
  final bool ready, detailsSubmitted, chargesEnabled, payoutsEnabled;
  final String? url;

  bool get pendingVerification => detailsSubmitted && !ready;

  bool get isSimulatedAccount {
    final id = (stripeAccountId ?? '').trim();
    final onboarding = (url ?? '').trim();
    return id.startsWith('acct_sim_') ||
        onboarding.contains('/express/onboarding/simulated_');
  }

  /// Compact identifier for display inside the Connect wallet card.
  String? get maskedAccountId {
    final id = stripeAccountId?.trim();
    if (id == null || id.isEmpty) return null;
    if (id.length <= 14) return id;
    return '${id.substring(0, 9)}…${id.substring(id.length - 4)}';
  }

  factory ConnectedAccount.fromJson(Json j) => ConnectedAccount(
    psychologistAccountId: j['psychologistAccountId'] == null
        ? null
        : asInt(j['psychologistAccountId']),
    stripeAccountId: j['stripeAccountId'] as String?,
    ready: j['ready'] == true,
    detailsSubmitted: j['detailsSubmitted'] == true,
    chargesEnabled: j['chargesEnabled'] == true,
    payoutsEnabled: j['payoutsEnabled'] == true,
    url: j['onboardingUrl'] as String?,
  );
}
