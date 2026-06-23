import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';

// SQLite veritabanı yapılandırması
class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._init();
  static Database? _database;

  DatabaseHelper._init();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB('manga_app.db');
    return _database!;
  }

  Future<Database> _initDB(String filePath) async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, filePath);

    return await openDatabase(path, version: 1, onCreate: _createDB);
  }

  Future _createDB(Database db, int version) async {
    const idType = 'TEXT PRIMARY KEY';
    const textType = 'TEXT NOT NULL';
    const textNullableType = 'TEXT';

    await db.execute('''
CREATE TABLE manga_table (
  id $idType,
  title $textType,
  coverUrl $textType,
  description $textNullableType
)
''');
  }

  Future close() async {
    final db = await instance.database;
    db.close();
  }
}
