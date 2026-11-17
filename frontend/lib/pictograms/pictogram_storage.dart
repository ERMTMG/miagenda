import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../api/arasaac_service.dart';

class PictogramStorageService {
  static final PictogramStorageService _instance = PictogramStorageService._internal();
  factory PictogramStorageService() => _instance;
  PictogramStorageService._internal();

  static const String _keyFavorites = 'seluvis_favorite_pictograms';
  static const String _keyRecents = 'seluvis_recent_pictograms';
  static const int _maxRecents = 15;

  String _encodeList(List<ArasaacPictogram> list) {
    final jsonList = list.map((p) => {
      'id': p.id,
      'keyword': p.keyword,
    }).toList();
    return jsonEncode(jsonList);
  }

  List<ArasaacPictogram> _decodeList(String? jsonString) {
    if (jsonString == null || jsonString.isEmpty) return [];
    final List<dynamic> decoded = jsonDecode(jsonString);
    return decoded.map((item) => ArasaacPictogram(
      id: item['id'],
      keyword: item['keyword'] ?? '',
    )).toList();
  }

  Future<List<ArasaacPictogram>> getFavorites() async {
    final prefs = await SharedPreferences.getInstance();
    return _decodeList(prefs.getString(_keyFavorites));
  }

  Future<void> toggleFavorite(ArasaacPictogram pictogram) async {
    final prefs = await SharedPreferences.getInstance();
    final favs = await getFavorites();

    final index = favs.indexWhere((p) => p.id == pictogram.id);
    if (index >= 0) {
      favs.removeAt(index);
    } else {
      favs.insert(0, pictogram);
    }

    await prefs.setString(_keyFavorites, _encodeList(favs));
  }

  Future<List<ArasaacPictogram>> getRecents() async {
    final prefs = await SharedPreferences.getInstance();
    return _decodeList(prefs.getString(_keyRecents));
  }

  Future<void> addRecent(ArasaacPictogram pictogram) async {
    final prefs = await SharedPreferences.getInstance();
    final recents = await getRecents();

    recents.removeWhere((p) => p.id == pictogram.id);
    recents.insert(0, pictogram);

    if (recents.length > _maxRecents) {
      recents.removeRange(_maxRecents, recents.length);
    }

    await prefs.setString(_keyRecents, _encodeList(recents));
  }
}