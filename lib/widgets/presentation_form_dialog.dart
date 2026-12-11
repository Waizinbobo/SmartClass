import 'package:flutter/material.dart';
import '../models/presentation_model.dart';
import '../services/database_service.dart';

/// Create / edit presentation with class-based student pickers.
class PresentationFormDialog extends StatefulWidget {
  final List<Map<String, dynamic>> classes;
  final List<Map<String, dynamic>> presentationTypes;
  final PresentationModel? existing;

  const PresentationFormDialog({
    super.key,
    required this.classes,
    required this.presentationTypes,
    this.existing,
  });

  @override
  State<PresentationFormDialog> createState() => _PresentationFormDialogState();
}

class _PresentationFormDialogState extends State<PresentationFormDialog> {
  final DatabaseService _db = DatabaseService();
  final _groupNoController = TextEditingController();
  final _orderController = TextEditingController();
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();

  int? _classId;
  int? _typeId;
  int? _leaderId;
  DateTime _date = DateTime.now();
  List<Map<String, dynamic>> _students = [];
  final Set<int> _memberIds = {};
  bool _loadingStudents = false;

  bool get _isEdit => widget.existing != null;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    if (e != null) {
      _classId = e.classId;
      _typeId = e.presentationTypeId;
      _leaderId = e.leaderStudentId;
      _date = DateTime.tryParse(e.presentationDate) ?? DateTime.now();
      _groupNoController.text = e.groupNo.toString();
      _orderController.text = e.presentationOrder.toString();
      _titleController.text = e.title;
      _descriptionController.text = e.description;
      _loadStudentsAndMembers();
    } else if (widget.classes.isNotEmpty) {
      _classId = widget.classes.first['id'] as int;
      _loadStudents();
    }
    if (widget.presentationTypes.isNotEmpty && _typeId == null) {
      _typeId = widget.presentationTypes.first['id'] as int;
    }
  }

  Future<void> _loadStudentsAndMembers() async {
    await _loadStudents();
    if (widget.existing?.id != null) {
      final members =
          await _db.getPresentationMembers(widget.existing!.id!);
      _memberIds
        ..clear()
        ..addAll(members.map((m) => m['student_id'] as int));
      if (mounted) setState(() {});
    }
  }

  Future<void> _loadStudents() async {
    if (_classId == null) return;
    setState(() => _loadingStudents = true);
    final list = await _db.getStudents(_classId!);
    if (!mounted) return;
    setState(() {
      _students = list;
      _loadingStudents = false;
      if (_leaderId != null &&
          !_students.any((s) => s['stu_id'] == _leaderId)) {
        _leaderId = null;
      }
      _memberIds.removeWhere(
        (id) => !_students.any((s) => s['stu_id'] == id),
      );
    });
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (picked != null) setState(() => _date = picked);
  }

  String _formatDate(DateTime d) {
    return '${d.year.toString().padLeft(4, '0')}-'
        '${d.month.toString().padLeft(2, '0')}-'
        '${d.day.toString().padLeft(2, '0')}';
  }

  bool _validate() {
    if (_classId == null ||
        _typeId == null ||
        _groupNoController.text.trim().isEmpty ||
        _orderController.text.trim().isEmpty ||
        _titleController.text.trim().isEmpty) {
      return false;
    }
    return true;
  }

  Map<String, dynamic>? _buildResult() {
    if (!_validate()) return null;
    final groupNo = int.tryParse(_groupNoController.text.trim());
    final order = int.tryParse(_orderController.text.trim());
    if (groupNo == null || order == null) return null;

    return {
      'presentation': {
        'class_id': _classId,
        'presentation_type_id': _typeId,
        'group_no': groupNo,
        'presentation_order': order,
        'title': _titleController.text.trim(),
        'leader_student_id': _leaderId,
        'presentation_date': _formatDate(_date),
        'description': _descriptionController.text.trim(),
        if (!_isEdit)
          'created_at': DateTime.now().toIso8601String(),
      },
      'member_ids': _memberIds.toList(),
    };
  }

  @override
  void dispose() {
    _groupNoController.dispose();
    _orderController.dispose();
    _titleController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Widget _memberCheckboxes() {
    return ConstrainedBox(
      constraints: const BoxConstraints(maxHeight: 180),
      child: ListView.builder(
        shrinkWrap: true,
        itemCount: _students.length,
        itemBuilder: (_, index) {
          final s = _students[index];
          final id = s['stu_id'] as int;
          return CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            dense: true,
            title: Text(
              s['stu_name'].toString(),
              overflow: TextOverflow.ellipsis,
            ),
            value: _memberIds.contains(id),
            onChanged: (checked) {
              setState(() {
                if (checked == true) {
                  _memberIds.add(id);
                } else {
                  _memberIds.remove(id);
                }
              });
            },
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final maxDialogHeight = MediaQuery.sizeOf(context).height * 0.85;

    return AlertDialog(
      title: Text(_isEdit ? 'Edit Presentation' : 'Create Presentation'),
      content: SizedBox(
        width: double.maxFinite,
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: maxDialogHeight - 140),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
              DropdownButtonFormField<int>(
                value: _classId,
                isExpanded: true,
                decoration: const InputDecoration(
                  labelText: 'Class *',
                  border: OutlineInputBorder(),
                ),
                items: widget.classes
                    .map(
                      (c) => DropdownMenuItem<int>(
                        value: c['id'] as int,
                        child: Text(
                          c['name'].toString(),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    )
                    .toList(),
                onChanged: (v) {
                  setState(() {
                    _classId = v;
                    _leaderId = null;
                    _memberIds.clear();
                  });
                  _loadStudents();
                },
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<int>(
                value: _typeId,
                isExpanded: true,
                decoration: const InputDecoration(
                  labelText: 'Presentation Type *',
                  border: OutlineInputBorder(),
                ),
                items: widget.presentationTypes
                    .map(
                      (t) => DropdownMenuItem<int>(
                        value: t['id'] as int,
                        child: Text(
                          t['name'].toString(),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    )
                    .toList(),
                onChanged: (v) => setState(() => _typeId = v),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _groupNoController,
                      decoration: const InputDecoration(
                        labelText: 'Group No *',
                        border: OutlineInputBorder(),
                      ),
                      keyboardType: TextInputType.number,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextField(
                      controller: _orderController,
                      decoration: const InputDecoration(
                        labelText: 'Presentation Order *',
                        border: OutlineInputBorder(),
                      ),
                      keyboardType: TextInputType.number,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _titleController,
                decoration: const InputDecoration(
                  labelText: 'Title *',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.title),
                ),
              ),
              const SizedBox(height: 12),
              if (_loadingStudents)
                const Padding(
                  padding: EdgeInsets.all(8),
                  child: Center(child: CircularProgressIndicator()),
                )
              else if (_students.isEmpty)
                const Text(
                  'No students in this class. Add students first.',
                  style: TextStyle(color: Colors.orange),
                )
              else ...[
                DropdownButtonFormField<int>(
                  value: _leaderId,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Group Leader',
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.person),
                  ),
                  items: [
                    const DropdownMenuItem<int>(
                      value: null,
                      child: Text('Select leader'),
                    ),
                    ..._students.map(
                      (s) => DropdownMenuItem<int>(
                        value: s['stu_id'] as int,
                        child: Text(
                          s['stu_name'].toString(),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ),
                  ],
                  onChanged: (v) => setState(() => _leaderId = v),
                ),
                const SizedBox(height: 12),
                const Text(
                  'Group Members',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 4),
                _memberCheckboxes(),
              ],
              const SizedBox(height: 12),
              TextField(
                controller: _descriptionController,
                decoration: const InputDecoration(
                  labelText: 'Description',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.description),
                ),
                maxLines: 3,
              ),
              const SizedBox(height: 12),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.calendar_today,
                    color: Color(0xFF6A5AE0),),
                title: const Text('Presentation Date *'),
                subtitle: Text(_formatDate(_date)),
                trailing: const Icon(Icons.chevron_right),
                onTap: _pickDate,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                  side: BorderSide(color: Colors.grey.shade400),
                ),
              ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: () {
            final result = _buildResult();
            if (result == null) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Please fill all required fields'),
                  backgroundColor: Colors.red,
                ),
              );
              return;
            }
            Navigator.pop(context, result);
          },
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF6A5AE0),
            foregroundColor: Colors.white,
          ),
          child: Text(_isEdit ? 'Save' : 'Create'),
        ),
      ],
    );
  }
}
