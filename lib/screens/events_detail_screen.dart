import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/event_model.dart';
import '../services/database_service.dart';
import '../services/pdf_export_service.dart';
import '../widgets/pdf_export_helper.dart';

class EventsDetailScreen extends StatefulWidget {
  final int eventId;

  const EventsDetailScreen({super.key, required this.eventId});

  @override
  State<EventsDetailScreen> createState() => _EventsDetailScreenState();
}

class _EventsDetailScreenState extends State<EventsDetailScreen> {
  final DatabaseService _db = DatabaseService();
  final PdfExportService _pdfExport = PdfExportService();
  EventDetailData? _data;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final raw = await _db.getEventDetailData(widget.eventId);

    final event = EventModel.fromMap(raw['event'] as Map<String, dynamic>);
    final columns = (raw['columns'] as List)
        .map((m) => EventColumnModel.fromMap(m as Map<String, dynamic>))
        .toList();
    final rows = (raw['rows'] as List)
        .map((m) => EventRowModel.fromMap(m as Map<String, dynamic>))
        .toList();

    final valuesByRowAndColumn = <int, Map<int, String>>{};
    for (final v in raw['values'] as List) {
      final map = v as Map<String, dynamic>;
      final rowId = map['row_id'] as int;
      final columnId = map['column_id'] as int;
      valuesByRowAndColumn.putIfAbsent(rowId, () => {});
      valuesByRowAndColumn[rowId]![columnId] = map['value'] as String? ?? '';
    }

    if (!mounted) return;
    setState(() {
      _data = EventDetailData(
        event: event,
        columns: columns,
        rows: rows,
        valuesByRowAndColumn: valuesByRowAndColumn,
      );
      _loading = false;
    });
  }

  Future<void> _exportEventPdf() async {
    if (_data == null) return;
    await runPdfExport(
      context,
      () => _pdfExport.exportEventReportFromData(_data!),
      successPrefix: 'Event report saved to',
    );
  }

  Future<void> _saveValue(int rowId, int columnId, String value) async {
    await _db.upsertEventValue(
      rowId: rowId,
      columnId: columnId,
      value: value,
    );
    setState(() {
      _data!.valuesByRowAndColumn.putIfAbsent(rowId, () => {});
      _data!.valuesByRowAndColumn[rowId]![columnId] = value;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF6F8FB),
      appBar: AppBar(
        backgroundColor: const Color(0xFF6A5AE0),
        foregroundColor: Colors.white,
        title: Text(_data?.event.title ?? 'Event'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          if (_data != null)
            IconButton(
              icon: const Icon(Icons.picture_as_pdf),
              tooltip: 'Export Event PDF',
              onPressed: _exportEventPdf,
            ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _data == null
              ? const Center(child: Text('Event not found'))
              : RefreshIndicator(
                  onRefresh: _load,
                  child: SingleChildScrollView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildHeader(),
                        _buildTable(),
                      ],
                    ),
                  ),
                ),
    );
  }

  Widget _buildHeader() {
    final event = _data!.event;
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF6A5AE0), Color(0xFF4A90E2)],
        ),
        borderRadius: BorderRadius.circular(15),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            event.title,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Class: ${event.className ?? ''}',
            style: const TextStyle(color: Colors.white70),
          ),
          Text(
            '${_data!.rows.length} students · ${_data!.columns.length} columns',
            style: const TextStyle(color: Colors.white70),
          ),
        ],
      ),
    );
  }

  Widget _buildTable() {
    if (_data!.rows.isEmpty) {
      return Padding(
        padding: const EdgeInsets.all(24),
        child: Center(
          child: Text(
            'No students in this class. Add students first.',
            style: TextStyle(color: Colors.grey[600]),
          ),
        ),
      );
    }

    return Container(
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.1),
            blurRadius: 10,
          ),
        ],
      ),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: DataTable(
          headingRowColor: WidgetStatePropertyAll(
            const Color(0xFF6A5AE0).withOpacity(0.12),
          ),
          columnSpacing: 20,
          columns: [
            const DataColumn(
              label: Text('Roll No', style: TextStyle(fontWeight: FontWeight.bold)),
            ),
            const DataColumn(
              label: Text('Student Name', style: TextStyle(fontWeight: FontWeight.bold)),
            ),
            ..._data!.columns.map(
              (col) => DataColumn(
                label: Text(col.name, style: const TextStyle(fontWeight: FontWeight.bold)),
              ),
            ),
          ],
          rows: _data!.rows.map((row) {
            final rowId = row.id!;
            return DataRow(
              cells: [
                DataCell(Text(row.rollNo)),
                DataCell(Text(row.studentName)),
                ..._data!.columns.map((col) {
                  final colId = col.id!;
                  final value = _data!.valueFor(rowId, colId);
                  return DataCell(
                    _buildEditableCell(
                      rowId: rowId,
                      column: col,
                      value: value,
                    ),
                  );
                }),
              ],
            );
          }).toList(),
        ),
      ),
    );
  }

  Widget _buildEditableCell({
    required int rowId,
    required EventColumnModel column,
    required String value,
  }) {
    switch (column.columnType) {
      case ColumnType.checkbox:
        final checked = value == '1' || value.toLowerCase() == 'true';
        return Checkbox(
          value: checked,
          activeColor: const Color(0xFF6A5AE0),
          onChanged: (v) {
            _saveValue(rowId, column.id!, v == true ? '1' : '0');
          },
        );
      case ColumnType.date:
        return InkWell(
          onTap: () async {
            DateTime initial = DateTime.now();
            if (value.isNotEmpty) {
              initial = DateTime.tryParse(value) ?? initial;
            }
            final picked = await showDatePicker(
              context: context,
              initialDate: initial,
              firstDate: DateTime(2000),
              lastDate: DateTime(2100),
            );
            if (picked != null) {
              final formatted =
                  '${picked.year}-${picked.month.toString().padLeft(2, '0')}-${picked.day.toString().padLeft(2, '0')}';
              await _saveValue(rowId, column.id!, formatted);
            }
          },
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Text(
              value.isEmpty ? 'Pick date' : value,
              style: TextStyle(
                color: value.isEmpty ? Colors.grey : Colors.black87,
              ),
            ),
          ),
        );
      case ColumnType.number:
      case ColumnType.currency:
      case ColumnType.text:
        return _TextValueCell(
          key: ValueKey('cell_${rowId}_${column.id}'),
          value: value,
          width: column.columnType == ColumnType.text ? 140 : 100,
          isCurrency: column.columnType == ColumnType.currency,
          isNumeric: column.columnType == ColumnType.number ||
              column.columnType == ColumnType.currency,
          onSave: (v) => _saveValue(rowId, column.id!, v),
        );
    }
  }
}

class _TextValueCell extends StatefulWidget {
  final String value;
  final double width;
  final bool isCurrency;
  final bool isNumeric;
  final ValueChanged<String> onSave;

  const _TextValueCell({
    super.key,
    required this.value,
    required this.width,
    required this.isCurrency,
    required this.isNumeric,
    required this.onSave,
  });

  @override
  State<_TextValueCell> createState() => _TextValueCellState();
}

class _TextValueCellState extends State<_TextValueCell> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.value);
  }

  @override
  void didUpdateWidget(_TextValueCell oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.value != widget.value && _controller.text != widget.value) {
      _controller.text = widget.value;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _commit() {
    widget.onSave(_controller.text.trim());
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: widget.width,
      child: TextFormField(
        controller: _controller,
        decoration: InputDecoration(
          isDense: true,
          contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
          border: const OutlineInputBorder(),
          prefixText: widget.isCurrency ? 'MMK ' : null,
        ),
        keyboardType: widget.isNumeric
            ? const TextInputType.numberWithOptions(decimal: true)
            : TextInputType.text,
        inputFormatters: widget.isNumeric
            ? [FilteringTextInputFormatter.allow(RegExp(r'[\d.]'))]
            : null,
        onEditingComplete: _commit,
        onFieldSubmitted: (_) => _commit(),
      ),
    );
  }
}
