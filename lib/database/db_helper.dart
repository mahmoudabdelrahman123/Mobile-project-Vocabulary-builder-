import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

import '../models/example_model.dart';
import '../models/topic_model.dart';
import '../models/word_model.dart';

/// Opens the local SQLite database and holds every query the app needs.
///
/// It is a singleton so the database is opened only once and every screen
/// talks to the same connection.
class DbHelper {
  DbHelper._privateConstructor();

  static final DbHelper instance = DbHelper._privateConstructor();

  static Database? _database;

  Future<Database> get database async {
    if (_database != null) {
      return _database!;
    }
    _database = await _openDatabase();
    return _database!;
  }

  Future<Database> _openDatabase() async {
    final String path = join(await getDatabasesPath(), 'vocabulary.db');
    return openDatabase(
      path,
      version: 3,
      onConfigure: (Database db) async {
        // Without this, the ON DELETE CASCADE rules are ignored by SQLite.
        await db.execute('PRAGMA foreign_keys = ON');
      },
      onCreate: (Database db, int version) async {
        await db.execute('''
          CREATE TABLE topics (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            name TEXT NOT NULL
          )
        ''');
        await db.execute('''
          CREATE TABLE words (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            topic_id INTEGER NOT NULL,
            term TEXT NOT NULL,
            meaning TEXT NOT NULL,
            meaning_ar TEXT,
            note TEXT,
            created_at TEXT NOT NULL,
            FOREIGN KEY (topic_id) REFERENCES topics (id) ON DELETE CASCADE
          )
        ''');
        await db.execute('''
          CREATE TABLE examples (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            word_id INTEGER NOT NULL,
            sentence TEXT NOT NULL,
            translation TEXT,
            FOREIGN KEY (word_id) REFERENCES words (id) ON DELETE CASCADE
          )
        ''');
        await db.execute('''
          CREATE TABLE settings (
            key TEXT PRIMARY KEY,
            value TEXT NOT NULL
          )
        ''');
        await _insertSeedData(db);
      },
      onUpgrade: (Database db, int oldVersion, int newVersion) async {
        // Version 2 added the settings table, which remembers the language.
        if (oldVersion < 2) {
          await db.execute('''
            CREATE TABLE settings (
              key TEXT PRIMARY KEY,
              value TEXT NOT NULL
            )
          ''');
        }
        // Version 3 added the optional Arabic meaning and note on a word, and
        // the optional translation on an example. Existing rows keep NULL
        // there, so nothing the user already saved is touched.
        if (oldVersion < 3) {
          await db.execute('ALTER TABLE words ADD COLUMN meaning_ar TEXT');
          await db.execute('ALTER TABLE words ADD COLUMN note TEXT');
          await db.execute('ALTER TABLE examples ADD COLUMN translation TEXT');
        }
      },
    );
  }

  /// Fills a brand new database with three topics and twelve real words.
  ///
  /// This runs only from onCreate, so it happens once: a word the user deletes
  /// never comes back, and later launches open the saved database as it is.
  /// The Arabic meaning and the sentence translations are optional columns, so
  /// a word can be saved without them.
  static Future<void> _insertSeedData(Database db) async {
    const Map<String, List<Map<String, Object>>> seed =
        <String, List<Map<String, Object>>>{
      'Travel': <Map<String, Object>>[
        <String, Object>{
          'term': 'itinerary',
          'meaning': 'a planned route or schedule for a journey',
          'meaning_ar': 'مسار الرحلة وجدولها',
          'examples': <List<String>>[
            <String>[
              'Our itinerary lists every city we will visit.',
              'مسار رحلتنا يضم كل مدينة سنزورها.',
            ],
            <String>['The itinerary changed after the flight was delayed.', ''],
          ],
        },
        <String, Object>{
          'term': 'luggage',
          'meaning': 'the bags a traveller carries on a journey',
          'meaning_ar': 'الأمتعة والحقائب',
          'examples': <List<String>>[
            <String>[
              'She packed her luggage the night before the trip.',
              'حزمت أمتعتها في الليلة السابقة للرحلة.',
            ],
          ],
        },
        <String, Object>{
          'term': 'departure',
          'meaning': 'the act of leaving a place to start a journey',
          'meaning_ar': 'المغادرة ووقت الرحيل',
          'examples': <List<String>>[
            <String>[
              'Our departure is at seven in the morning.',
              'موعد مغادرتنا الساعة السابعة صباحًا.',
            ],
          ],
        },
        <String, Object>{
          'term': 'accommodation',
          'meaning': 'a place to stay, such as a hotel or a rented flat',
          'meaning_ar': 'مكان الإقامة',
          'examples': <List<String>>[
            <String>[
              'The accommodation was close to the beach.',
              'كان مكان الإقامة قريبًا من الشاطئ.',
            ],
          ],
        },
      ],
      'Science': <Map<String, Object>>[
        <String, Object>{
          'term': 'hypothesis',
          'meaning': 'a proposed explanation that can be tested by experiment',
          'meaning_ar': 'الفرضية، تفسير مبدئي',
          'examples': <List<String>>[
            <String>[
              'The team tested the hypothesis with three experiments.',
              'اختبر الفريق الفرضية بثلاث تجارب.',
            ],
          ],
        },
        <String, Object>{
          'term': 'molecule',
          'meaning': 'the smallest unit of a substance, made of two or more atoms',
          'meaning_ar': 'الجزيء',
          'examples': <List<String>>[
            <String>[
              'A water molecule contains two hydrogen atoms and one oxygen atom.',
              'يتكون جزيء الماء من ذرتي هيدروجين وذرة أكسجين.',
            ],
          ],
        },
        <String, Object>{
          'term': 'gravity',
          'meaning': 'the force that pulls objects towards each other',
          'meaning_ar': 'الجاذبية',
          'note': 'لا تُخلط مع الجذب المغناطيسي.',
          'examples': <List<String>>[
            <String>[
              'Gravity keeps the planets in orbit around the sun.',
              'تحفظ الجاذبية الكواكب في مدارها حول الشمس.',
            ],
          ],
        },
        <String, Object>{
          'term': 'experiment',
          'meaning': 'a test done to discover or prove something',
          'meaning_ar': 'التجربة',
          'examples': <List<String>>[
            <String>[
              'The experiment showed that the plant grew faster in sunlight.',
              'أظهرت التجربة أن النبات نما أسرع في ضوء الشمس.',
            ],
            <String>['We repeated the experiment to check the result.', ''],
          ],
        },
      ],
      'Business': <Map<String, Object>>[
        <String, Object>{
          'term': 'revenue',
          'meaning': 'the money a company receives from its sales',
          'meaning_ar': 'الإيرادات',
          'examples': <List<String>>[
            <String>[
              'Revenue grew by ten percent last quarter.',
              'زادت الإيرادات عشرة بالمئة في الربع الأخير.',
            ],
          ],
        },
        <String, Object>{
          'term': 'invoice',
          'meaning': 'a document listing goods or services and the amount to pay',
          'meaning_ar': 'الفاتورة',
          'examples': <List<String>>[
            <String>[
              'Please send the invoice to the accounts department.',
              'من فضلك أرسل الفاتورة إلى قسم الحسابات.',
            ],
          ],
        },
        <String, Object>{
          'term': 'profit',
          'meaning': 'the money left after all costs are paid',
          'meaning_ar': 'الربح',
          'examples': <List<String>>[
            <String>[
              'The shop made a small profit in its first year.',
              'حقق المتجر ربحًا صغيرًا في سنته الأولى.',
            ],
          ],
        },
        <String, Object>{
          'term': 'negotiate',
          'meaning': 'to discuss something in order to reach an agreement',
          'meaning_ar': 'يتفاوض على',
          'note': 'فعل، ومصدره negotiation.',
          'examples': <List<String>>[
            <String>[
              'They agreed to negotiate a better price with the supplier.',
              'اتفقوا على التفاوض مع المورّد على سعر أفضل.',
            ],
          ],
        },
      ],
    };

    final String now = DateTime.now().toIso8601String();
    for (final MapEntry<String, List<Map<String, Object>>> topic
        in seed.entries) {
      final int topicId =
          await db.insert('topics', <String, Object?>{'name': topic.key});
      for (final Map<String, Object> word in topic.value) {
        final int wordId = await db.insert('words', <String, Object?>{
          'topic_id': topicId,
          'term': word['term'],
          'meaning': word['meaning'],
          'meaning_ar': word['meaning_ar'],
          'note': word['note'],
          'created_at': now,
        });
        for (final List<String> example in word['examples'] as List<List<String>>) {
          final String translation = example.length > 1 ? example[1] : '';
          await db.insert('examples', <String, Object?>{
            'word_id': wordId,
            'sentence': example[0],
            'translation': translation.isEmpty ? null : translation,
          });
        }
      }
    }
  }

  // ---------------------------------------------------------------- topics

  Future<int> insertTopic(Topic topic) async {
    final Database db = await database;
    return db.insert('topics', topic.toMap());
  }

  Future<int> updateTopic(Topic topic) async {
    final Database db = await database;
    return db.update(
      'topics',
      topic.toMap(),
      where: 'id = ?',
      whereArgs: <Object?>[topic.id],
    );
  }

  Future<int> deleteTopic(int id) async {
    final Database db = await database;
    return db.delete('topics', where: 'id = ?', whereArgs: <Object?>[id]);
  }

  Future<List<Topic>> getTopics() async {
    final Database db = await database;
    final List<Map<String, Object?>> rows = await db.query(
      'topics',
      orderBy: 'name COLLATE NOCASE',
    );
    return rows.map(Topic.fromMap).toList();
  }

  /// Topics with the number of words each one holds, used by the Topics tab.
  Future<List<Topic>> getTopicsWithWordCount() async {
    final Database db = await database;
    final List<Map<String, Object?>> rows = await db.rawQuery('''
      SELECT t.id, t.name, COUNT(w.id) AS word_count
      FROM topics t
      LEFT JOIN words w ON w.topic_id = t.id
      GROUP BY t.id, t.name
      ORDER BY t.name COLLATE NOCASE
    ''');
    return rows.map(Topic.fromMap).toList();
  }

  // ----------------------------------------------------------------- words

  Future<int> insertWord(Word word) async {
    final Database db = await database;
    return db.insert('words', word.toMap());
  }

  Future<int> updateWord(Word word) async {
    final Database db = await database;
    return db.update(
      'words',
      word.toMap(),
      where: 'id = ?',
      whereArgs: <Object?>[word.id],
    );
  }

  Future<int> deleteWord(int id) async {
    final Database db = await database;
    return db.delete('words', where: 'id = ?', whereArgs: <Object?>[id]);
  }

  Future<Word?> getWord(int id) async {
    final Database db = await database;
    final List<Map<String, Object?>> rows = await db.rawQuery('''
      SELECT w.*, t.name AS topic_name
      FROM words w
      JOIN topics t ON t.id = w.topic_id
      WHERE w.id = ?
    ''', <Object?>[id]);
    if (rows.isEmpty) {
      return null;
    }
    return Word.fromMap(rows.first);
  }

  /// All words with the name of their topic, sorted alphabetically.
  ///
  /// [search] is matched against the term and the meaning, so the user can
  /// type either one. [topicId] keeps only the words of that topic; leaving it
  /// null means every topic.
  Future<List<Word>> getWords({String search = '', int? topicId}) async {
    final Database db = await database;
    final List<String> conditions = <String>[];
    final List<Object?> args = <Object?>[];

    if (topicId != null) {
      conditions.add('w.topic_id = ?');
      args.add(topicId);
    }

    final String text = search.trim();
    if (text.isNotEmpty) {
      conditions.add('(w.term LIKE ? OR w.meaning LIKE ?)');
      final String pattern = '%$text%';
      args.add(pattern);
      args.add(pattern);
    }

    final String whereClause =
        conditions.isEmpty ? '' : 'WHERE ${conditions.join(' AND ')}';

    final List<Map<String, Object?>> rows = await db.rawQuery('''
      SELECT w.*, t.name AS topic_name
      FROM words w
      JOIN topics t ON t.id = w.topic_id
      $whereClause
      ORDER BY w.term COLLATE NOCASE
    ''', args);

    return rows.map(Word.fromMap).toList();
  }

  // -------------------------------------------------------------- examples

  Future<int> insertExample(WordExample example) async {
    final Database db = await database;
    return db.insert('examples', example.toMap());
  }

  Future<int> deleteExample(int id) async {
    final Database db = await database;
    return db.delete('examples', where: 'id = ?', whereArgs: <Object?>[id]);
  }

  Future<List<WordExample>> getExamplesForWord(int wordId) async {
    final Database db = await database;
    final List<Map<String, Object?>> rows = await db.query(
      'examples',
      where: 'word_id = ?',
      whereArgs: <Object?>[wordId],
      orderBy: 'id',
    );
    return rows.map(WordExample.fromMap).toList();
  }

  // -------------------------------------------------------------- settings

  /// One saved setting, or null when it was never written.
  Future<String?> getSetting(String key) async {
    final Database db = await database;
    final List<Map<String, Object?>> rows = await db.query(
      'settings',
      where: 'key = ?',
      whereArgs: <Object?>[key],
      limit: 1,
    );
    if (rows.isEmpty) {
      return null;
    }
    return rows.first['value'] as String?;
  }

  /// Writes one setting, replacing the old value.
  Future<void> setSetting(String key, String value) async {
    final Database db = await database;
    await db.insert(
      'settings',
      <String, Object?>{'key': key, 'value': value},
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }
}
