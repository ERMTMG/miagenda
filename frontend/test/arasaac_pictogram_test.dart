import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/api/arasaac_service.dart';

void main() {
  group('ArasaacPictogram', () {
    test('parsea _id y primera keyword correctamente', () {
      final picto = ArasaacPictogram.fromJson({
        '_id': 38264,
        'keywords': [
          {'keyword': 'error'},
          {'keyword': 'fallo'},
        ],
      });

      expect(picto.id, 38264);
      expect(picto.keyword, 'error');
      expect(
        picto.imageUrl,
        'https://api.arasaac.org/v1/pictograms/38264?download=false',
      );
    });

    test('soporta id numérico cuando no viene _id y keywords vacías', () {
      final picto = ArasaacPictogram.fromJson({
        'id': 100,
        'keywords': [],
      });

      expect(picto.id, 100);
      expect(picto.keyword, '');
    });
  });
}