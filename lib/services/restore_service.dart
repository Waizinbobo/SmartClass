import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:path/path.dart' as path;
import 'package:permission_handler/permission_handler.dart';
import 'package:sqflite/sqflite.dart';
import 'database_service.dart';

/// Service for restoring database and data
class RestoreService {
  final DatabaseService _db = DatabaseService();

  /// Request storage permission
  Future<bool> _requestStoragePermission() async {
    if (Platform.isAndroid) {
      final status = await Permission.manageExternalStorage.request();
      if (status.isGranted) {
        return true;
      }
      
      final storageStatus = await Permission.storage.request();
      if (storageStatus.isGranted) {
        return true;
      }
      
      if (status.isPermanentlyDenied || storageStatus.isPermanentlyDenied) {
        await openAppSettings();
      }
      return false;
    }
    return true;
  }

  /// Restore database from .db file
  Future<String> restoreDatabase() async {
    if (!await _requestStoragePermission()) {
      throw Exception('Storage permission denied');
    }

    try {
      // Pick database file
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['db'],
      );

      if (result == null || result.files.isEmpty) {
        throw Exception('No file selected');
      }

      final filePath = result.files.first.path;
      if (filePath == null) {
        throw Exception('Could not get file path');
      }

      // Validate file
      final file = File(filePath);
      if (!await file.exists()) {
        throw Exception('File does not exist');
      }

      // Get database path
      final db = await _db.database;
      final dbPath = db.path;
      final dbFile = File(dbPath);

      // Close database connection
      await _db.closeDatabase();

      // Replace database file
      await file.copy(dbPath);

      return 'Database restored successfully. Please restart the app.';
    } catch (e) {
      throw Exception('Failed to restore database: $e');
    }
  }

  /// Restore data from JSON file
  Future<String> restoreJson() async {
    if (!await _requestStoragePermission()) {
      throw Exception('Storage permission denied');
    }

    try {
      // Pick JSON file
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['json'],
      );

      if (result == null || result.files.isEmpty) {
        throw Exception('No file selected');
      }

      final filePath = result.files.first.path;
      if (filePath == null) {
        throw Exception('Could not get file path');
      }

      // Read JSON file
      final file = File(filePath);
      if (!await file.exists()) {
        throw Exception('File does not exist');
      }

      final jsonString = await file.readAsString();
      final data = _jsonDecode(jsonString);

      if (data == null || !data.containsKey('backup_date')) {
        throw Exception('Invalid backup file format');
      }

      // Import data
      await _importAllData(data);

      return 'Data restored successfully.';
    } catch (e) {
      throw Exception('Failed to restore JSON: $e');
    }
  }

  /// Import all data from JSON
  Future<void> _importAllData(Map<String, dynamic> data) async {
    final db = await _db.database;

    // Clear existing data (in reverse order of dependencies)
    await db.delete('presentation_members');
    await db.delete('presentations');
    await db.delete('presentation_types');
    await db.delete('event_values');
    await db.delete('event_rows');
    await db.delete('event_columns');
    await db.delete('events');
    await db.delete('students');
    await db.delete('classes');

    // Import classes
    if (data.containsKey('classes')) {
      for (final item in data['classes']) {
        await db.insert('classes', item as Map<String, dynamic>);
      }
    }

    // Import students
    if (data.containsKey('students')) {
      for (final item in data['students']) {
        await db.insert('students', item as Map<String, dynamic>);
      }
    }

    // Import events
    if (data.containsKey('events')) {
      for (final item in data['events']) {
        await db.insert('events', item as Map<String, dynamic>);
      }
    }

    // Import event columns
    if (data.containsKey('event_columns')) {
      for (final item in data['event_columns']) {
        await db.insert('event_columns', item as Map<String, dynamic>);
      }
    }

    // Import event rows
    if (data.containsKey('event_rows')) {
      for (final item in data['event_rows']) {
        await db.insert('event_rows', item as Map<String, dynamic>);
      }
    }

    // Import event values
    if (data.containsKey('event_values')) {
      for (final item in data['event_values']) {
        await db.insert('event_values', item as Map<String, dynamic>);
      }
    }

    // Import presentation types
    if (data.containsKey('presentation_types')) {
      for (final item in data['presentation_types']) {
        await db.insert('presentation_types', item as Map<String, dynamic>);
      }
    }

    // Import presentations
    if (data.containsKey('presentations')) {
      for (final item in data['presentations']) {
        await db.insert('presentations', item as Map<String, dynamic>);
      }
    }

    // Import presentation members
    if (data.containsKey('presentation_members')) {
      for (final item in data['presentation_members']) {
        await db.insert('presentation_members', item as Map<String, dynamic>);
      }
    }
  }

  /// Simple JSON decoder (since we're not using dart:convert)
  Map<String, dynamic>? _jsonDecode(String jsonString) {
    try {
      return _parseValue(jsonString) as Map<String, dynamic>?;
    } catch (e) {
      return null;
    }
  }

  dynamic _parseValue(String str) {
    str = str.trim();
    
    if (str == 'null') {
      return null;
    } else if (str == 'true') {
      return true;
    } else if (str == 'false') {
      return false;
    } else if (str.startsWith('"') && str.endsWith('"')) {
      return str.substring(1, str.length - 1).replaceAll('\\"', '"');
    } else if (str.startsWith('[') && str.endsWith(']')) {
      return _parseArray(str.substring(1, str.length - 1));
    } else if (str.startsWith('{') && str.endsWith('}')) {
      return _parseObject(str.substring(1, str.length - 1));
    } else if (str.contains('.')) {
      return double.tryParse(str) ?? str;
    } else {
      return int.tryParse(str) ?? str;
    }
  }

  List<dynamic> _parseArray(String str) {
    final result = <dynamic>[];
    final items = _splitTopLevel(str, ',');
    for (final item in items) {
      if (item.trim().isNotEmpty) {
        result.add(_parseValue(item.trim()));
      }
    }
    return result;
  }

  Map<String, dynamic> _parseObject(String str) {
    final result = <String, dynamic>{};
    final pairs = _splitTopLevel(str, ',');
    for (final pair in pairs) {
      final colonIndex = pair.indexOf(':');
      if (colonIndex > 0) {
        final key = _parseValue(pair.substring(0, colonIndex).trim());
        final value = _parseValue(pair.substring(colonIndex + 1).trim());
        if (key is String) {
          result[key] = value;
        }
      }
    }
    return result;
  }

  List<String> _splitTopLevel(String str, String delimiter) {
    final result = <String>[];
    int depth = 0;
    String current = '';
    
    for (int i = 0; i < str.length; i++) {
      final char = str[i];
      
      if (char == '{' || char == '[') {
        depth++;
        current += char;
      } else if (char == '}' || char == ']') {
        depth--;
        current += char;
      } else if (char == delimiter && depth == 0) {
        result.add(current);
        current = '';
      } else {
        current += char;
      }
    }
    
    if (current.trim().isNotEmpty) {
      result.add(current);
    }
    
    return result;
  }
}
