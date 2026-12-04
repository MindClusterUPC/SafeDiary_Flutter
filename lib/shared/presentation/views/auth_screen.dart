import 'package:flutter/material.dart';

import 'package:safediary_clinical/app/clinical_controller.dart';
import 'package:safediary_clinical/shared/presentation/components/components.dart';
import 'package:safediary_clinical/shared/presentation/theme.dart';

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key, required this.controller});
  final ClinicalController controller;
  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final _form = GlobalKey<FormState>();
  final _email = TextEditingController(),
      _password = TextEditingController(),
      _confirmation = TextEditingController();
  bool _register = false, _obscure = true;
  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    _confirmation.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_form.currentState!.validate()) {
      await widget.controller.signIn(
        _email.text,
        _password.text,
        register: _register,
      );
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 32, 24, 32),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 460),
            child: Form(
              key: _form,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Image.asset(
                      'assets/branding/safediary_logo.jpg',
                      width: 62,
                      height: 70,
                      fit: BoxFit.contain,
                    ),
                  ),
                  const SizedBox(height: 18),
                  Text(
                    'Tu espacio clínico profesional',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.headlineMedium,
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    'Organiza tu agenda y coordina con tus pacientes, en un solo lugar.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: ClinicalColors.secondary,
                      height: 1.5,
                    ),
                  ),
                  const SizedBox(height: 24),
                  const Center(
                    child: StatusBadge(
                      'SOLO PARA PROFESIONALES',
                      icon: Icons.verified_user_outlined,
                    ),
                  ),
                  const SizedBox(height: 24),
                  ClinicalCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        SegmentedButton<bool>(
                          segments: const [
                            ButtonSegment(
                              value: false,
                              label: Text('Iniciar sesión'),
                            ),
                            ButtonSegment(
                              value: true,
                              label: Text('Crear cuenta'),
                            ),
                          ],
                          selected: {_register},
                          onSelectionChanged: widget.controller.authenticating
                              ? null
                              : (value) => setState(() {
                                  _register = value.single;
                                }),
                        ),
                        const SizedBox(height: 24),
                        Text(
                          _register
                              ? 'Crea tu cuenta profesional'
                              : 'Bienvenido de vuelta',
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                        const SizedBox(height: 6),
                        Text(
                          _register
                              ? 'Tu ficha pública requiere una verificación independiente.'
                              : 'Ingresa con tu cuenta de psicólogo de SafeDiary.',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                        const SizedBox(height: 22),
                        TextFormField(
                          key: const Key('auth-email'),
                          controller: _email,
                          enabled: !widget.controller.authenticating,
                          autofillHints: const [AutofillHints.username],
                          keyboardType: TextInputType.emailAddress,
                          textInputAction: TextInputAction.next,
                          decoration: const InputDecoration(
                            labelText: 'Correo electrónico',
                            prefixIcon: Icon(Icons.mail_outline),
                          ),
                          validator: (v) =>
                              v == null ||
                                  !RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$')
                                      .hasMatch(v.trim())
                              ? 'Escribe un correo válido.'
                              : null,
                        ),
                        const SizedBox(height: 18),
                        TextFormField(
                          key: const Key('auth-password'),
                          controller: _password,
                          enabled: !widget.controller.authenticating,
                          obscureText: _obscure,
                          autofillHints: [
                            _register
                                ? AutofillHints.newPassword
                                : AutofillHints.password,
                          ],
                          textInputAction: _register
                              ? TextInputAction.next
                              : TextInputAction.done,
                          onFieldSubmitted: (_) {
                            if (!_register) _submit();
                          },
                          decoration: InputDecoration(
                            labelText: 'Contraseña',
                            prefixIcon: const Icon(Icons.lock_outline),
                            suffixIcon: IconButton(
                              tooltip: _obscure
                                  ? 'Mostrar contraseña'
                                  : 'Ocultar contraseña',
                              onPressed: () =>
                                  setState(() => _obscure = !_obscure),
                              icon: Icon(
                                _obscure
                                    ? Icons.visibility_off_outlined
                                    : Icons.visibility_outlined,
                              ),
                            ),
                          ),
                          validator: (v) => v == null || v.isEmpty
                              ? 'Escribe tu contraseña.'
                              : _register &&
                                    (v.length < 8 ||
                                        !RegExp(r'[^A-Za-z]').hasMatch(v))
                              ? 'Usa al menos 8 caracteres y un número o símbolo.'
                              : null,
                        ),
                        if (_register) ...[
                          const SizedBox(height: 18),
                          TextFormField(
                            controller: _confirmation,
                            obscureText: true,
                            enabled: !widget.controller.authenticating,
                            decoration: const InputDecoration(
                              labelText: 'Confirmar contraseña',
                              prefixIcon: Icon(Icons.lock_outline),
                            ),
                            validator: (v) => v != _password.text
                                ? 'Las contraseñas no coinciden.'
                                : null,
                          ),
                        ],
                        if (widget.controller.authError != null) ...[
                          const SizedBox(height: 18),
                          Notice(widget.controller.authError!, error: true),
                        ],
                        const SizedBox(height: 24),
                        FilledButton(
                          key: const Key('auth-submit'),
                          onPressed: widget.controller.authenticating
                              ? null
                              : _submit,
                          child: widget.controller.authenticating
                              ? const SizedBox.square(
                                  dimension: 22,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : Text(
                                  _register
                                      ? 'Crear cuenta profesional'
                                      : 'Entrar a mi espacio',
                                ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
                  const Notice(
                    'La información de tus pacientes sigue siendo privada. Solo verás el contexto emocional que autoricen compartir contigo.',
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  );
}
