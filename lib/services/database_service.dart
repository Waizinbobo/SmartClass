import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';

/// DatabaseService provides SQLite storage for class data.
/// 
/// Architecture:
/// - Uses SQLite database (sqflite) for all platforms
/// - No web support or fallbacks
/// - Clean, simple implementation
/// 
/// The public API provides CRUD operations for class management.
class DatabaseService {
  static final DatabaseService _instance = DatabaseService._internal();
  static Database? _database;

  factory DatabaseService() => _instance;

  DatabaseService._internal();

  /// Close database connection
  Future<void> closeDatabase() async {
    if (_database != null) {
      await _database!.close();
      _database = null;
    }
  }

  /// Returns the SQLite database instance
  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  /// Initializes the SQLite database
  Future<Database> _initDatabase() async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, 'smartclass.db');

    return await openDatabase(
      path,
      version: 7,
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
    );
  }

  /// Creates the tables in SQLite
  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE classes (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        description TEXT,
        created_at TEXT NOT NULL,
        teacher_name TEXT,
        room_number TEXT
      )
    ''');

    await db.execute('''
      CREATE TABLE students (
        stu_id INTEGER PRIMARY KEY AUTOINCREMENT,
        stu_name TEXT NOT NULL,
        roll_no TEXT NOT NULL,
        ph_no TEXT,
        address TEXT,
        class_id INTEGER NOT NULL,
        FOREIGN KEY (class_id) REFERENCES classes (id) ON DELETE CASCADE
      )
    ''');

    await _createEventTables(db);
    await _createPresentationTables(db);
    await _createBackupTable(db);
  }

  Future<void> _createEventTables(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS events (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        title TEXT NOT NULL,
        class_id INTEGER NOT NULL,
        created_at TEXT NOT NULL,
        FOREIGN KEY (class_id) REFERENCES classes (id) ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS event_columns (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        event_id INTEGER NOT NULL,
        name TEXT NOT NULL,
        column_type TEXT NOT NULL,
        default_value TEXT,
        sort_order INTEGER NOT NULL DEFAULT 0,
        FOREIGN KEY (event_id) REFERENCES events (id) ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS event_rows (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        event_id INTEGER NOT NULL,
        student_id INTEGER NOT NULL,
        FOREIGN KEY (event_id) REFERENCES events (id) ON DELETE CASCADE,
        FOREIGN KEY (student_id) REFERENCES students (stu_id) ON DELETE CASCADE,
        UNIQUE(event_id, student_id)
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS event_values (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        row_id INTEGER NOT NULL,
        column_id INTEGER NOT NULL,
        value TEXT,
        FOREIGN KEY (row_id) REFERENCES event_rows (id) ON DELETE CASCADE,
        FOREIGN KEY (column_id) REFERENCES event_columns (id) ON DELETE CASCADE,
        UNIQUE(row_id, column_id)
      )
    ''');
  }

  Future<void> _createPresentationTables(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS presentation_types (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL UNIQUE,
        description TEXT
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS presentations (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        class_id INTEGER NOT NULL,
        presentation_type_id INTEGER NOT NULL,
        group_no INTEGER NOT NULL,
        presentation_order INTEGER NOT NULL,
        title TEXT NOT NULL,
        leader_student_id INTEGER,
        presentation_date TEXT NOT NULL,
        description TEXT,
        created_at TEXT NOT NULL,
        FOREIGN KEY (class_id) REFERENCES classes (id) ON DELETE CASCADE,
        FOREIGN KEY (presentation_type_id) REFERENCES presentation_types (id) ON DELETE CASCADE,
        FOREIGN KEY (leader_student_id) REFERENCES students (stu_id) ON DELETE SET NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS presentation_members (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        presentation_id INTEGER NOT NULL,
        student_id INTEGER NOT NULL,
        FOREIGN KEY (presentation_id) REFERENCES presentations (id) ON DELETE CASCADE,
        FOREIGN KEY (student_id) REFERENCES students (stu_id) ON DELETE CASCADE,
        UNIQUE(presentation_id, student_id)
      )
    ''');
  }

  Future<void> _createBackupTable(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS backups (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        file_name TEXT NOT NULL,
        file_path TEXT NOT NULL,
        backup_date TEXT NOT NULL,
        file_size INTEGER NOT NULL,
        backup_type TEXT NOT NULL,
        classes_count INTEGER DEFAULT 0,
        students_count INTEGER DEFAULT 0,
        events_count INTEGER DEFAULT 0,
        presentations_count INTEGER DEFAULT 0
      )
    ''');
  }

  Future<void> _migratePresentationModuleV5(Database db) async {
    await db.execute('DROP TABLE IF EXISTS presentation_group_members');
    await db.execute('DROP TABLE IF EXISTS presentation_groups');
    await db.execute('DROP TABLE IF EXISTS presentation_members');
    await db.execute('DROP TABLE IF EXISTS presentations');
    await db.execute('DROP TABLE IF EXISTS presentation_types');
    await _createPresentationTables(db);
  }

  /// Handles database upgrades
  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      await db.execute('''
        CREATE TABLE students (
          stu_id INTEGER PRIMARY KEY AUTOINCREMENT,
          stu_name TEXT NOT NULL,
          roll_no TEXT NOT NULL,
          ph_no TEXT,
          address TEXT,
          class_id INTEGER NOT NULL,
          FOREIGN KEY (class_id) REFERENCES classes (id) ON DELETE CASCADE
        )
      ''');
    }
    if (oldVersion < 3) {
      await _createEventTables(db);
    }
    if (oldVersion < 4) {
      await _createPresentationTables(db);
    }
    if (oldVersion < 5) {
      await _migratePresentationModuleV5(db);
    }
    if (oldVersion < 6) {
      await _removeUnusedSeedPresentationTypes(db);
    }
    if (oldVersion < 7) {
      await _createBackupTable(db);
    }
  }

  /// Removes one-time default types if they were never used by a presentation.
  Future<void> _removeUnusedSeedPresentationTypes(Database db) async {
    const seedNames = ['English', 'AI', 'SE', 'OOP', 'Database'];
    for (final name in seedNames) {
      await db.rawDelete('''
        DELETE FROM presentation_types
        WHERE name = ?
        AND id NOT IN (
          SELECT DISTINCT presentation_type_id FROM presentations
        )
      ''', [name]);
    }
  }

  // ==================== PUBLIC API METHODS ====================

  /// Inserts a new class into the database
  /// 
  /// Returns the ID of the inserted class
  Future<int> insertClass(Map<String, dynamic> classData) async {
    final db = await database;
    return await db.insert('classes', classData);
  }

  /// Retrieves all classes from the database
  /// 
  /// Returns a list of class maps sorted by created_at (descending)
  Future<List<Map<String, dynamic>>> getClasses() async {
    final db = await database;
    return await db.query('classes', orderBy: 'created_at DESC');
  }

  /// Retrieves a specific class by ID from the database
  /// 
  /// Returns the class map if found, null otherwise
  Future<Map<String, dynamic>?> getClass(int id) async {
    final db = await database;
    final results = await db.query(
      'classes',
      where: 'id = ?',
      whereArgs: [id],
    );
    return results.isNotEmpty ? results.first : null;
  }

  /// Updates a class in the database
  /// 
  /// Returns the number of rows affected (1 if successful, 0 if not found)
  Future<int> updateClass(int id, Map<String, dynamic> classData) async {
    final db = await database;
    return await db.update(
      'classes',
      classData,
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  /// Deletes a class from the database
  /// 
  /// Returns the number of rows affected (1 if successful, 0 if not found)
  Future<int> deleteClass(int id) async {
    final db = await database;
    return await db.delete(
      'classes',
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  /// Closes the database connection
  Future<void> close() async {
    if (_database != null) {
      await _database!.close();
      _database = null;
    }
  }

  // ==================== STUDENT CRUD METHODS ====================

  /// Inserts a new student into the database
  /// 
  /// Returns the ID of the inserted student
  Future<int> insertStudent(Map<String, dynamic> studentData) async {
    final db = await database;
    return await db.insert('students', studentData);
  }

  /// Retrieves all students for a specific class from the database
  /// 
  /// Returns a list of student maps sorted by roll_no
  Future<List<Map<String, dynamic>>> getStudents(int classId) async {
    final db = await database;
    return await db.query(
      'students',
      where: 'class_id = ?',
      whereArgs: [classId],
      orderBy: 'roll_no ASC',
    );
  }

  /// Retrieves all students from the database (for search)
  /// 
  /// Returns a list of student maps sorted by roll_no
  Future<List<Map<String, dynamic>>> getAllStudents() async {
    final db = await database;
    return await db.query('students', orderBy: 'roll_no ASC');
  }

  /// Retrieves a specific student by ID from the database
  /// 
  /// Returns the student map if found, null otherwise
  Future<Map<String, dynamic>?> getStudent(int stuId) async {
    final db = await database;
    final results = await db.query(
      'students',
      where: 'stu_id = ?',
      whereArgs: [stuId],
    );
    return results.isNotEmpty ? results.first : null;
  }

  /// Updates a student in the database
  /// 
  /// Returns the number of rows affected (1 if successful, 0 if not found)
  Future<int> updateStudent(int stuId, Map<String, dynamic> studentData) async {
    final db = await database;
    return await db.update(
      'students',
      studentData,
      where: 'stu_id = ?',
      whereArgs: [stuId],
    );
  }

  /// Deletes a student from the database
  /// 
  /// Returns the number of rows affected (1 if successful, 0 if not found)
  Future<int> deleteStudent(int stuId) async {
    final db = await database;
    return await db.delete(
      'students',
      where: 'stu_id = ?',
      whereArgs: [stuId],
    );
  }

  /// Searches students by name for a specific class
  /// 
  /// Returns a list of student maps matching the search query
  Future<List<Map<String, dynamic>>> searchStudents(int classId, String query) async {
    final db = await database;
    return await db.query(
      'students',
      where: 'class_id = ? AND stu_name LIKE ?',
      whereArgs: [classId, '%$query%'],
      orderBy: 'roll_no ASC',
    );
  }

  // ==================== EVENT CRUD METHODS ====================

  Future<List<Map<String, dynamic>>> getEvents() async {
    final db = await database;
    return await db.rawQuery('''
      SELECT e.*, c.name AS class_name,
        (SELECT COUNT(*) FROM event_columns ec WHERE ec.event_id = e.id) AS column_count,
        (SELECT COUNT(*) FROM event_rows er WHERE er.event_id = e.id) AS row_count
      FROM events e
      LEFT JOIN classes c ON c.id = e.class_id
      ORDER BY e.created_at DESC
    ''');
  }

  Future<Map<String, dynamic>?> getEvent(int eventId) async {
    final db = await database;
    final results = await db.rawQuery('''
      SELECT e.*, c.name AS class_name
      FROM events e
      LEFT JOIN classes c ON c.id = e.class_id
      WHERE e.id = ?
    ''', [eventId]);
    return results.isNotEmpty ? results.first : null;
  }

  Future<List<Map<String, dynamic>>> getEventColumns(int eventId) async {
    final db = await database;
    return await db.query(
      'event_columns',
      where: 'event_id = ?',
      whereArgs: [eventId],
      orderBy: 'sort_order ASC, id ASC',
    );
  }

  Future<int> createEvent({
    required String title,
    required int classId,
    required List<Map<String, dynamic>> columns,
  }) async {
    final db = await database;
    final students = await getStudents(classId);

    return await db.transaction((txn) async {
      final eventId = await txn.insert('events', {
        'title': title,
        'class_id': classId,
        'created_at': DateTime.now().toIso8601String(),
      });

      final columnIds = <int>[];
      for (var i = 0; i < columns.length; i++) {
        final col = columns[i];
        final columnId = await txn.insert('event_columns', {
          'event_id': eventId,
          'name': col['name'],
          'column_type': col['column_type'],
          'default_value': col['default_value'],
          'sort_order': i,
        });
        columnIds.add(columnId);
      }

      for (final student in students) {
        final rowId = await txn.insert('event_rows', {
          'event_id': eventId,
          'student_id': student['stu_id'],
        });

        for (var i = 0; i < columns.length; i++) {
          await txn.insert('event_values', {
            'row_id': rowId,
            'column_id': columnIds[i],
            'value': columns[i]['default_value'] ?? '',
          });
        }
      }

      return eventId;
    });
  }

  Future<int> updateEvent(int eventId, {required String title}) async {
    final db = await database;
    return await db.update(
      'events',
      {'title': title},
      where: 'id = ?',
      whereArgs: [eventId],
    );
  }

  Future<int> deleteEvent(int eventId) async {
    final db = await database;
    return await db.transaction((txn) async {
      await txn.delete(
        'event_values',
        where: 'row_id IN (SELECT id FROM event_rows WHERE event_id = ?)',
        whereArgs: [eventId],
      );
      await txn.delete(
        'event_rows',
        where: 'event_id = ?',
        whereArgs: [eventId],
      );
      await txn.delete(
        'event_columns',
        where: 'event_id = ?',
        whereArgs: [eventId],
      );
      return await txn.delete(
        'events',
        where: 'id = ?',
        whereArgs: [eventId],
      );
    });
  }

  Future<Map<String, dynamic>> getEventDetailData(int eventId) async {
    final db = await database;
    final event = await getEvent(eventId);
    if (event == null) {
      throw Exception('Event not found');
    }

    final columns = await getEventColumns(eventId);

    final rows = await db.rawQuery('''
      SELECT er.*, s.roll_no, s.stu_name
      FROM event_rows er
      INNER JOIN students s ON s.stu_id = er.student_id
      WHERE er.event_id = ?
      ORDER BY s.roll_no ASC
    ''', [eventId]);

    final values = await db.rawQuery('''
      SELECT ev.*
      FROM event_values ev
      INNER JOIN event_rows er ON er.id = ev.row_id
      WHERE er.event_id = ?
    ''', [eventId]);

    return {
      'event': event,
      'columns': columns,
      'rows': rows,
      'values': values,
    };
  }

  Future<void> upsertEventValue({
    required int rowId,
    required int columnId,
    required String value,
  }) async {
    final db = await database;
    final existing = await db.query(
      'event_values',
      where: 'row_id = ? AND column_id = ?',
      whereArgs: [rowId, columnId],
    );

    if (existing.isNotEmpty) {
      await db.update(
        'event_values',
        {'value': value},
        where: 'id = ?',
        whereArgs: [existing.first['id']],
      );
    } else {
      await db.insert('event_values', {
        'row_id': rowId,
        'column_id': columnId,
        'value': value,
      });
    }
  }

  // ==================== PRESENTATION TYPE CRUD ====================

  Future<List<Map<String, dynamic>>> getPresentationTypes() async {
    final db = await database;
    return await db.query('presentation_types', orderBy: 'name ASC');
  }

  Future<int> getPresentationTypeCount() async {
    final db = await database;
    final result =
        await db.rawQuery('SELECT COUNT(*) AS cnt FROM presentation_types');
    return Sqflite.firstIntValue(result) ?? 0;
  }

  Future<int> insertPresentationType(Map<String, dynamic> typeData) async {
    final db = await database;
    return await db.insert('presentation_types', {
      'name': typeData['name'],
      'description': typeData['description'] ?? '',
    });
  }

  Future<int> updatePresentationType(int id, Map<String, dynamic> typeData) async {
    final db = await database;
    return await db.update(
      'presentation_types',
      {
        'name': typeData['name'],
        'description': typeData['description'] ?? '',
      },
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<int> deletePresentationType(int id) async {
    final db = await database;
    return await db.delete(
      'presentation_types',
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  // ==================== PRESENTATION CRUD ====================

  static const String _presentationListSelect = '''
    SELECT p.*,
      pt.name AS presentation_type_name,
      c.name AS class_name,
      s.stu_name AS leader_name,
      s.roll_no AS leader_roll,
      (SELECT COUNT(*) FROM presentation_members pm
        WHERE pm.presentation_id = p.id) AS member_count
    FROM presentations p
    LEFT JOIN presentation_types pt ON pt.id = p.presentation_type_id
    LEFT JOIN classes c ON c.id = p.class_id
    LEFT JOIN students s ON s.stu_id = p.leader_student_id
  ''';

  Future<Map<String, int>> getPresentationStatistics() async {
    final db = await database;
    final pres = await db.rawQuery(
        'SELECT COUNT(*) AS cnt FROM presentations',);
    final groups = await db.rawQuery(
        'SELECT COUNT(DISTINCT group_no || \'-\' || class_id) AS cnt FROM presentations',);
    final types = await db.rawQuery(
        'SELECT COUNT(*) AS cnt FROM presentation_types',);
    return {
      'totalPresentations': Sqflite.firstIntValue(pres) ?? 0,
      'totalGroups': Sqflite.firstIntValue(groups) ?? 0,
      'totalTypes': Sqflite.firstIntValue(types) ?? 0,
    };
  }

  Future<List<Map<String, dynamic>>> getPresentations({
    int? classId,
    int? presentationTypeId,
    String? searchTitle,
    int? groupNo,
    int? presentationOrder,
  }) async {
    final db = await database;
    final where = <String>[];
    final args = <Object?>[];

    if (classId != null) {
      where.add('p.class_id = ?');
      args.add(classId);
    }
    if (presentationTypeId != null) {
      where.add('p.presentation_type_id = ?');
      args.add(presentationTypeId);
    }
    if (searchTitle != null && searchTitle.trim().isNotEmpty) {
      where.add('p.title LIKE ?');
      args.add('%${searchTitle.trim()}%');
    }
    if (groupNo != null) {
      where.add('p.group_no = ?');
      args.add(groupNo);
    }
    if (presentationOrder != null) {
      where.add('p.presentation_order = ?');
      args.add(presentationOrder);
    }

    final clause =
        where.isEmpty ? '' : 'WHERE ${where.join(' AND ')}';
    return await db.rawQuery('''
      $_presentationListSelect
      $clause
      ORDER BY p.presentation_date DESC, p.presentation_order ASC
    ''', args);
  }

  Future<Map<String, dynamic>?> getPresentationById(int id) async {
    final db = await database;
    final results = await db.rawQuery('''
      $_presentationListSelect
      WHERE p.id = ?
    ''', [id]);
    if (results.isEmpty) return null;
    return Map<String, dynamic>.from(results.first);
  }

  Future<Map<String, dynamic>> getPresentationDetailData(int id) async {
    final presentation = await getPresentationById(id);
    if (presentation == null) {
      return {};
    }
    final members = await getPresentationMembers(id);
    return {
      'presentation': presentation,
      'members': members,
    };
  }

  Future<List<Map<String, dynamic>>> getPresentationMembers(
      int presentationId,) async {
    final db = await database;
    return await db.rawQuery('''
      SELECT pm.*, s.stu_name AS student_name, s.roll_no AS student_roll
      FROM presentation_members pm
      INNER JOIN students s ON s.stu_id = pm.student_id
      WHERE pm.presentation_id = ?
      ORDER BY s.roll_no ASC
    ''', [presentationId]);
  }

  Future<int> insertPresentationWithMembers({
    required Map<String, dynamic> presentation,
    required List<int> memberStudentIds,
  }) async {
    final db = await database;
    return await db.transaction((txn) async {
      final presentationId = await txn.insert('presentations', presentation);
      for (final studentId in memberStudentIds) {
        await txn.insert('presentation_members', {
          'presentation_id': presentationId,
          'student_id': studentId,
        });
      }
      return presentationId;
    });
  }

  Future<void> updatePresentationWithMembers({
    required int id,
    required Map<String, dynamic> presentation,
    required List<int> memberStudentIds,
  }) async {
    final db = await database;
    await db.transaction((txn) async {
      await txn.update(
        'presentations',
        presentation,
        where: 'id = ?',
        whereArgs: [id],
      );
      await txn.delete(
        'presentation_members',
        where: 'presentation_id = ?',
        whereArgs: [id],
      );
      for (final studentId in memberStudentIds) {
        await txn.insert('presentation_members', {
          'presentation_id': id,
          'student_id': studentId,
        });
      }
    });
  }

  Future<int> deletePresentation(int id) async {
    final db = await database;
    await db.delete(
      'presentation_members',
      where: 'presentation_id = ?',
      whereArgs: [id],
    );
    return await db.delete(
      'presentations',
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  // Backup CRUD operations

  Future<int> insertBackup(Map<String, dynamic> backup) async {
    final db = await database;
    return await db.insert('backups', backup);
  }

  Future<List<Map<String, dynamic>>> getAllBackups({
    String? sortBy,
    bool ascending = true,
  }) async {
    final db = await database;
    String orderBy = 'backup_date DESC';
    
    if (sortBy != null) {
      switch (sortBy) {
        case 'date':
          orderBy = ascending ? 'backup_date ASC' : 'backup_date DESC';
          break;
        case 'size':
          orderBy = ascending ? 'file_size ASC' : 'file_size DESC';
          break;
        case 'name':
          orderBy = ascending ? 'file_name ASC' : 'file_name DESC';
          break;
      }
    }
    
    return await db.query('backups', orderBy: orderBy);
  }

  Future<Map<String, dynamic>?> getBackupById(int id) async {
    final db = await database;
    final results = await db.query(
      'backups',
      where: 'id = ?',
      whereArgs: [id],
    );
    return results.isNotEmpty ? results.first : null;
  }

  Future<void> deleteBackupRecord(int id) async {
    final db = await database;
    await db.delete(
      'backups',
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<List<Map<String, dynamic>>> searchBackups(String query) async {
    final db = await database;
    return await db.query(
      'backups',
      where: 'file_name LIKE ?',
      whereArgs: ['%$query%'],
      orderBy: 'backup_date DESC',
    );
  }
}
