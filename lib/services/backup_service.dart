import 'dart:io';
import 'package:path/path.dart' as path;
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:sqflite/sqflite.dart';
import 'database_service.dart';

/// Service for backing up database and data
class BackupService {
  final DatabaseService _db = DatabaseService();

  /// Request storage permission
  Future<bool> _requestStoragePermission() async {
    if (Platform.isAndroid) {
      // Try multiple permission types for better compatibility
      final status = await Permission.manageExternalStorage.request();
      if (status.isGranted) {
        return true;
      }
      
      // Fallback to regular storage permission
      final storageStatus = await Permission.storage.request();
      if (storageStatus.isGranted) {
        return true;
      }
      
      if (status.isPermanentlyDenied || storageStatus.isPermanentlyDenied) {
        await openAppSettings();
      }
      return false;
    }
    return true; // iOS doesn't need storage permission for app directory
  }

  /// Get backup directory
  Future<Directory> _getBackupDirectory() async {
    final directory = await getDownloadsDirectory();
    if (directory == null) {
      throw Exception('Could not access downloads directory');
    }
    
    final backupDir = Directory(path.join(directory.path, 'SmartClass_Backups'));
    if (!await backupDir.exists()) {
      await backupDir.create(recursive: true);
    }
    return backupDir;
  }

  /// Get backup directory path for opening
  Future<String> getBackupDirectoryPath() async {
    final backupDir = await _getBackupDirectory();
    return backupDir.path;
  }

  /// Get database statistics for backup metadata
  Future<Map<String, int>> _getDatabaseStatistics() async {
    final db = await _db.database;
    
    final classes = await db.rawQuery('SELECT COUNT(*) as count FROM classes');
    final students = await db.rawQuery('SELECT COUNT(*) as count FROM students');
    final events = await db.rawQuery('SELECT COUNT(*) as count FROM events');
    final presentations = await db.rawQuery('SELECT COUNT(*) as count FROM presentations');
    
    return {
      'classes': classes.first['count'] as int? ?? 0,
      'students': students.first['count'] as int? ?? 0,
      'events': events.first['count'] as int? ?? 0,
      'presentations': presentations.first['count'] as int? ?? 0,
    };
  }

  /// Generate backup filename with timestamp
  String _generateBackupFilename(String extension) {
    final now = DateTime.now();
    final timestamp =
        '${now.year}${now.month.toString().padLeft(2, '0')}${now.day.toString().padLeft(2, '0')}_'
        '${now.hour.toString().padLeft(2, '0')}${now.minute.toString().padLeft(2, '0')}${now.second.toString().padLeft(2, '0')}';
    return 'smartclass_backup_$timestamp.$extension';
  }

  /// Backup SQLite database file
  Future<String> backupDatabase() async {
    if (!await _requestStoragePermission()) {
      throw Exception('Storage permission denied');
    }

    try {
      final db = await _db.database;
      final dbPath = db.path;
      
      final backupDir = await _getBackupDirectory();
      final filename = _generateBackupFilename('db');
      final backupPath = path.join(backupDir.path, filename);
      
      // Copy database file
      await File(dbPath).copy(backupPath);
      
      // Verify file exists
      final backupFile = File(backupPath);
      if (!await backupFile.exists()) {
        throw Exception('Backup file was not created successfully');
      }
      
      // Get file size
      final fileSize = await backupFile.length();
      
      // Get statistics from database
      final stats = await _getDatabaseStatistics();
      
      // Save backup metadata to database
      await _db.insertBackup({
        'file_name': filename,
        'file_path': backupPath,
        'backup_date': DateTime.now().toIso8601String(),
        'file_size': fileSize,
        'backup_type': 'DB',
        'classes_count': stats['classes'],
        'students_count': stats['students'],
        'events_count': stats['events'],
        'presentations_count': stats['presentations'],
      });
      
      // Print to debug console
      print('Database backup saved to: $backupPath');
      
      return backupPath;
    } catch (e) {
      throw Exception('Failed to backup database: $e');
    }
  }

  /// Backup all data as JSON
  Future<String> backupJson() async {
    if (!await _requestStoragePermission()) {
      throw Exception('Storage permission denied');
    }

    try {
      final backupData = await _exportAllData();
      
      final backupDir = await _getBackupDirectory();
      final filename = _generateBackupFilename('json');
      final backupPath = path.join(backupDir.path, filename);
      
      final file = File(backupPath);
      await file.writeAsString(backupData);
      
      // Verify file exists
      if (!await file.exists()) {
        throw Exception('Backup file was not created successfully');
      }
      
      // Get file size
      final fileSize = await file.length();
      
      // Get statistics from database
      final stats = await _getDatabaseStatistics();
      
      // Save backup metadata to database
      await _db.insertBackup({
        'file_name': filename,
        'file_path': backupPath,
        'backup_date': DateTime.now().toIso8601String(),
        'file_size': fileSize,
        'backup_type': 'JSON',
        'classes_count': stats['classes'],
        'students_count': stats['students'],
        'events_count': stats['events'],
        'presentations_count': stats['presentations'],
      });
      
      // Print to debug console
      print('JSON backup saved to: $backupPath');
      
      return backupPath;
    } catch (e) {
      throw Exception('Failed to backup JSON: $e');
    }
  }

  /// Export all data from database as JSON
  Future<String> _exportAllData() async {
    final db = await _db.database;
    
    final data = <String, dynamic>{};
    
    // Export classes
    data['classes'] = await db.query('classes');
    
    // Export students
    data['students'] = await db.query('students');
    
    // Export events
    data['events'] = await db.query('events');
    
    // Export event columns
    data['event_columns'] = await db.query('event_columns');
    
    // Export event rows
    data['event_rows'] = await db.query('event_rows');
    
    // Export event values
    data['event_values'] = await db.query('event_values');
    
    // Export presentation types
    data['presentation_types'] = await db.query('presentation_types');
    
    // Export presentations
    data['presentations'] = await db.query('presentations');
    
    // Export presentation members
    data['presentation_members'] = await db.query('presentation_members');
    
    // Add metadata
    data['backup_date'] = DateTime.now().toIso8601String();
    data['app_version'] = '1.0.0';
    
    // Convert to JSON string
    return _jsonEncode(data);
  }

  /// Simple JSON encoder (since we're not using dart:convert)
  String _jsonEncode(Map<String, dynamic> data) {
    final buffer = StringBuffer();
    buffer.write('{');
    
    final entries = data.entries.toList();
    for (int i = 0; i < entries.length; i++) {
      final entry = entries[i];
      buffer.write('"${entry.key}":');
      buffer.write(_valueToJson(entry.value));
      
      if (i < entries.length - 1) {
        buffer.write(',');
      }
    }
    
    buffer.write('}');
    return buffer.toString();
  }

  String _valueToJson(dynamic value) {
    if (value == null) {
      return 'null';
    } else if (value is String) {
      return '"${value.replaceAll('"', '\\"')}"';
    } else if (value is num) {
      return value.toString();
    } else if (value is bool) {
      return value ? 'true' : 'false';
    } else if (value is List) {
      final buffer = StringBuffer();
      buffer.write('[');
      for (int i = 0; i < value.length; i++) {
        buffer.write(_valueToJson(value[i]));
        if (i < value.length - 1) {
          buffer.write(',');
        }
      }
      buffer.write(']');
      return buffer.toString();
    } else if (value is Map) {
      final buffer = StringBuffer();
      buffer.write('{');
      final entries = value.entries.toList();
      for (int i = 0; i < entries.length; i++) {
        buffer.write('"${entries[i].key}":');
        buffer.write(_valueToJson(entries[i].value));
        if (i < entries.length - 1) {
          buffer.write(',');
        }
      }
      buffer.write('}');
      return buffer.toString();
    }
    return '"$value"';
  }

  /// Get list of backup files
  Future<List<BackupFile>> getBackupFiles() async {
    try {
      final backupDir = await _getBackupDirectory();
      final entities = await backupDir.list().toList();
      
      final backups = <BackupFile>[];
      for (final entity in entities) {
        if (entity is File) {
          final stat = await entity.stat();
          backups.add(BackupFile(
            path: entity.path,
            name: path.basename(entity.path),
            size: stat.size,
            createdAt: stat.modified,
            type: path.extension(entity.path).replaceFirst('.', ''),
          ));
        }
      }
      
      // Sort by creation date, newest first
      backups.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      
      return backups;
    } catch (e) {
      throw Exception('Failed to get backup files: $e');
    }
  }

  /// Delete a backup file
  Future<void> deleteBackup(String filePath) async {
    try {
      final file = File(filePath);
      if (await file.exists()) {
        await file.delete();
      }
    } catch (e) {
      throw Exception('Failed to delete backup: $e');
    }
  }
}

/// Model for backup file information
class BackupFile {
  final String path;
  final String name;
  final int size;
  final DateTime createdAt;
  final String type;

  BackupFile({
    required this.path,
    required this.name,
    required this.size,
    required this.createdAt,
    required this.type,
  });

  String get formattedSize {
    if (size < 1024) {
      return '$size B';
    } else if (size < 1024 * 1024) {
      return '${(size / 1024).toStringAsFixed(1)} KB';
    } else {
      return '${(size / (1024 * 1024)).toStringAsFixed(1)} MB';
    }
  }

  String get formattedDate {
    return '${createdAt.day}/${createdAt.month}/${createdAt.year} '
        '${createdAt.hour.toString().padLeft(2, '0')}:${createdAt.minute.toString().padLeft(2, '0')}';
  }
}
