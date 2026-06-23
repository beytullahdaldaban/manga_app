import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../local/dao/manga_dao.dart';
import '../models/manga_model.dart';

final ValueNotifier<bool> globalReadTrigger = ValueNotifier(false);

class MangaRepository {
  final MangaDao _mangaDao;

  MangaRepository({required MangaDao mangaDao}) : _mangaDao = mangaDao;

  // MangaDex API için zorunlu parametreler
  static const String _baseParams = 'includes[]=cover_art&contentRating[]=safe&contentRating[]=suggestive&hasAvailableChapters=true&availableTranslatedLanguage[]=en';

  // Kategoriler önbelleğe alınıyor.
  final Map<String, String> _tagCache = {};

  Future<String> _getTagIdByName(String tagName) async {
    if (_tagCache.isEmpty) {
      // Kategori bilgisi API'den çekiliyor.
      final response = await http.get(Uri.parse('https://api.mangadex.org/manga/tag'));
      if (response.statusCode == 200) {
        final data = json.decode(response.body)['data'] as List;
        for (var tag in data) {
          final name = tag['attributes']['name']['en'];
          if (name != null) {
            _tagCache[name.toString().toLowerCase()] = tag['id'];
          }
        }
      }
    }
    return _tagCache[tagName.toLowerCase()] ?? '';
  }

  Future<void> saveMangaToLocal(Manga manga) async {
    await _mangaDao.insertManga(manga);
  }

  Future<List<Manga>> getSavedMangas() async {
    return await _mangaDao.getAllMangas();
  }

  Future<void> removeMangaFromLocal(String id) async {
    await _mangaDao.deleteManga(id);
  }

  Future<void> clearAllMangasFromLocal() async {
    await _mangaDao.clearAll();
  }

  Future<List<Manga>> fetchTopMangas() async {
    try {
      final url = Uri.parse('https://api.mangadex.org/manga?$_baseParams&order[rating]=desc&hasAvailableChapters=true');
      final response = await http.get(url);

      if (response.statusCode == 200) {
        return _jsonToMangaList(response.body);
      } else {
        throw Exception("Popüler mangalar alınamadı. Hata Kodu: ${response.statusCode}");
      }
    } catch (e) {
      // İstek başarısız olursa hata fırlatılır.
      print("fetchTopMangas Hatası: $e");
      throw Exception("Popüler mangalar yüklenirken bağlantı hatası oluştu.");
    }
  }

  Future<List<Manga>> fetchPublishingMangas() async {
    try {
      final url = Uri.parse('https://api.mangadex.org/manga?$_baseParams&status[]=ongoing&order[latestUploadedChapter]=desc&limit=20');
      final response = await http.get(url);

      if (response.statusCode == 200) {
        return _jsonToMangaList(response.body);
      } else {
        throw Exception("Gündem verileri alınamadı. Hata Kodu: ${response.statusCode}");
      }
    } catch (e) {
      print("fetchPublishingMangas Hatası: $e");
      throw Exception("Gündem yüklenirken bağlantı hatası oluştu.");
    }
  }

  Future<List<Manga>> searchMangaFromApi(String query) async {
    try {
      final url = Uri.parse('https://api.mangadex.org/manga?$_baseParams&title=$query');
      final response = await http.get(url);

      if (response.statusCode == 200) {
        return _jsonToMangaList(response.body);
      } else {
        throw Exception("API'den veri alınamadı. Hata Kodu: ${response.statusCode}");
      }
    } catch (e) {
      print("searchMangaFromApi Hatası: $e");
      throw Exception("Bağlantı hatası: Manga aranamadı. İnternetini kontrol et.");
    }
  }

  Future<List<Manga>> fetchMangaByGenre(String genreName) async {
    try {
      final tagId = await _getTagIdByName(genreName);
      if (tagId.isEmpty) {
        throw Exception("Bu kategori API'de bulunamadı.");
      }

      final url = Uri.parse('https://api.mangadex.org/manga?$_baseParams&includedTags[]=$tagId&hasAvailableChapters=true&order[followedCount]=desc&limit=20');
      final response = await http.get(url);

      if (response.statusCode == 200) {
        return _jsonToMangaList(response.body);
      } else {
        throw Exception("Tür bazlı arama başarısız. Hata Kodu: ${response.statusCode}");
      }
    } catch (e) {
      print("fetchMangaByGenre Hatası: $e");
      throw Exception("Tür bazlı içerik yüklenemedi. İnternetini kontrol et.");
    }
  }

  Future<List<Chapter>> fetchMangaChapters(String mangaId) async {
    try {
      final feedUrl = Uri.parse('https://api.mangadex.org/manga/$mangaId/feed?translatedLanguage[]=en&order[chapter]=desc');
      final response = await http.get(feedUrl);
      
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final List<dynamic> dataList = data['data'];
        return dataList.map((j) => Chapter.fromJson(j)).toList();
      } else {
        throw Exception("Bölümler alınamadı. Hata Kodu: ${response.statusCode}");
      }
    } catch (e) {
      print("fetchMangaChapters Hatası: $e");
      throw Exception("Bölüm listesi yüklenemedi. İnternetini kontrol et.");
    }
  }

  Future<List<String>> fetchChapterPages(String chapterId) async {
    final List<String> fallbackPages = [
      'https://placehold.co/800x1200/1F1F1F/FFFFFF.png?text=Telif+Hakları%0ANedeniyle+Gizlidir',
      'https://placehold.co/800x1200/1F1F1F/FFFFFF.png?text=Okuyucu+Test+Sayfası+1',
      'https://placehold.co/800x1200/1F1F1F/FFFFFF.png?text=Okuyucu+Test+Sayfası+2'
    ];

    try {
      final serverUrl = Uri.parse('https://api.mangadex.org/at-home/server/$chapterId');
      final serverResponse = await http.get(serverUrl);
      
      if (serverResponse.statusCode != 200) {
        throw Exception("Sunucu bilgisi alınamadı. Hata: ${serverResponse.statusCode}");
      }
      
      final serverData = json.decode(serverResponse.body);
      final baseUrl = serverData['baseUrl'];
      final chapterObj = serverData['chapter'];
      final hash = chapterObj['hash'];
      final List<dynamic> pageFiles = chapterObj['data'];
      
      final resultPages = pageFiles.map((fileName) => '$baseUrl/data/$hash/$fileName').toList().cast<String>();
      
      if (resultPages.isEmpty) {
        return fallbackPages;
      }
      
      return resultPages;
    } catch (e) {
      print("fetchChapterPages Hatası (Fallback Devrede): $e");
      return fallbackPages;
    }
  }

  List<Manga> _jsonToMangaList(String responseBody) {
    // Gelen JSON verisi Manga model listesine dönüştürülür.
    final Map<String, dynamic> data = json.decode(responseBody);
    final List<dynamic> mangaList = data['data'];
    
    // Manga nesneleri oluşturuluyor.
    List<Manga> tempList = [];
    for (int i = 0; i < mangaList.length; i++) {
      tempList.add(Manga.fromJson(mangaList[i]));
    }
    return tempList;
  }
}
