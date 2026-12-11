import 'package:flutter/material.dart';
import '../models/event_model.dart';
import '../services/database_service.dart';
import 'events_detail_screen.dart';

class EventsScreenUI extends StatefulWidget {
  const EventsScreenUI({super.key});

  @override
  State<EventsScreenUI> createState() => _EventsScreenUIState();
}

class _EventsScreenUIState extends State<EventsScreenUI> {
  final DatabaseService _db = DatabaseService();
  List<Map<String, dynamic>> events = [];
  List<Map<String, dynamic>> classes = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    final loadedEvents = await _db.getEvents();
    final loadedClasses = await _db.getClasses();
    if (!mounted) return;
    setState(() {
      events = loadedEvents;
      classes = loadedClasses;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Events Management',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: Color(0xFF4A90E2),
              ),
            ),
            IconButton(
              onPressed: classes.isEmpty ? _showNoClassSnack : _showCreateEventDialog,
              icon: const Icon(Icons.add_circle, color: Color(0xFF4A90E2)),
              tooltip: 'Create New Event',
            ),
          ],
        ),
        const SizedBox(height: 15),
        if (events.isEmpty)
          _buildEmptyState()
        else
          ...events.map(_buildEventTile),
      ],
    );
  }

  Widget _buildEmptyState() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.1),
            blurRadius: 8,
          ),
        ],
      ),
      child: Column(
        children: [
          Icon(Icons.event_outlined, size: 48, color: Colors.grey[400]),
          const SizedBox(height: 10),
          const Text(
            'No Events Yet',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: Colors.grey,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            classes.isEmpty
                ? 'Create a class and add students first'
                : 'Create your first event to get started',
            style: const TextStyle(color: Colors.grey),
            textAlign: TextAlign.center,
          ),
          if (classes.isNotEmpty) ...[
            const SizedBox(height: 15),
            ElevatedButton.icon(
              onPressed: _showCreateEventDialog,
              icon: const Icon(Icons.add),
              label: const Text('Create Event'),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF6A5AE0),
                foregroundColor: Colors.white,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildEventTile(Map<String, dynamic> event) {
    final title = event['title'] as String;
    final className = event['class_name'] as String? ?? 'Unknown class';
    final columnCount = event['column_count'] as int? ?? 0;
    final rowCount = event['row_count'] as int? ?? 0;
    final eventId = event['id'] as int;

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.1),
            blurRadius: 8,
          ),
        ],
      ),
      child: ListTile(
        onTap: () => _openEventDetail(eventId),
        leading: CircleAvatar(
          backgroundColor: const Color(0xFF6A5AE0),
          foregroundColor: Colors.white,
          child: Text(
            title.isNotEmpty ? title.substring(0, 1).toUpperCase() : '?',
          ),
        ),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
        subtitle: Text('$className · $columnCount columns · $rowCount students'),
        trailing: SizedBox(
          width: 96,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              IconButton(
                onPressed: () => _showEditEventDialog(event),
                icon: const Icon(Icons.edit, color: Colors.orange, size: 20),
                tooltip: 'Edit Event',
                visualDensity: VisualDensity.compact,
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
              ),
              IconButton(
                onPressed: () => _showDeleteEventDialog(event),
                icon: const Icon(Icons.delete, color: Colors.red, size: 20),
                tooltip: 'Delete Event',
                visualDensity: VisualDensity.compact,
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _openEventDetail(int eventId) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => EventsDetailScreen(eventId: eventId),
      ),
    ).then((_) => _loadData());
  }

  void _showNoClassSnack() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Create a class before adding events'),
        backgroundColor: Colors.red,
      ),
    );
  }

  void _showCreateEventDialog() {
    if (classes.isEmpty) {
      _showNoClassSnack();
      return;
    }

    final titleController = TextEditingController();
    int? selectedClassId = classes.first['id'] as int;
    final columnInputs = [EventColumnInput()];

    showDialog(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Create New Event'),
          content: SizedBox(
            width: MediaQuery.of(context).size.width * 0.9,
            height: MediaQuery.of(context).size.height * 0.65,
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TextField(
                    controller: titleController,
                    decoration: const InputDecoration(
                      labelText: 'Event Title *',
                      prefixIcon: Icon(Icons.event, color: Color(0xFF6A5AE0)),
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<int>(
                    value: selectedClassId,
                    decoration: const InputDecoration(
                      labelText: 'Class *',
                      prefixIcon: Icon(Icons.class_, color: Color(0xFF6A5AE0)),
                      border: OutlineInputBorder(),
                    ),
                    items: classes
                        .map(
                          (c) => DropdownMenuItem<int>(
                            value: c['id'] as int,
                            child: Text(c['name'] as String),
                          ),
                        )
                        .toList(),
                    onChanged: (v) => setDialogState(() => selectedClassId = v),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Dynamic Columns',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF6A5AE0),
                    ),
                  ),
                  const SizedBox(height: 8),
                  ...columnInputs.asMap().entries.map((entry) {
                    final index = entry.key;
                    final col = entry.value;
                    return _EventColumnEditor(
                      key: ValueKey(col),
                      column: col,
                      onStructureChanged: () => setDialogState(() {}),
                      onRemove: columnInputs.length > 1
                          ? () => setDialogState(() => columnInputs.removeAt(index))
                          : null,
                    );
                  }),
                  TextButton.icon(
                    onPressed: columnInputs.length < 15
                        ? () => setDialogState(
                              () => columnInputs.add(EventColumnInput()),
                            )
                        : null,
                    icon: const Icon(Icons.add, color: Color(0xFF6A5AE0)),
                    label: Text('Add Column (${columnInputs.length}/15)'),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () async {
                final title = titleController.text.trim();
                final validColumns = columnInputs
                    .where((c) => c.name.trim().isNotEmpty)
                    .toList();

                if (title.isEmpty) {
                  _snack('Please enter event title', isError: true);
                  return;
                }
                if (selectedClassId == null) {
                  _snack('Please select a class', isError: true);
                  return;
                }
                if (validColumns.isEmpty) {
                  _snack('Add at least one column', isError: true);
                  return;
                }

                final columnMaps = validColumns
                    .map(
                      (c) => {
                        'name': c.name.trim(),
                        'column_type': c.type.name,
                        'default_value': c.defaultValue.trim().isEmpty
                            ? EventColumnModel.defaultForType(c.type)
                            : c.defaultValue.trim(),
                      },
                    )
                    .toList();

                try {
                  final eventId = await _db.createEvent(
                    title: title,
                    classId: selectedClassId!,
                    columns: columnMaps,
                  );
                  if (!dialogContext.mounted) return;
                  Navigator.pop(dialogContext);
                  _snack('Event "$title" created');
                  await _loadData();
                  _openEventDetail(eventId);
                } catch (e) {
                  _snack('Failed to create event: $e', isError: true);
                }
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF6A5AE0),
                foregroundColor: Colors.white,
              ),
              child: const Text('Create Event'),
            ),
          ],
        ),
      ),
    ).then((_) {
      titleController.dispose();
    });
  }

  void _showEditEventDialog(Map<String, dynamic> event) {
    final titleController = TextEditingController(text: event['title'] as String);
    final eventId = event['id'] as int;

    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Edit Event'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: titleController,
              decoration: const InputDecoration(
                labelText: 'Event Title',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'Class: ${event['class_name'] ?? ''}',
              style: const TextStyle(color: Colors.grey),
            ),
            const SizedBox(height: 8),
            const Text(
              'To change columns or class, delete and recreate the event.',
              style: TextStyle(color: Colors.orange, fontSize: 12),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              final title = titleController.text.trim();
              if (title.isEmpty) {
                _snack('Enter a valid title', isError: true);
                return;
              }
              await _db.updateEvent(eventId, title: title);
              if (!dialogContext.mounted) return;
              Navigator.pop(dialogContext);
              _snack('Event updated');
              _loadData();
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.orange,
              foregroundColor: Colors.white,
            ),
            child: const Text('Update'),
          ),
        ],
      ),
    );
  }

  void _showDeleteEventDialog(Map<String, dynamic> event) {
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete Event'),
        content: Text('Delete "${event['title']}"? This cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              await _db.deleteEvent(event['id'] as int);
              if (!dialogContext.mounted) return;
              Navigator.pop(dialogContext);
              _snack('Event deleted');
              _loadData();
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }

  void _snack(String message, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? Colors.red : Colors.green,
      ),
    );
  }
}

/// Keeps [TextEditingController]s alive so typing is not reversed on rebuild.
class _EventColumnEditor extends StatefulWidget {
  final EventColumnInput column;
  final VoidCallback onStructureChanged;
  final VoidCallback? onRemove;

  const _EventColumnEditor({
    super.key,
    required this.column,
    required this.onStructureChanged,
    this.onRemove,
  });

  @override
  State<_EventColumnEditor> createState() => _EventColumnEditorState();
}

class _EventColumnEditorState extends State<_EventColumnEditor> {
  late final TextEditingController _nameController;
  late final TextEditingController _defaultController;

  EventColumnInput get col => widget.column;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: col.name);
    _defaultController = TextEditingController(text: col.defaultValue);
  }

  @override
  void dispose() {
    _nameController.dispose();
    _defaultController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        border: Border.all(color: Colors.grey[300]!),
        borderRadius: BorderRadius.circular(8),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final useVerticalLayout = constraints.maxWidth < 400;

          Widget typeDropdown() {
            return DropdownButtonFormField<ColumnType>(
              value: col.type,
              isExpanded: true,
              decoration: const InputDecoration(
                labelText: 'Type',
                border: OutlineInputBorder(),
                isDense: true,
              ),
              items: ColumnType.values
                  .map(
                    (t) => DropdownMenuItem(
                      value: t,
                      child: Text(t.label, overflow: TextOverflow.ellipsis),
                    ),
                  )
                  .toList(),
              onChanged: (t) {
                if (t == null) return;
                setState(() {
                  col.onTypeChanged(t);
                  _defaultController.text = col.defaultValue;
                });
                widget.onStructureChanged();
              },
            );
          }

          Widget defaultField() {
            if (col.type == ColumnType.checkbox) {
              return const SizedBox.shrink();
            }
            final isCurrency = col.type == ColumnType.currency;
            return TextField(
              controller: _defaultController,
              decoration: InputDecoration(
                labelText: col.type == ColumnType.date
                    ? 'Default (YYYY-MM-DD)'
                    : isCurrency
                        ? 'Default (MMK)'
                        : 'Default',
                prefixText: isCurrency ? 'MMK ' : null,
                border: const OutlineInputBorder(),
                isDense: true,
              ),
              keyboardType: col.type == ColumnType.text ||
                      col.type == ColumnType.date
                  ? TextInputType.text
                  : const TextInputType.numberWithOptions(decimal: true),
              onChanged: (v) => col.defaultValue = v,
            );
          }

          return Column(
            children: [
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _nameController,
                      decoration: const InputDecoration(
                        labelText: 'Column Name *',
                        border: OutlineInputBorder(),
                        isDense: true,
                      ),
                      onChanged: (v) => col.name = v,
                    ),
                  ),
                  IconButton(
                    onPressed: widget.onRemove,
                    icon: const Icon(Icons.delete, color: Colors.red),
                    visualDensity: VisualDensity.compact,
                  ),
                ],
              ),
              const SizedBox(height: 8),
              if (useVerticalLayout) ...[
                typeDropdown(),
                if (col.type != ColumnType.checkbox) ...[
                  const SizedBox(height: 8),
                  defaultField(),
                ],
              ] else
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(flex: 2, child: typeDropdown()),
                    if (col.type != ColumnType.checkbox) ...[
                      const SizedBox(width: 8),
                      Expanded(flex: 3, child: defaultField()),
                    ],
                  ],
                ),
            ],
          );
        },
      ),
    );
  }
}
