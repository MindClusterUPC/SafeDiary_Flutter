import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:safediary_clinical/agenda/domain/models/agenda_models.dart';
import 'package:safediary_clinical/app/clinical_controller.dart';
import 'package:safediary_clinical/payments/domain/models/payments_models.dart';
import 'package:safediary_clinical/payments/presentation/views/payments_screen.dart';
import 'package:safediary_clinical/shared/domain/models/clinical_models.dart';
import 'package:safediary_clinical/shared/infrastructure/network/api_client.dart';
import 'package:safediary_clinical/shared/infrastructure/repositories/professional_access_repository.dart';
import 'package:safediary_clinical/shared/presentation/components/stripe_connect_webview_dialog.dart';
import 'package:safediary_clinical/shared/presentation/theme.dart';

import 'fixtures.dart';

ClinicalController _paymentsController(http.Client client) {
  final api = ApiClient(baseUrl: 'http://localhost:8080', client: client);
  final c = ClinicalController(
    repository: ProfessionalAccessRepository(api),
    sessions: MemorySessions(),
  );
  c.restoring = false;
  c.user = fixtureSession();
  c.scope.bind(c.user!.accountId);
  api.token = c.user!.token;
  c.profile = ProfessionalProfile.fromJson(profileJson);
  return c;
}

void main() {
  setUpAll(() async {
    await initializeDateFormatting('es');
  });

  group('classifyStripeConnectUrl', () {
    test('detects return, refresh, simulated, and normal Stripe URLs', () {
      expect(
        classifyStripeConnectUrl(
          'https://api.safediary.app/api/v1/payments/connect/return',
        ),
        StripeConnectNavigationAction.completed,
      );
      expect(
        classifyStripeConnectUrl(
          'https://api.safediary.app/api/v1/payments/connect/refresh?retry=1',
        ),
        StripeConnectNavigationAction.expired,
      );
      expect(
        classifyStripeConnectUrl(
          'https://connect.stripe.com/express/onboarding/simulated_acct_sim_7',
        ),
        StripeConnectNavigationAction.simulated,
      );
      expect(
        classifyStripeConnectUrl(
          'https://connect.stripe.com/setup/e/acct_123/abc',
        ),
        StripeConnectNavigationAction.allow,
      );
    });
  });

  group('ConnectedAccount model', () {
    test('parses stripeAccountId, flags, and masked identifier', () {
      final account = ConnectedAccount.fromJson({
        'psychologistAccountId': 7,
        'stripeAccountId': 'acct_1Q9xYz2AbCdEfGhI',
        'onboardingUrl': 'https://connect.stripe.com/setup/e/acct_1Q9x/token',
        'chargesEnabled': true,
        'payoutsEnabled': true,
        'detailsSubmitted': true,
        'ready': true,
      });

      expect(account.psychologistAccountId, 7);
      expect(account.stripeAccountId, 'acct_1Q9xYz2AbCdEfGhI');
      expect(account.ready, isTrue);
      expect(account.pendingVerification, isFalse);
      expect(account.isSimulatedAccount, isFalse);
      expect(account.maskedAccountId, 'acct_1Q9x…fGhI');
    });

    test('identifies pending verification and simulated accounts', () {
      final pending = ConnectedAccount.fromJson({
        'psychologistAccountId': 7,
        'stripeAccountId': 'acct_sim_7',
        'onboardingUrl':
            'https://connect.stripe.com/express/onboarding/simulated_acct_sim_7',
        'chargesEnabled': false,
        'payoutsEnabled': false,
        'detailsSubmitted': true,
        'ready': false,
      });

      expect(pending.pendingVerification, isTrue);
      expect(pending.isSimulatedAccount, isTrue);
      expect(pending.maskedAccountId, 'acct_sim_7');
    });
  });

  group('PaymentsViewModel', () {
    test('startOnboarding updates account state and clears on logout', () async {
      final c = _paymentsController(
        MockClient((r) async {
          if (r.method == 'POST' &&
              r.url.path == '/api/v1/payments/connect/accounts') {
            return jsonResponse({
              'psychologistAccountId': 7,
              'stripeAccountId': 'acct_1TestAccount9999',
              'onboardingUrl': 'https://connect.stripe.com/setup/e/test',
              'chargesEnabled': false,
              'payoutsEnabled': false,
              'detailsSubmitted': false,
              'ready': false,
            });
          }
          return fixtureResponse(r);
        }),
      );
      addTearDown(c.dispose);

      final result = await c.payments.startOnboarding(c.user!);
      expect(result, isNotNull);
      expect(c.payments.connecting, isFalse);
      expect(c.payments.account?.stripeAccountId, 'acct_1TestAccount9999');
      expect(
        c.payments.account?.url,
        'https://connect.stripe.com/setup/e/test',
      );

      c.payments.setFeedback('Actualizado');
      expect(c.payments.feedbackMessage, 'Actualizado');

      c.payments.clear();
      expect(c.payments.account, isNull);
      expect(c.payments.feedbackMessage, isNull);
    });
  });

  group('PaymentsScreen widget', () {
    testWidgets(
      'renders ready account with masked ID, 3 flags, and agenda consultation summary',
      (tester) async {
        final c = _paymentsController(
          MockClient((r) async {
            if (r.url.path == '/api/v1/payments/connect/accounts/7') {
              return jsonResponse({
                'psychologistAccountId': 7,
                'stripeAccountId': 'acct_1ReadyStripe1234',
                'chargesEnabled': true,
                'payoutsEnabled': true,
                'detailsSubmitted': true,
                'ready': true,
              });
            }
            return fixtureResponse(r);
          }),
        );
        addTearDown(c.dispose);

        c.agenda.appointments = [
          Appointment.fromJson(appointmentJson()),
          Appointment.fromJson({
            ...appointmentJson(),
            'id': 32,
            'patientAccountId': 25,
            'status': 'HELD',
            'amount': 120.0,
          }),
        ];

        await tester.pumpWidget(
          MaterialApp(
            theme: clinicalTheme(),
            home: Scaffold(body: PaymentsScreen(controller: c)),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Lista para recibir'), findsOneWidget);
        expect(find.text('acct_1Rea…1234'), findsOneWidget);
        expect(find.text('Enviados'), findsOneWidget);
        expect(find.text('Habilitados'), findsNWidgets(2));
        expect(find.text('Revisar cuenta de cobros'), findsOneWidget);

        await tester.scrollUntilVisible(
          find.text('Confirmadas'),
          300,
          scrollable: find.byType(Scrollable).first,
        );
        expect(find.text('Resumen de citas de tu agenda'), findsOneWidget);
        expect(find.text('Confirmadas'), findsOneWidget);
        expect(find.text('Pendientes de pago'), findsOneWidget);

        await tester.scrollUntilVisible(
          find.text('Paciente #25'),
          300,
          scrollable: find.byType(Scrollable).first,
        );
        expect(find.text('Paciente #20'), findsOneWidget);
        expect(find.text('Paciente #25'), findsOneWidget);
      },
    );

    testWidgets(
      'shows simulated dialog notice when backend returns simulated onboarding URL',
      (tester) async {
        final c = _paymentsController(
          MockClient((r) async {
            if (r.method == 'POST' &&
                r.url.path == '/api/v1/payments/connect/accounts') {
              return jsonResponse({
                'psychologistAccountId': 7,
                'stripeAccountId': 'acct_sim_7',
                'onboardingUrl':
                    'https://connect.stripe.com/express/onboarding/simulated_acct_sim_7',
                'chargesEnabled': false,
                'payoutsEnabled': false,
                'detailsSubmitted': false,
                'ready': false,
              });
            }
            return fixtureResponse(r);
          }),
        );
        addTearDown(c.dispose);

        await tester.pumpWidget(
          MaterialApp(
            theme: clinicalTheme(),
            home: Scaffold(body: PaymentsScreen(controller: c)),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Por configurar'), findsOneWidget);
        await tester.tap(find.byKey(const Key('payments-connect-button')));
        await tester.pumpAndSettle();

        expect(find.text('Stripe Connect Seguro'), findsOneWidget);
        expect(
          find.text('Entorno de prueba sin llaves de Stripe'),
          findsOneWidget,
        );

        await tester.tap(find.text('Entendido y actualizar estado'));
        await tester.pumpAndSettle();

        expect(
          find.text(
            'Entorno de prueba detectado (Stripe simulado). Estado actualizado.',
          ),
          findsOneWidget,
        );
      },
    );
  });
}
