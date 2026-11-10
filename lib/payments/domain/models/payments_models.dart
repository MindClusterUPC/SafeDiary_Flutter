import 'package:safediary_clinical/shared/domain/models/clinical_models.dart';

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
