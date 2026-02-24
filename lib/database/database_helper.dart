import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import '../models/memo.dart';
import '../models/tag.dart';

class DatabaseHelper {
  static final DatabaseHelper _instance = DatabaseHelper._internal();
  factory DatabaseHelper() => _instance;
  DatabaseHelper._internal();

  static Database? _database;

  Future<Database> get database async {
    _database ??= await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    final path = join(await getDatabasesPath(), 'simple_memo.db');
    return openDatabase(
      path,
      version: 1,
      onCreate: _onCreate,
    );
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE memos (
        id TEXT PRIMARY KEY,
        title TEXT NOT NULL,
        body TEXT NOT NULL,
        created_at INTEGER NOT NULL,
        updated_at INTEGER NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE tags (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        color_value INTEGER NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE memo_tags (
        memo_id TEXT NOT NULL,
        tag_id TEXT NOT NULL,
        PRIMARY KEY (memo_id, tag_id),
        FOREIGN KEY (memo_id) REFERENCES memos(id) ON DELETE CASCADE,
        FOREIGN KEY (tag_id) REFERENCES tags(id) ON DELETE CASCADE
      )
    ''');
  }

  // ─── Memo CRUD ───────────────────────────────────────────────────────────────

  Future<void> insertMemo(Memo memo) async {
    final db = await database;
    await db.transaction((txn) async {
      await txn.insert(
        'memos',
        memo.toMap(),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
      await _replaceMemoTags(txn, memo.id, memo.tagIds);
    });
  }

  Future<void> updateMemo(Memo memo) async {
    final db = await database;
    await db.transaction((txn) async {
      await txn.update(
        'memos',
        memo.toMap(),
        where: 'id = ?',
        whereArgs: [memo.id],
      );
      await _replaceMemoTags(txn, memo.id, memo.tagIds);
    });
  }

  Future<void> deleteMemo(String id) async {
    final db = await database;
    await db.delete('memos', where: 'id = ?', whereArgs: [id]);
  }

  Future<List<Memo>> getAllMemos({
    String? searchQuery,
    String? filterTagId,
  }) async {
    final db = await database;

    String whereClause = '';
    List<dynamic> whereArgs = [];

    if (searchQuery != null && searchQuery.isNotEmpty) {
      whereClause = '(m.title LIKE ? OR m.body LIKE ?)';
      whereArgs.addAll(['%$searchQuery%', '%$searchQuery%']);
    }

    if (filterTagId != null && filterTagId.isNotEmpty) {
      final tagFilter =
          'EXISTS (SELECT 1 FROM memo_tags mt WHERE mt.memo_id = m.id AND mt.tag_id = ?)';
      whereClause = whereClause.isEmpty
          ? tagFilter
          : '$whereClause AND $tagFilter';
      whereArgs.add(filterTagId);
    }

    final query = '''
      SELECT DISTINCT m.* FROM memos m
      ${whereClause.isNotEmpty ? 'WHERE $whereClause' : ''}
      ORDER BY m.created_at DESC
    ''';

    final maps = await db.rawQuery(query, whereArgs);
    final memos = <Memo>[];

    for (final map in maps) {
      final tagIds = await _getMemoTagIds(db, map['id'] as String);
      memos.add(Memo.fromMap(map, tagIds: tagIds));
    }

    return memos;
  }

  Future<Memo?> getMemoById(String id) async {
    final db = await database;
    final maps = await db.query('memos', where: 'id = ?', whereArgs: [id]);
    if (maps.isEmpty) return null;
    final tagIds = await _getMemoTagIds(db, id);
    return Memo.fromMap(maps.first, tagIds: tagIds);
  }

  Future<List<String>> _getMemoTagIds(Database db, String memoId) async {
    final rows = await db.query(
      'memo_tags',
      columns: ['tag_id'],
      where: 'memo_id = ?',
      whereArgs: [memoId],
    );
    return rows.map((r) => r['tag_id'] as String).toList();
  }

  Future<void> _replaceMemoTags(
      Transaction txn, String memoId, List<String> tagIds) async {
    await txn.delete('memo_tags', where: 'memo_id = ?', whereArgs: [memoId]);
    for (final tagId in tagIds) {
      await txn.insert('memo_tags', {
        'memo_id': memoId,
        'tag_id': tagId,
      });
    }
  }

  // ─── Tag CRUD ────────────────────────────────────────────────────────────────

  Future<void> insertTag(Tag tag) async {
    final db = await database;
    await db.insert(
      'tags',
      tag.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> deleteTag(String id) async {
    final db = await database;
    await db.delete('tags', where: 'id = ?', whereArgs: [id]);
  }

  Future<List<Tag>> getAllTags() async {
    final db = await database;
    final maps = await db.query('tags', orderBy: 'name ASC');
    return maps.map(Tag.fromMap).toList();
  }
}
