import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:webview_flutter/webview_flutter.dart';

import 'package:safediary_clinical/shared/presentation/theme.dart';

/// Navigation classification for URLs visited during Stripe Connect onboarding.
enum StripeConnectNavigationAction {
  /// Onboarding completed and redirected to `/payments/connect/return`.
  completed,

  /// AccountLink expired and redirected to `/payments/connect/refresh`.
  expired,

  /// Local/development simulated onboarding URL without real Stripe keys.
  simulated,

  /// Normal Stripe or authentication page allowed inside the WebView.
  allow,
}

/// Pure classifier for Stripe Connect onboarding URLs so routing rules can be
/// unit-tested independently from the platform WebView implementation.
StripeConnectNavigationAction classifyStripeConnectUrl(String rawUrl) {
  final normalized = rawUrl.trim().toLowerCase();
  if (normalized.isEmpty) return StripeConnectNavigationAction.allow;
  if (normalized.contains('/express/onboarding/simulated_')) {
    return StripeConnectNavigationAction.simulated;
  }
  if (normalized.contains('/payments/connect/return')) {
    return StripeConnectNavigationAction.completed;
  }
  if (normalized.contains('/payments/connect/refresh')) {
    return StripeConnectNavigationAction.expired;
  }
  return StripeConnectNavigationAction.allow;
}

/// Outcome returned when [StripeConnectWebViewDialog] closes.
enum StripeConnectOutcome {
  completed,
  expired,
  cancelled,
  simulated,
  failed,
}

/// Structured result of an in-app Stripe Connect onboarding session.
class StripeConnectResult {
  const StripeConnectResult(this.outcome, {this.errorMessage});

  const StripeConnectResult.completed()
    : outcome = StripeConnectOutcome.completed,
      errorMessage = null;

  const StripeConnectResult.expired()
    : outcome = StripeConnectOutcome.expired,
      errorMessage = null;

  const StripeConnectResult.cancelled()
    : outcome = StripeConnectOutcome.cancelled,
      errorMessage = null;

  const StripeConnectResult.simulated()
    : outcome = StripeConnectOutcome.simulated,
      errorMessage = null;

  const StripeConnectResult.failed(String message)
    : outcome = StripeConnectOutcome.failed,
      errorMessage = message;

  final StripeConnectOutcome outcome;
  final String? errorMessage;
}

/// Launches the in-app Stripe Connect WebView dialog, matching the modal
/// checkout experience of the Android patient application.
Future<StripeConnectResult> showStripeConnectDialog(
  BuildContext context, {
  required String onboardingUrl,
}) async {
  final result = await showDialog<StripeConnectResult>(
    context: context,
    barrierDismissible: false,
    builder: (_) => StripeConnectWebViewDialog(onboardingUrl: onboardingUrl),
  );
  return result ?? const StripeConnectResult.cancelled();
}

/// Full-height modal WebView for Stripe Connect Express onboarding.
///
/// Intercepts `/payments/connect/return` and `/payments/connect/refresh`,
/// surfaces main-frame network/HTTP errors cleanly, handles simulated local
/// links without showing a broken 404 page, and provides an external browser
/// fallback button in the header.
class StripeConnectWebViewDialog extends StatefulWidget {
  const StripeConnectWebViewDialog({
    super.key,
    required this.onboardingUrl,
  });

  final String onboardingUrl;

  @override
  State<StripeConnectWebViewDialog> createState() =>
      _StripeConnectWebViewDialogState();
}

class _StripeConnectWebViewDialogState
    extends State<StripeConnectWebViewDialog> {
  WebViewController? _controller;
  bool _loading = true;
  bool _callbackFired = false;
  late final bool _isSimulated;

  @override
  void initState() {
    super.initState();
    _isSimulated =
        classifyStripeConnectUrl(widget.onboardingUrl) ==
        StripeConnectNavigationAction.simulated;

    if (!_isSimulated) {
      final uri = Uri.tryParse(widget.onboardingUrl);
      if (uri != null && uri.scheme == 'https') {
        _controller = WebViewController()
          ..setJavaScriptMode(JavaScriptMode.unrestricted)
          ..setBackgroundColor(Colors.white)
          ..setNavigationDelegate(
            NavigationDelegate(
              onPageStarted: (_) {
                if (mounted) setState(() => _loading = true);
              },
              onPageFinished: (_) {
                if (mounted) setState(() => _loading = false);
              },
              onNavigationRequest: (request) {
                final action = classifyStripeConnectUrl(request.url);
                switch (action) {
                  case StripeConnectNavigationAction.completed:
                    _finishOnce(const StripeConnectResult.completed());
                    return NavigationDecision.prevent;
                  case StripeConnectNavigationAction.expired:
                    _finishOnce(const StripeConnectResult.expired());
                    return NavigationDecision.prevent;
                  case StripeConnectNavigationAction.simulated:
                    _finishOnce(const StripeConnectResult.simulated());
                    return NavigationDecision.prevent;
                  case StripeConnectNavigationAction.allow:
                    return NavigationDecision.navigate;
                }
              },
              onWebResourceError: (error) {
                if (error.isForMainFrame == true) {
                  _finishOnce(
                    const StripeConnectResult.failed(
                      'No se pudo cargar Stripe Connect. Verifica tu conexión o ábrelo en el navegador.',
                    ),
                  );
                }
              },
              onHttpError: (error) {
                final code = error.response?.statusCode ?? 0;
                if (code >= 400) {
                  _finishOnce(
                    StripeConnectResult.failed(
                      'Stripe devolvió un error ($code). Puedes reintentar o abrir el enlace en el navegador.',
                    ),
                  );
                }
              },
            ),
          )
          ..loadRequest(uri);
      } else {
        _loading = false;
      }
    } else {
      _loading = false;
    }
  }

  void _finishOnce(StripeConnectResult result) {
    if (_callbackFired || !mounted) return;
    _callbackFired = true;
    Navigator.of(context).pop(result);
  }

  Future<void> _openExternal() async {
    final uri = Uri.tryParse(widget.onboardingUrl);
    if (uri != null && uri.scheme == 'https') {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      insetPadding: const EdgeInsets.all(14),
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: SizedBox(
        width: double.infinity,
        height: MediaQuery.sizeOf(context).height * 0.86,
        child: Column(
          children: [
            Container(
              color: Colors.white,
              padding: const EdgeInsets.fromLTRB(16, 10, 8, 10),
              child: Row(
                children: [
                  const Icon(
                    Icons.lock_outline,
                    size: 18,
                    color: ClinicalColors.teal,
                  ),
                  const SizedBox(width: 8),
                  const Expanded(
                    child: Text(
                      'Stripe Connect Seguro',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: ClinicalColors.navy,
                      ),
                    ),
                  ),
                  if (!_isSimulated)
                    IconButton(
                      tooltip: 'Abrir en navegador',
                      onPressed: _openExternal,
                      icon: const Icon(
                        Icons.open_in_new,
                        size: 20,
                        color: ClinicalColors.secondary,
                      ),
                    ),
                  IconButton(
                    tooltip: 'Cerrar',
                    onPressed: () =>
                        _finishOnce(const StripeConnectResult.cancelled()),
                    icon: const Icon(Icons.close, color: ClinicalColors.navy),
                  ),
                ],
              ),
            ),
            if (_loading)
              const LinearProgressIndicator(
                minHeight: 3,
                color: ClinicalColors.teal,
                backgroundColor: ClinicalColors.mint,
              )
            else
              const Divider(height: 1, color: ClinicalColors.border),
            Expanded(
              child: _isSimulated
                  ? _SimulatedOnboardingNotice(
                      onDone: () =>
                          _finishOnce(const StripeConnectResult.simulated()),
                    )
                  : _controller != null
                  ? WebViewWidget(controller: _controller!)
                  : _InvalidLinkNotice(
                      onClose: () => _finishOnce(
                        const StripeConnectResult.failed(
                          'El enlace de configuración recibido no es válido.',
                        ),
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SimulatedOnboardingNotice extends StatelessWidget {
  const _SimulatedOnboardingNotice({required this.onDone});

  final VoidCallback onDone;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(24),
    child: Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        const CircleAvatar(
          radius: 30,
          backgroundColor: ClinicalColors.mint,
          child: Icon(
            Icons.science_outlined,
            size: 30,
            color: ClinicalColors.teal,
          ),
        ),
        const SizedBox(height: 18),
        Text(
          'Entorno de prueba sin llaves de Stripe',
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.titleLarge,
        ),
        const SizedBox(height: 10),
        const Text(
          'El servidor generó un enlace de Stripe Connect simulado porque STRIPE_API_KEY no está configurada en este entorno. Cuando el backend tenga credenciales activas, aquí aparecerá el formulario real de Stripe Express.',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 13.5,
            height: 1.5,
            color: ClinicalColors.secondary,
          ),
        ),
        const SizedBox(height: 22),
        FilledButton.icon(
          style: FilledButton.styleFrom(backgroundColor: ClinicalColors.teal),
          onPressed: onDone,
          icon: const Icon(Icons.check_circle_outline),
          label: const Text('Entendido y actualizar estado'),
        ),
      ],
    ),
  );
}

class _InvalidLinkNotice extends StatelessWidget {
  const _InvalidLinkNotice({required this.onClose});

  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(24),
    child: Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        const Icon(
          Icons.error_outline,
          size: 40,
          color: ClinicalColors.error,
        ),
        const SizedBox(height: 14),
        const Text(
          'No se pudo preparar el enlace seguro de Stripe Connect.',
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 18),
        FilledButton(onPressed: onClose, child: const Text('Volver')),
      ],
    ),
  );
}
