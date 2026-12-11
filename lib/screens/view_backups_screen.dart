import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';
import 'dart:io';
import '../services/backup_service.dart';
import '../services/database_service.dart';
import '../services/restore_service.dart';

/// Screen to view and manage backup files
class ViewBackupsScreen extends StatefulWidget {
  const ViewBackupsScreen({super.key});

  @override
  State<ViewBackupsScreen> createState() => _ViewBackupsScreenState();
}

class _ViewBackupsScreenState extends State<ViewBackupsScreen> {
  final BackupService _backupService = BackupService();
  final DatabaseService _db = DatabaseService();
  final RestoreService _restoreService = RestoreService();
  
  List<Map<String, dynamic>> _backups = [];
  bool _loading = true;
  String _searchQuery = '';
  String _sortBy = 'date'; // date, size, name
  bool _ascending = false;

  @override
  void initState() {
    super.initState();
    _loadBackups();
  }

  Future<void> _loadBackups() async {
    setState(() => _loading = true);
    try {
      List<Map<String, dynamic>> backups;
      
      if (_searchQuery.isNotEmpty) {
        backups = await _db.searchBackups(_searchQuery);
      } else {
        backups = await _db.getAllBackups(
          sortBy: _sortBy,
          ascending: _ascending,
        );
      }
      
      if (!mounted) return;
      setState(() {
        _backups = backups;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error loading backups: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF6F8FB),
      appBar: AppBar(
        backgroundColor: const Color(0xFF6A5AE0),
        foregroundColor: Colors.white,
        title: const Text('Backups'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadBackups,
            tooltip: 'Refresh',
          ),
          PopupMenuButton<String>(
            icon: const Icon(Icons.sort),
            onSelected: (value) {
              setState(() {
                _sortBy = value;
                _ascending = !_ascending;
              });
              _loadBackups();
            },
            itemBuilder: (context) => [
              PopupMenuItem(
                value: 'date',
                child: Text('${_ascending ? 'Oldest' : 'Newest'} First'),
              ),
              PopupMenuItem(
                value: 'size',
                child: Text('${_ascending ? 'Smallest' : 'Largest'} Size'),
              ),
              PopupMenuItem(
                value: 'name',
                child: Text('Name (${_ascending ? 'A-Z' : 'Z-A'})'),
              ),
            ],
          ),
        ],
      ),
      body: Column(
        children: [
          _buildSearchBar(),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _backups.isEmpty
                    ? _emptyState()
                    : _buildBackupList(),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchBar() {
    return Container(
      padding: const EdgeInsets.all(16),
      color: Colors.white,
      child: TextField(
        decoration: InputDecoration(
          hintText: 'Search backups...',
          prefixIcon: const Icon(Icons.search),
          suffixIcon: _searchQuery.isNotEmpty
              ? IconButton(
                  icon: const Icon(Icons.clear),
                  onPressed: () {
                    setState(() => _searchQuery = '');
                    _loadBackups();
                  },
                )
              : null,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide.none,
          ),
          filled: true,
          fillColor: const Color(0xFFF6F8FB),
        ),
        onChanged: (value) {
          setState(() => _searchQuery = value);
          _loadBackups();
        },
      ),
    );
  }

  Widget _emptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: const Color(0xFF6A5AE0).withOpacity(0.1),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.backup_outlined,
              size: 48,
              color: Color(0xFF6A5AE0),
            ),
          ),
          const SizedBox(height: 16),
          const Text(
            'No backups found',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w600,
              color: Color(0xFF1A1D26),
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Create your first backup from Settings',
            style: TextStyle(
              fontSize: 14,
              color: Color(0xFF6B7280),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBackupList() {
    return RefreshIndicator(
      onRefresh: _loadBackups,
      child: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: _backups.length,
        itemBuilder: (context, index) {
          final backup = _backups[index];
          return _buildBackupCard(backup);
        },
      ),
    );
  }

  Widget _buildBackupCard(Map<String, dynamic> backup) {
    final backupType = backup['backup_type'] as String;
    final fileName = backup['file_name'] as String;
    final backupDate = DateTime.parse(backup['backup_date'] as String);
    final fileSize = backup['file_size'] as int;
    
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.1),
            blurRadius: 10,
          ),
        ],
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.all(16),
        leading: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: backupType == 'DB'
                ? const Color(0xFF6A5AE0).withOpacity(0.1)
                : const Color(0xFF10B981).withOpacity(0.1),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(
            backupType == 'DB' ? Icons.storage : Icons.description,
            color: backupType == 'DB'
                ? const Color(0xFF6A5AE0)
                : const Color(0xFF10B981),
          ),
        ),
        title: Text(
          fileName,
          style: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w600,
            color: Color(0xFF1A1D26),
          ),
          overflow: TextOverflow.ellipsis,
          maxLines: 1,
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 4),
            Text(
              _formatDate(backupDate),
              style: const TextStyle(
                fontSize: 13,
                color: Color(0xFF6B7280),
              ),
            ),
            const SizedBox(height: 2),
            Text(
              _formatSize(fileSize),
              style: const TextStyle(
                fontSize: 12,
                color: Color(0xFF9CA3AF),
              ),
            ),
          ],
        ),
        trailing: PopupMenuButton<String>(
          icon: const Icon(Icons.more_vert, color: Color(0xFF6B7280)),
          onSelected: (value) {
            if (value == 'details') {
              _showDetails(backup);
            } else if (value == 'share') {
              _shareBackup(backup);
            } else if (value == 'restore') {
              _restoreBackup(backup);
            } else if (value == 'delete') {
              _confirmDelete(backup);
            }
          },
          itemBuilder: (context) => [
            const PopupMenuItem(
              value: 'details',
              child: Row(
                children: [
                  Icon(Icons.info_outline, size: 20),
                  SizedBox(width: 12),
                  Text('View Details'),
                ],
              ),
            ),
            const PopupMenuItem(
              value: 'share',
              child: Row(
                children: [
                  Icon(Icons.share, size: 20),
                  SizedBox(width: 12),
                  Text('Share'),
                ],
              ),
            ),
            const PopupMenuItem(
              value: 'restore',
              child: Row(
                children: [
                  Icon(Icons.restore, size: 20),
                  SizedBox(width: 12),
                  Text('Restore'),
                ],
              ),
            ),
            const PopupMenuItem(
              value: 'delete',
              child: Row(
                children: [
                  Icon(Icons.delete, color: Colors.red, size: 20),
                  SizedBox(width: 12),
                  Text('Delete'),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year} '
        '${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';
  }

  String _formatSize(int bytes) {
    if (bytes < 1024) {
      return '$bytes B';
    } else if (bytes < 1024 * 1024) {
      return '${(bytes / 1024).toStringAsFixed(1)} KB';
    } else {
      return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
    }
  }

  Future<void> _confirmDelete(Map<String, dynamic> backup) async {
    final fileName = backup['file_name'] as String;
    final filePath = backup['file_path'] as String;
    final backupId = backup['id'] as int;
    
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Backup'),
        content: Text('Delete "$fileName"? This cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    try {
      // Delete file
      final file = File(filePath);
      if (await file.exists()) {
        await file.delete();
      }
      
      // Delete from database
      await _db.deleteBackupRecord(backupId);
      
      await _loadBackups();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Backup deleted'),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error deleting backup: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  void _showDetails(Map<String, dynamic> backup) {
    final backupType = backup['backup_type'] as String;
    final fileName = backup['file_name'] as String;
    final backupDate = DateTime.parse(backup['backup_date'] as String);
    final fileSize = backup['file_size'] as int;
    final filePath = backup['file_path'] as String;
    
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Backup Details'),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              _detailRow('File Name', fileName),
              _detailRow('Type', backupType),
              _detailRow('Date', _formatDate(backupDate)),
              _detailRow('Size', _formatSize(fileSize)),
              const Divider(),
              const Text(
                'Statistics',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF1A1D26),
                ),
              ),
              const SizedBox(height: 8),
              _detailRow('Classes', '${backup['classes_count'] ?? 0}'),
              _detailRow('Students', '${backup['students_count'] ?? 0}'),
              _detailRow('Events', '${backup['events_count'] ?? 0}'),
              _detailRow('Presentations', '${backup['presentations_count'] ?? 0}'),
              const SizedBox(height: 16),
              const Text(
                'File Path',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF1A1D26),
                ),
              ),
              const SizedBox(height: 4),
              SelectableText(
                filePath,
                style: const TextStyle(
                  fontSize: 12,
                  color: Color(0xFF6B7280),
                  fontFamily: 'monospace',
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  Widget _detailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 14,
                color: Color(0xFF6B7280),
              ),
            ),
          ),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              value,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: Color(0xFF1A1D26),
              ),
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.right,
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _shareBackup(Map<String, dynamic> backup) async {
    final filePath = backup['file_path'] as String;
    final fileName = backup['file_name'] as String;
    
    try {
      final file = File(filePath);
      if (!await file.exists()) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Backup file not found'),
            backgroundColor: Colors.red,
          ),
        );
        return;
      }
      
      await Share.shareFiles([filePath], text: 'SmartClass Backup: $fileName');
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error sharing backup: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> _restoreBackup(Map<String, dynamic> backup) async {
    final backupType = backup['backup_type'] as String;
    final fileName = backup['file_name'] as String;
    
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Restore Backup'),
        content: Text(
          'Restore from "$fileName"?\n\nThis will replace your current data. Continue?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: TextButton.styleFrom(foregroundColor: Colors.orange),
            child: const Text('Restore'),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    try {
      String message;
      if (backupType == 'DB') {
        message = await _restoreService.restoreDatabase();
      } else {
        message = await _restoreService.restoreJson();
      }
      
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: Colors.green,
          duration: const Duration(seconds: 5),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error restoring backup: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }
}
