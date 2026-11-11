import 'dart:convert';
import 'package:http/http.dart' as http;

//Pillar los pictogramas de arasaac (la id y la palabra)
class ArasaacPictogram {
  final int id;
  final String keyword;

  ArasaacPictogram({required this.id, required this.keyword});

  /// pasar de la url a la imagen
  String get imageUrl => 'https://api.arasaac.org/v1/pictograms/$id?download=false';

  factory ArasaacPictogram.fromJson(Map<String, dynamic> json) {
    String text = '';
    if (json['keywords'] != null && (json['keywords'] as List).isNotEmpty) {
      text = json['keywords'][0]['keyword'] ?? '';
    }
    return ArasaacPictogram(
      id: json['_id'] ?? json['id'],
      keyword: text,
    );
  }
}

class ArasaacService {
  //LO hacemos con un singleton, obtenemos la instancia del servicio
  static final ArasaacService _instance = ArasaacService._internal();
  factory ArasaacService() => _instance;
  ArasaacService._internal();

  static const String _baseUrl = 'https://api.arasaac.org/v1';

  //Para buscar los pictogramas, devuelve una lista de ArasaaPictogram
  Future<List<ArasaacPictogram>> searchPictograms(String searchText, {String language = 'es'}) async {
    if (searchText.trim().isEmpty) return [];

    final Uri url = Uri.parse('$_baseUrl/pictograms/$language/search/${Uri.encodeComponent(searchText.trim())}');

    try {
      final response = await http.get(url);

      if (response.statusCode == 200) {
        final List<dynamic> data = jsonDecode(utf8.decode(response.bodyBytes));
        return data.map((item) => ArasaacPictogram.fromJson(item)).toList();
      } else {
        print('Error en API ARASAAC (${response.statusCode}): ${response.body}');
        return [];
      }
    } catch (e) {
      print('Excepción al conectar con la API de ARASAAC: $e');
      return [];
    }
  }

  //Obtener el pictograma por el id
  Future<ArasaacPictogram?> getPictogramById(int id, {String language = 'es'}) async {
    final Uri url = Uri.parse('$_baseUrl/pictograms/$language/$id');

    try {
      final response = await http.get(url);

      if (response.statusCode == 200) {
        final Map<String, dynamic> data = jsonDecode(utf8.decode(response.bodyBytes));
        return ArasaacPictogram.fromJson(data);
      }
      return null;
    } catch (e) {
      print('Excepción al obtener pictograma por ID: $e');
      return null;
    }
  }
}