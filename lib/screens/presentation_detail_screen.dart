import 'package:flutter/material.dart';
import '../models/presentation_model.dart';
import '../services/database_service.dart';
import '../widgets/presentation_form_dialog.dart';

class PresentationDetailScreen extends StatefulWidget {
  final int presentationId;

  const PresentationDetailScreen({super.key, required this.presentationId});

  @override
  State<PresentationDetailScreen> createState() =>
      _PresentationDetailScreenState();
}

class _PresentationDetailScreenState extends State<PresentationDetailScreen> {
  final DatabaseService _db = DatabaseService();
  PresentationDetailData? _data;
  List<Map<String, dynamic>> _classes = [];
  List<Map<String, dynamic>> _types = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final raw = await _db.getPresentationDetailData(widget.presentationId);
    final classes = await _db.getClasses();
    final types = await _db.getPresentationTypes();
    if (!mounted) return;

    if (raw.isEmpty || raw['presentation'] == null) {
      setState(() {
        _data = null;
        _loading = false;
      });
      return;
    }

    final presentation =
        PresentationModel.fromMap(raw['presentation'] as Map<String, dynamic>);
    final members = (raw['members'] as List)
        .map((m) =>
            PresentationMemberModel.fromMap(m as Map<String, dynamic>),)
        .toList();

    setState(() {
      _data = PresentationDetailData(
        presentation: presentation,
        members: members,
      );
      _classes = classes;
      _types = types;
      _loading = false;
    });
  }

  Future<void> _edit() async {
    if (_data == null) return;
    final result = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (_) => PresentationFormDialog(
        classes: _classes,
        presentationTypes: _types,
        existing: _data!.presentation,
      ),
    );
    if (result == null) return;
    try {
      await _db.updatePresentationWithMembers(
        id: widget.presentationId,
        presentation: result['presentation'] as Map<String, dynamic>,
        memberStudentIds:
            List<int>.from(result['member_ids'] as List),
      );
      await _load();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Presentation updated'),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = _data?.presentation;

    return Scaffold(
      backgroundColor: const Color(0xFFF6F8FB),
      appBar: AppBar(
        backgroundColor: const Color(0xFF6A5AE0),
        foregroundColor: Colors.white,
        title: Text(p?.title ?? 'Presentation'),
        actions: [
          if (p != null)
            IconButton(
              icon: const Icon(Icons.edit),
              onPressed: _edit,
              tooltip: 'Edit',
            ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _data == null
              ? const Center(child: Text('Presentation not found'))
              : RefreshIndicator(
                  onRefresh: _load,
                  child: SingleChildScrollView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _headerCard(p!),
                        const SizedBox(height: 16),
                        _infoCard(p),
                        const SizedBox(height: 16),
                        _membersCard(_data!.members),
                      ],
                    ),
                  ),
                ),
    );
  }

  Widget _headerCard(PresentationModel p) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF6A5AE0), Color(0xFF4A90E2)],
        ),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF6A5AE0).withValues(alpha: 0.3),
            blurRadius: 12,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  'Group ${p.groupNo}',
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  'Order #${p.presentationOrder}',
                  style: const TextStyle(color: Colors.white),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            p.title,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 22,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            p.presentationTypeName ?? 'Subject',
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.9),
              fontSize: 15,
            ),
          ),
        ],
      ),
    );
  }

  Widget _infoCard(PresentationModel p) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withValues(alpha: 0.1),
            blurRadius: 10,
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Details',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: Color(0xFF6A5AE0),
            ),
          ),
          const Divider(),
          _row(Icons.class_, 'Class', p.className ?? '—'),
          _row(Icons.category, 'Subject', p.presentationTypeName ?? '—'),
          _row(Icons.group, 'Group No', '${p.groupNo}'),
          _row(Icons.format_list_numbered, 'Presentation Order',
              '${p.presentationOrder}',),
          _row(Icons.calendar_today, 'Date', p.presentationDate),
          if (p.description.isNotEmpty) ...[
            const SizedBox(height: 8),
            const Text(
              'Description',
              style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
            ),
            const SizedBox(height: 4),
            Text(
              p.description,
              style: TextStyle(color: Colors.grey.shade700, height: 1.4),
            ),
          ],
        ],
      ),
    );
  }

  Widget _row(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: const Color(0xFF6A5AE0)),
          const SizedBox(width: 12),
          SizedBox(
            width: 120,
            child: Text(
              label,
              style: TextStyle(
                fontWeight: FontWeight.w600,
                color: Colors.grey.shade700,
                fontSize: 13,
              ),
            ),
          ),
          Expanded(
            child: Text(value, style: const TextStyle(fontSize: 14)),
          ),
        ],
      ),
    );
  }

  Widget _membersCard(List<PresentationMemberModel> members) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withValues(alpha: 0.1),
            blurRadius: 10,
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Text(
                'Members',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF6A5AE0),
                ),
              ),
              const Spacer(),
              Chip(
                label: Text('${members.length}'),
                backgroundColor:
                    const Color(0xFF6A5AE0).withValues(alpha: 0.1),
              ),
            ],
          ),
          const Divider(),
          if (members.isEmpty)
            const Padding(
              padding: EdgeInsets.all(12),
              child: Text(
                'No members assigned',
                style: TextStyle(color: Colors.grey),
              ),
            )
          else
            ...members.map(
              (m) => ListTile(
                contentPadding: EdgeInsets.zero,
                leading: CircleAvatar(
                  backgroundColor:
                      const Color(0xFF6A5AE0).withValues(alpha: 0.15),
                  child: Text(
                    (m.studentRoll ?? '?').substring(0, 1),
                    style: const TextStyle(
                      color: Color(0xFF6A5AE0),
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                title: Text(m.studentName ?? 'Student'),
                subtitle: Text('Roll: ${m.studentRoll ?? '—'}'),
              ),
            ),
        ],
      ),
    );
  }
}
