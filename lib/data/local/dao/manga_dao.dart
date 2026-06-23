import 'package:sqflite/sqflite.dart';
import '../../../core/database/db_helper.dart';
import '../../models/manga_model.dart';

// Yerel veritabanı işlemleri sınıfı
class MangaDao {
  final String tableName = 'manga_table';

  Future<void> insertManga(Manga manga) async {
    try {
      final db = await DatabaseHelper.instance.database;
      await db.insert(
        tableName,
        manga.toMap(),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    } catch (e) {
      print("Manga kaydedilirken hata oluştu: $e");
    }
  }

  Future<List<Manga>> getAllMangas() async {
    try {
      final db = await DatabaseHelper.instance.database;
      final List<Map<String, dynamic>> maps = await db.query(tableName);

      return List.generate(maps.length, (i) {
        return Manga.fromMap(maps[i]);
      });
    } catch (e) {
      print("Mangalar getirilirken hata oluştu: $e");
      return [];
    }
  }

  Future<void> deleteManga(String id) async {
    try {
      final db = await DatabaseHelper.instance.database;
      await db.delete(
        tableName,
        where: 'id = ?',
        whereArgs: [id],
      );
    } catch (e) {
      print("Manga silinirken hata oluştu: $e");
    }
  }

  Future<void> clearAll() async {
    try {
      final db = await DatabaseHelper.instance.database;
      await db.delete(tableName);
    } catch (e) {
      print("Veritabanı temizlenirken hata oluştu: $e");
    }
  }
}
