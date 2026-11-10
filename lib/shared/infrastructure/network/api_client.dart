import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';

import 'package:http/http.dart' as http;

class ApiException implements Exception {
  const ApiException(this.status, this.message, [this.code]);
  final int status;
  final String message;
  final String? code;
  @override
  String toString() => message;
}

class SessionChangedException implements Exception {
  const SessionChangedException();
}

class ApiClient {
  ApiClient({required this.baseUrl, http.Client? client})
    : _client = client ?? http.Client() {
    final uri = Uri.parse(baseUrl);
    if (!['http', 'https'].contains(uri.scheme) ||
        uri.host.isEmpty ||
        uri.hasQuery ||
        uri.hasFragment ||
        uri.userInfo.isNotEmpty) {
      throw ArgumentError('API_BASE_URL debe ser una URL HTTP(S) válida.');
    }
    if (kReleaseMode && uri.scheme != 'https') {
      throw ArgumentError('Configura un backend HTTPS para producción.');
    }
  }
  static const defaultBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://10.0.2.2:8080',
  );
  final String baseUrl;
  final http.Client _client;
  String? _token;
  int _generation = 0;
  VoidCallback? onUnauthorized;
  set token(String? value) {
    _generation++;
    _token = value;
  }

  Future<dynamic> request(
    String method,
    String path, {
    Object? body,
    Map<String, String>? query,
    bool authenticated = true,
  }) async {
    final epoch = _generation;
    final token = _token;
    if (authenticated && token == null) {
      throw const ApiException(401, 'Inicia sesión para continuar.');
    }
    final uri = Uri.parse('${baseUrl.replaceFirst(RegExp(r'/+$'), '')}$path')
        .replace(queryParameters: query);
    final request = http.Request(method, uri)
      ..headers.addAll({
        'Accept': 'application/json',
        'Content-Type': 'application/json; charset=utf-8',
        if (authenticated) 'Authorization': 'Bearer $token',
      });
    if (body != null) request.body = jsonEncode(body);
    try {
      final response = await http.Response.fromStream(
        await _client.send(request).timeout(const Duration(seconds: 20)),
      ).timeout(const Duration(seconds: 25));
      if (authenticated && epoch != _generation) {
        throw const SessionChangedException();
      }
      if (response.statusCode == 401 && authenticated) {
        onUnauthorized?.call();
        throw const ApiException(
          401,
          'Tu sesión venció. Inicia sesión de nuevo.',
        );
      }
      dynamic decoded;
      if (response.bodyBytes.isNotEmpty) {
        try {
          decoded = jsonDecode(utf8.decode(response.bodyBytes));
        } on FormatException {
          decoded = null;
        }
      }
      if (response.statusCode >= 200 && response.statusCode < 300) {
        return decoded;
      }
      final code = decoded is Map ? decoded['code']?.toString() : null;
      final message = switch (response.statusCode) {
        400 => 'Revisa los datos ingresados y vuelve a intentarlo.',
        401 =>
          'Correo o contraseña incorrectos, o la cuenta no está disponible.',
        403 => 'No tienes permiso para esta acción o falta un consentimiento vigente.',
        404 => 'El recurso ya no está disponible.',
        409 => 'El estado cambió o el horario ya está ocupado. Actualiza e inténtalo de nuevo.',
        422 => 'No se cumplen las condiciones para esta acción. Revisa el perfil, el horario y el estado de la cita.',
        429 => 'Hay demasiados intentos. Espera un momento antes de continuar.',
        _ => 'El servicio no está disponible en este momento. Inténtalo más tarde.',
      };
      throw ApiException(response.statusCode, message, code);
    } on TimeoutException {
      throw const ApiException(
        0,
        'La conexión tardó demasiado. Revisa tu conexión y vuelve a intentarlo.',
      );
    } on http.ClientException {
      throw const ApiException(
        0,
        'No se pudo conectar con SafeDiary. Revisa tu conexión.',
      );
    }
  }

  void dispose() => _client.close();
}
