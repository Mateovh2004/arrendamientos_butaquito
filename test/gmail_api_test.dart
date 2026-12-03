import 'package:arrendamientos_butaquito/domain/models/correo_gmail.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('CorreoGmailResponse', () {
    test('convierte correctamente la respuesta JSON de la API de Gmail', () {
      final json = {
        'id': '18f9a1b2c3d4e5f6',
        'threadId': '18f9a1b2c3d4e5f6',
        'labelIds': ['SENT'],
      };

      final respuesta = CorreoGmailResponse.fromJson(json);

      expect(respuesta.id, '18f9a1b2c3d4e5f6');
      expect(respuesta.threadId, '18f9a1b2c3d4e5f6');
      expect(respuesta.labelIds, contains('SENT'));
    });

    test(
      'lanza FormatException si la respuesta JSON no trae id o threadId',
      () {
        expect(
          () => CorreoGmailResponse.fromJson({
            'labelIds': ['SENT'],
          }),
          throwsA(isA<FormatException>()),
        );
      },
    );
  });
}
