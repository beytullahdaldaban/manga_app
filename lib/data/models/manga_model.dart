// Veri modeli tanımlamaları
class Manga {
  final String id;
  final String title;
  final String coverUrl;
  final String? description;

  Manga({
    required this.id,
    required this.title,
    required this.coverUrl,
    this.description,
  });

  factory Manga.fromMap(Map<String, dynamic> map) {
    return Manga(
      id: map['id'] as String,
      title: map['title'] as String,
      coverUrl: map['coverUrl'] as String,
      description: map['description'] != null ? map['description'] as String : null,
    );
  }

  factory Manga.fromJson(Map<String, dynamic> json) {
    final String id = json['id'] as String;
    final Map<String, dynamic> attributes = json['attributes'] ?? {};
    
    final Map<String, dynamic>? titleMap = attributes['title'];
    String title = 'İsimsiz';
    if (titleMap != null && titleMap.isNotEmpty) {
      title = titleMap['en'] ?? titleMap.values.first.toString();
    }

    final Map<String, dynamic>? descMap = attributes['description'];
    String? description;
    if (descMap != null && descMap.isNotEmpty) {
      description = descMap['en'] ?? descMap.values.first.toString();
    }

    String coverUrl = '';
    final List<dynamic> relationships = json['relationships'] ?? [];
    for (var rel in relationships) {
      if (rel['type'] == 'cover_art') {
        final fileName = rel['attributes']?['fileName'];
        if (fileName != null) {
          coverUrl = 'https://uploads.mangadex.org/covers/$id/$fileName';
        }
        break;
      }
    }

    return Manga(
      id: id,
      title: title,
      coverUrl: coverUrl,
      description: description,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'coverUrl': coverUrl,
      'description': description,
    };
  }
}

class Chapter {
  final String id;
  final String chapterNumber;
  final String? title;

  Chapter({
    required this.id,
    required this.chapterNumber,
    this.title,
  });

  factory Chapter.fromJson(Map<String, dynamic> json) {
    final attributes = json['attributes'] ?? {};
    return Chapter(
      id: json['id'] as String,
      chapterNumber: attributes['chapter']?.toString() ?? 'N/A',
      title: attributes['title']?.toString(),
    );
  }
}
