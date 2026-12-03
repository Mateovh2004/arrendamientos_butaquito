import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:http/http.dart' as http;

import '../../domain/models/correo_gmail.dart';
import '../../domain/models/inventario.dart';
import '../../repositories/datos_exception.dart';

class GmailApiService {
  GmailApiService({
    http.Client? httpClient,
    FlutterSecureStorage? secureStorage,
    GoogleSignIn? googleSignIn,
  }) : _httpClient = httpClient ?? http.Client(),
       _secureStorage = secureStorage ?? const FlutterSecureStorage(),
       _googleSignIn =
           googleSignIn ??
           GoogleSignIn(scopes: const ['email', 'https://googleapis.com']);

  static const String _endpointEnvio = 'https://googleapis.com';
  static const String _claveTokenSeguro = 'gmail_oauth_access_token';
  static const Duration _timeoutPeticion = Duration(seconds: 15);
  static const int _maxReintentos = 2;

  final http.Client _httpClient;
  final FlutterSecureStorage _secureStorage;
  final GoogleSignIn _googleSignIn;

  Future<String> _obtenerYGuardarToken({bool forzarRefresco = false}) async {
    try {
      if (!forzarRefresco) {
        final tokenGuardado = await _secureStorage.read(key: _claveTokenSeguro);
        if (tokenGuardado != null && tokenGuardado.isNotEmpty) {
          return tokenGuardado;
        }
      }

      GoogleSignInAccount? cuenta = _googleSignIn.currentUser;
      cuenta ??= await _googleSignIn.signInSilently();
      cuenta ??= await _googleSignIn.signIn();

      if (cuenta == null) {
        throw const DatosException(
          'Se canceló la autorización con Google. Permite el acceso a Gmail para enviar el correo.',
        );
      }

      if (forzarRefresco) {
        await cuenta.clearAuthCache();
      }

      final auth = await cuenta.authentication;
      final accessToken = auth.accessToken;

      if (accessToken == null || accessToken.isEmpty) {
        throw const DatosException(
          'No se pudo obtener el token de acceso de Gmail. Intenta nuevamente.',
        );
      }

      await _secureStorage.write(key: _claveTokenSeguro, value: accessToken);
      return accessToken;
    } on DatosException {
      rethrow;
    } catch (e) {
      throw DatosException(
        'Error al autenticar con Google para el envío de correo: $e',
      );
    }
  }

  Future<void> limpiarTokenSeguro() async {
    await _secureStorage.delete(key: _claveTokenSeguro);
  }

  Future<CorreoGmailResponse> enviarInventario({
    required String destinatario,
    required String rolDestinatario,
    required String codigoInmueble,
    Inventario? inventario,
    String mensajeAdicional = '',
  }) async {
    final asunto =
        'Inventario Digital Inmueble $codigoInmueble - Arrendamientos Butaquito';
    final cuerpo = _construirCuerpoCorreo(
      rolDestinatario: rolDestinatario,
      codigoInmueble: codigoInmueble,
      inventario: inventario,
      mensajeAdicional: mensajeAdicional,
    );

    final requestModel = CorreoGmailRequest(
      destinatario: destinatario,
      rolDestinatario: rolDestinatario,
      asunto: asunto,
      cuerpoTexto: cuerpo,
    );

    final rawMime = _codificarMensajeBase64Url(
      destinatario: destinatario,
      asunto: asunto,
      cuerpo: cuerpo,
    );
    final payloadJson = jsonEncode(requestModel.toJson(rawMime));

    String token = await _obtenerYGuardarToken();
    int intento = 0;

    while (true) {
      intento++;
      try {
        final respuesta = await _httpClient
            .post(
              Uri.parse(_endpointEnvio),
              headers: {
                'Authorization': 'Bearer $token',
                'Content-Type': 'application/json',
              },
              body: payloadJson,
            )
            .timeout(_timeoutPeticion);

        if (respuesta.statusCode == 200 || respuesta.statusCode == 201) {
          final decodificado =
              jsonDecode(respuesta.body) as Map<String, dynamic>;
          return CorreoGmailResponse.fromJson(decodificado);
        }

        if (respuesta.statusCode == 401 && intento <= _maxReintentos) {
          await limpiarTokenSeguro();
          token = await _obtenerYGuardarToken(forzarRefresco: true);
          continue;
        }

        if (respuesta.statusCode == 403) {
          throw const DatosException(
            'Permisos insuficientes en Gmail API (403). Verifica los permisos de envío de la cuenta.',
          );
        }

        throw DatosException(
          'La API de Gmail respondió con error (${respuesta.statusCode}). Intenta más tarde.',
        );
      } on TimeoutException {
        if (intento >= _maxReintentos) {
          throw const DatosException(
            'Tiempo de espera agotado al conectar con Gmail API tras varios intentos. Verifica tu señal.',
          );
        }
      } on SocketException {
        if (intento >= _maxReintentos) {
          throw const DatosException(
            'No se pudo establecer conexión con el servidor de Gmail. Revisa tu internet.',
          );
        }
      } on FormatException catch (e) {
        throw DatosException(e.message);
      } on DatosException {
        rethrow;
      } catch (e) {
        throw DatosException('Error inesperado al enviar el correo: $e');
      }
    }
  }

  String _construirCuerpoCorreo({
    required String rolDestinatario,
    required String codigoInmueble,
    Inventario? inventario,
    String mensajeAdicional = '',
  }) {
    final buffer = StringBuffer()
      ..writeln('Cordial saludo ($rolDestinatario),')
      ..writeln()
      ..writeln(
        'Adjuntamos el reporte oficial del inventario digital realizado por Arrendamientos Butaquito.',
      )
      ..writeln()
      ..writeln('=== DATOS DEL INMUEBLE ===')
      ..writeln('• Código de inmueble: $codigoInmueble');

    if (inventario != null) {
      buffer
        ..writeln('• Dirección: ${inventario.direccion}')
        ..writeln('• Fecha de registro: ${inventario.fecha}')
        ..writeln('• Tipo de inventario: ${inventario.tipo}')
        ..writeln('• Estado del reporte: ${inventario.estado.toUpperCase()}')
        ..writeln('• Observaciones generales: ${inventario.descripcion}')
        ..writeln()
        ..writeln('=== DETALLE POR ESPACIOS ===');

      if (inventario.secciones.isEmpty) {
        buffer.writeln('Sin secciones detalladas registradas.');
      } else {
        inventario.secciones.forEach((nombreEspacio, seccion) {
          final titulo =
              nombreEspacio[0].toUpperCase() + nombreEspacio.substring(1);
          buffer.writeln(
            '- $titulo: Estado = ${seccion.estado ?? "Sin evaluar"} | '
            'Novedades = ${seccion.novedades.isEmpty ? "Ninguna" : seccion.novedades} | '
            'Evidencias fotográficas = ${seccion.fotos.length}',
          );
        });
      }
    }

    if (mensajeAdicional.trim().isNotEmpty) {
      buffer
        ..writeln()
        ..writeln('=== NOTA ADICIONAL ===')
        ..writeln(mensajeAdicional.trim());
    }

    buffer
      ..writeln()
      ..writeln('Atentamente,')
      ..writeln('Equipo Arrendamientos Butaquito');

    return buffer.toString();
  }

  String _codificarMensajeBase64Url({
    required String destinatario,
    required String asunto,
    required String cuerpo,
  }) {
    final asuntoCodificado =
        '=?utf-8?B?${base64.encode(utf8.encode(asunto))}?=';
    final mensajeMime = [
      'To: $destinatario',
      'Subject: $asuntoCodificado',
      'MIME-Version: 1.0',
      'Content-Type: text/plain; charset="UTF-8"',
      'Content-Transfer-Encoding: 8bit',
      '',
      cuerpo,
    ].join('\r\n');

    return base64UrlEncode(utf8.encode(mensajeMime)).replaceAll('=', '');
  }
}
