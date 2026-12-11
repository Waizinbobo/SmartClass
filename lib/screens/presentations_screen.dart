import 'package:flutter/material.dart';
import '../models/presentation_model.dart';
import '../services/database_service.dart';
import '../services/pdf_export_service.dart';
import '../widgets/presentation_form_dialog.dart';
import '../widgets/pdf_export_helper.dart';
import 'presentation_detail_screen.dart';

/// Spacing & color tokens for presentation list UI.
abstract final class _PresentationUi {
  static const primary = Color(0xFF6A5AE0);
  static const primaryLight = Color(0xFF4A90E2);
  static const textPrimary = Color(0xFF1A1D26);
  static const textSecondary = Color(0xFF6B7280);
  static const surface = Color(0xFFF8F9FC);
  static const border = Color(0xFFE8ECF4);

  static const double xs = 8;
  static const double sm = 12;
  static const double md = 16;
  static const double lg = 24;
  static const double xl = 32;
}

class PresentationsScreen extends StatefulWidget {
  const PresentationsScreen({super.key});

  @override
  State<PresentationsScreen> createState() => _PresentationsScreenState();
}

class _PresentationsScreenState extends State<PresentationsScreen> {
  final DatabaseService _db = DatabaseService();
  final PdfExportService _pdfExport = PdfExportService();
  List<PresentationModel> _presentations = [];
  List<Map<String, dynamic>> _classes = [];
  List<Map<String, dynamic>> _types = [];
  Map<String, int> _stats = {
    'totalPresentations': 0,
    'totalGroups': 0,
    'totalTypes': 0,
  };
  String _searchQuery = '';
  String _filterClass = 'All';
  String _filterType = 'All';
  String _filterGroupNo = 'All';
  String _filterOrder = 'All';
  bool _loading = true;
  bool _filtersExpanded = false;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _loading = true);
    final classes = await _db.getClasses();
    final types = await _db.getPresentationTypes();
    final stats = await _db.getPresentationStatistics();
    final raw = await _db.getPresentations(
      classId: _filterClass == 'All' ? null : int.tryParse(_filterClass),
      presentationTypeId:
          _filterType == 'All' ? null : int.tryParse(_filterType),
      searchTitle: _searchQuery.isEmpty ? null : _searchQuery,
      groupNo: _filterGroupNo == 'All' ? null : int.tryParse(_filterGroupNo),
      presentationOrder: _filterOrder == 'All' ? null : int.tryParse(_filterOrder),
    );
    if (!mounted) return;
    setState(() {
      _classes = classes;
      _types = types;
      _stats = stats;
      _presentations =
          raw.map((m) => PresentationModel.fromMap(m)).toList();
      _loading = false;
    });
  }

  Future<void> _openCreate() async {
    if (_types.isEmpty) {
      _snack('Create presentation types first (Types tab)', isError: true);
      return;
    }
    if (_classes.isEmpty) {
      _snack('Create a class first', isError: true);
      return;
    }
    final result = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (_) => PresentationFormDialog(
        classes: _classes,
        presentationTypes: _types,
      ),
    );
    if (result == null) return;
    try {
      await _db.insertPresentationWithMembers(
        presentation: result['presentation'] as Map<String, dynamic>,
        memberStudentIds: List<int>.from(result['member_ids'] as List),
      );
      await _loadData();
      _snack('Presentation created successfully');
    } catch (e) {
      _snack('Error creating presentation: $e', isError: true);
    }
  }

  Future<void> _openEdit(PresentationModel p) async {
    final result = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (_) => PresentationFormDialog(
        classes: _classes,
        presentationTypes: _types,
        existing: p,
      ),
    );
    if (result == null || p.id == null) return;
    try {
      await _db.updatePresentationWithMembers(
        id: p.id!,
        presentation: result['presentation'] as Map<String, dynamic>,
        memberStudentIds: List<int>.from(result['member_ids'] as List),
      );
      await _loadData();
      _snack('Presentation updated successfully');
    } catch (e) {
      _snack('Error updating presentation: $e', isError: true);
    }
  }

  Future<void> _confirmDelete(PresentationModel p) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Presentation'),
        content: Text('Delete "${p.title}"? This cannot be undone.'),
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
    if (ok != true || p.id == null) return;
    try {
      await _db.deletePresentation(p.id!);
      await _loadData();
      _snack('Presentation deleted');
    } catch (e) {
      _snack('Error deleting presentation: $e', isError: true);
    }
  }

  void _snack(String msg, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: isError ? Colors.red : Colors.green,
      ),
    );
  }

  void _openDetail(int id) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => PresentationDetailScreen(presentationId: id),
      ),
    ).then((_) => _loadData());
  }

  Future<void> _exportPresentationPdf() async {
    if (_types.isEmpty) {
      _snack('Create presentation types first', isError: true);
      return;
    }

    final typeId = await showSubjectTypePicker(context, _types);
    if (typeId == null || !mounted) return;

    await runPdfExport(
      context,
      () => _pdfExport.exportPresentationReportBySubject(typeId),
      successPrefix: 'Presentation report saved to',
    );
  }

  bool get _hasActiveFilters =>
      _searchQuery.isNotEmpty ||
      _filterClass != 'All' ||
      _filterType != 'All' ||
      _filterGroupNo != 'All' ||
      _filterOrder != 'All';

  void _clearFilters() {
    setState(() {
      _searchQuery = '';
      _filterClass = 'All';
      _filterType = 'All';
      _filterGroupNo = 'All';
      _filterOrder = 'All';
    });
    _loadData();
  }

  // ——— Section: Header ———

  Widget _buildHeaderSection() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        _PresentationUi.lg,
        _PresentationUi.lg,
        _PresentationUi.md,
        _PresentationUi.md,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Presentations',
                  style: TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.w700,
                    color: _PresentationUi.textPrimary,
                    letterSpacing: -0.5,
                  ),
                ),
                const SizedBox(height: _PresentationUi.xs),
                Text(
                  'Manage group presentations by semester',
                  style: TextStyle(
                    fontSize: 14,
                    height: 1.4,
                    color: _PresentationUi.textSecondary.withValues(alpha: 0.9),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: _PresentationUi.sm),
          Material(
            color: _PresentationUi.surface,
            borderRadius: BorderRadius.circular(14),
            child: InkWell(
              onTap: _exportPresentationPdf,
              borderRadius: BorderRadius.circular(14),
              child: const Tooltip(
                message: 'Export presentation PDF by subject',
                child: Padding(
                  padding: EdgeInsets.all(_PresentationUi.sm),
                  child: Icon(
                    Icons.picture_as_pdf_outlined,
                    color: _PresentationUi.primary,
                    size: 22,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: _PresentationUi.xs),
          Material(
            color: _PresentationUi.primary,
            borderRadius: BorderRadius.circular(14),
            elevation: 0,
            child: InkWell(
              onTap: _openCreate,
              borderRadius: BorderRadius.circular(14),
              child: const Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: _PresentationUi.md,
                  vertical: _PresentationUi.sm,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.add, color: Colors.white, size: 20),
                    SizedBox(width: 6),
                    Text(
                      'New',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w600,
                        fontSize: 15,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ——— Section: Stats ———

  Widget _buildStatsSection() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: _PresentationUi.lg),
      child: Row(
        children: [
          Expanded(
            child: _statTile(
              label: 'Presentations',
              value: '${_stats['totalPresentations'] ?? 0}',
              icon: Icons.present_to_all_outlined,
              accent: _PresentationUi.primary,
            ),
          ),
          const SizedBox(width: _PresentationUi.sm),
          Expanded(
            child: _statTile(
              label: 'Groups',
              value: '${_stats['totalGroups'] ?? 0}',
              icon: Icons.groups_outlined,
              accent: const Color(0xFF10B981),
            ),
          ),
          const SizedBox(width: _PresentationUi.sm),
          Expanded(
            child: _statTile(
              label: 'Subjects',
              value: '${_stats['totalTypes'] ?? 0}',
              icon: Icons.category_outlined,
              accent: _PresentationUi.primaryLight,
            ),
          ),
        ],
      ),
    );
  }

  Widget _statTile({
    required String label,
    required String value,
    required IconData icon,
    required Color accent,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: _PresentationUi.md,
        vertical: _PresentationUi.md,
      ),
      decoration: BoxDecoration(
        color: accent.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: accent.withValues(alpha: 0.12)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 22, color: accent),
          const SizedBox(height: _PresentationUi.sm),
          Text(
            value,
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w700,
              color: accent,
              height: 1,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w500,
              color: _PresentationUi.textSecondary,
            ),
          ),
        ],
      ),
    );
  }

  // ——— Section: Filters ———

  Widget _buildFiltersSection() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        _PresentationUi.lg,
        _PresentationUi.lg,
        _PresentationUi.lg,
        _PresentationUi.sm,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Text(
                'Search & filter',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: _PresentationUi.textSecondary,
                  letterSpacing: 0.3,
                ),
              ),
              const Spacer(),
              if (_hasActiveFilters)
                TextButton(
                  onPressed: _clearFilters,
                  style: TextButton.styleFrom(
                    foregroundColor: _PresentationUi.primary,
                    padding: EdgeInsets.zero,
                    minimumSize: const Size(0, 32),
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  child: const Text('Clear all'),
                ),
              IconButton(
                visualDensity: VisualDensity.compact,
                icon: Icon(
                  _filtersExpanded
                      ? Icons.expand_less
                      : Icons.tune_rounded,
                  color: _PresentationUi.primary,
                ),
                onPressed: () {
                  setState(() => _filtersExpanded = !_filtersExpanded);
                },
                tooltip: _filtersExpanded ? 'Hide filters' : 'Show filters',
              ),
            ],
          ),
          const SizedBox(height: _PresentationUi.sm),
          TextField(
            decoration: InputDecoration(
              hintText: 'Search by title…',
              hintStyle: TextStyle(color: Colors.grey.shade500),
              prefixIcon: Icon(Icons.search,
                  color: Colors.grey.shade500, size: 22,),
              suffixIcon: _searchQuery.isNotEmpty
                  ? IconButton(
                      icon: const Icon(Icons.close, size: 20),
                      onPressed: () {
                        setState(() => _searchQuery = '');
                        _loadData();
                      },
                    )
                  : null,
              filled: true,
              fillColor: _PresentationUi.surface,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: const BorderSide(color: _PresentationUi.border),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: const BorderSide(color: _PresentationUi.border),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: const BorderSide(
                  color: _PresentationUi.primary,
                  width: 1.5,
                ),
              ),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: _PresentationUi.md,
                vertical: 14,
              ),
            ),
            onChanged: (v) {
              setState(() => _searchQuery = v);
              _loadData();
            },
          ),
          if (_filtersExpanded) ...[
            const SizedBox(height: _PresentationUi.md),
            _compactFilterRow(
              icon: Icons.class_outlined,
              label: 'Class',
              value: _filterClass,
              allLabel: 'All classes',
              items: _classes,
              onChanged: (v) {
                setState(() => _filterClass = v ?? 'All');
                _loadData();
              },
            ),
            const SizedBox(height: _PresentationUi.sm),
            _compactFilterRow(
              icon: Icons.book_outlined,
              label: 'Subject',
              value: _filterType,
              allLabel: 'All subjects',
              items: _types,
              onChanged: (v) {
                setState(() => _filterType = v ?? 'All');
                _loadData();
              },
            ),
            const SizedBox(height: _PresentationUi.sm),
            _compactFilterRow(
              icon: Icons.group_outlined,
              label: 'Group No',
              value: _filterGroupNo,
              allLabel: 'All groups',
              items: _getGroupNumbers(),
              onChanged: (v) {
                setState(() => _filterGroupNo = v ?? 'All');
                _loadData();
              },
            ),
            const SizedBox(height: _PresentationUi.sm),
            _compactFilterRow(
              icon: Icons.format_list_numbered_outlined,
              label: 'Order',
              value: _filterOrder,
              allLabel: 'All orders',
              items: _getPresentationOrders(),
              onChanged: (v) {
                setState(() => _filterOrder = v ?? 'All');
                _loadData();
              },
            ),
          ] else if (_hasActiveFilters) ...[
            const SizedBox(height: _PresentationUi.sm),
            Wrap(
              spacing: _PresentationUi.xs,
              runSpacing: _PresentationUi.xs,
              children: [
                if (_filterClass != 'All')
                  _activeFilterChip(
                    _classLabel(_filterClass),
                    () {
                      setState(() => _filterClass = 'All');
                      _loadData();
                    },
                  ),
                if (_filterType != 'All')
                  _activeFilterChip(
                    _typeLabel(_filterType),
                    () {
                      setState(() => _filterType = 'All');
                      _loadData();
                    },
                  ),
                if (_filterGroupNo != 'All')
                  _activeFilterChip(
                    'Group $_filterGroupNo',
                    () {
                      setState(() => _filterGroupNo = 'All');
                      _loadData();
                    },
                  ),
                if (_filterOrder != 'All')
                  _activeFilterChip(
                    'Order #$_filterOrder',
                    () {
                      setState(() => _filterOrder = 'All');
                      _loadData();
                    },
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  String _classLabel(String id) {
    final match =
        _classes.where((c) => c['id'].toString() == id).toList();
    return match.isEmpty ? 'Class' : match.first['name'].toString();
  }

  String _typeLabel(String id) {
    final match = _types.where((t) => t['id'].toString() == id).toList();
    return match.isEmpty ? 'Subject' : match.first['name'].toString();
  }

  List<Map<String, dynamic>> _getGroupNumbers() {
    final groupNos = _presentations.map((p) => p.groupNo).toSet().toList();
    groupNos.sort();
    return groupNos.map((no) => {'id': no.toString(), 'name': 'Group $no'}).toList();
  }

  List<Map<String, dynamic>> _getPresentationOrders() {
    final orders = _presentations.map((p) => p.presentationOrder).toSet().toList();
    orders.sort();
    return orders.map((order) => {'id': order.toString(), 'name': 'Order #$order'}).toList();
  }

  Widget _activeFilterChip(String label, VoidCallback onRemove) {
    return InputChip(
      label: Text(label, style: const TextStyle(fontSize: 12)),
      deleteIcon: const Icon(Icons.close, size: 16),
      onDeleted: onRemove,
      backgroundColor: _PresentationUi.primary.withValues(alpha: 0.08),
      side: BorderSide(color: _PresentationUi.primary.withValues(alpha: 0.2)),
      labelStyle: const TextStyle(color: _PresentationUi.primary),
    );
  }

  Widget _compactFilterRow({
    required IconData icon,
    required String label,
    required String value,
    required String allLabel,
    required List<Map<String, dynamic>> items,
    required ValueChanged<String?> onChanged,
  }) {
    return Row(
      children: [
        Icon(icon, size: 20, color: _PresentationUi.textSecondary),
        const SizedBox(width: _PresentationUi.sm),
        SizedBox(
          width: 72,
          child: Text(
            label,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w500,
              color: _PresentationUi.textSecondary,
            ),
          ),
        ),
        Expanded(
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              value: value,
              isExpanded: true,
              borderRadius: BorderRadius.circular(12),
              items: [
                DropdownMenuItem(value: 'All', child: Text(allLabel)),
                ...items.map(
                  (item) => DropdownMenuItem(
                    value: item['id'].toString(),
                    child: Text(
                      item['name'].toString(),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
              ],
              onChanged: onChanged,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildListSectionHeader() {
    final count = _presentations.length;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        _PresentationUi.lg,
        _PresentationUi.md,
        _PresentationUi.lg,
        _PresentationUi.sm,
      ),
      child: Row(
        children: [
          Text(
            'All presentations',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: _PresentationUi.textPrimary.withValues(alpha: 0.85),
            ),
          ),
          const SizedBox(width: _PresentationUi.xs),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: _PresentationUi.surface,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              '$count',
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: _PresentationUi.primary,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _sectionDivider() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: _PresentationUi.lg),
      child: Divider(height: 1, color: Colors.grey.shade200),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Colors.white,
      child: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(child: _buildHeaderSection()),
          SliverToBoxAdapter(child: _buildStatsSection()),
          SliverToBoxAdapter(child: const SizedBox(height: _PresentationUi.lg)),
          SliverToBoxAdapter(child: _sectionDivider()),
          SliverToBoxAdapter(child: _buildFiltersSection()),
          SliverToBoxAdapter(child: _sectionDivider()),
          if (!_loading && _presentations.isNotEmpty)
            SliverToBoxAdapter(child: _buildListSectionHeader()),
          if (_loading)
            const SliverFillRemaining(
              hasScrollBody: false,
              child: Center(
                child: Padding(
                  padding: EdgeInsets.all(_PresentationUi.xl),
                  child: CircularProgressIndicator(
                    color: _PresentationUi.primary,
                  ),
                ),
              ),
            )
          else if (_presentations.isEmpty)
            SliverFillRemaining(
              hasScrollBody: false,
              child: _emptyState(),
            )
          else
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(
                _PresentationUi.lg,
                _PresentationUi.sm,
                _PresentationUi.lg,
                _PresentationUi.xl,
              ),
              sliver: SliverList(
                delegate: SliverChildBuilderDelegate(
                  (_, i) => Padding(
                    padding: const EdgeInsets.only(bottom: _PresentationUi.md),
                    child: _presentationCard(_presentations[i]),
                  ),
                  childCount: _presentations.length,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _emptyState() {
    return Padding(
      padding: const EdgeInsets.all(_PresentationUi.xl),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(_PresentationUi.lg),
            decoration: BoxDecoration(
              color: _PresentationUi.surface,
              shape: BoxShape.circle,
            ),
            child: Icon(Icons.present_to_all_outlined,
                size: 48, color: Colors.grey.shade400,),
          ),
          const SizedBox(height: _PresentationUi.lg),
          const Text(
            'No presentations yet',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w600,
              color: _PresentationUi.textPrimary,
            ),
          ),
          const SizedBox(height: _PresentationUi.xs),
          Text(
            _hasActiveFilters
                ? 'Try adjusting your search or filters'
                : 'Create your first group presentation',
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 14,
              color: _PresentationUi.textSecondary,
              height: 1.5,
            ),
          ),
          const SizedBox(height: _PresentationUi.lg),
          FilledButton.icon(
            onPressed: _hasActiveFilters ? _clearFilters : _openCreate,
            icon: Icon(_hasActiveFilters ? Icons.filter_alt_off : Icons.add),
            label: Text(_hasActiveFilters ? 'Clear filters' : 'Create presentation'),
            style: FilledButton.styleFrom(
              backgroundColor: _PresentationUi.primary,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(
                horizontal: _PresentationUi.lg,
                vertical: _PresentationUi.md,
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _presentationCard(PresentationModel p) {
    return Material(
      color: Colors.white,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: const BorderSide(color: _PresentationUi.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => p.id != null ? _openDetail(p.id!) : null,
        child: Padding(
          padding: const EdgeInsets.all(_PresentationUi.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  _subjectBadge(p.presentationTypeName ?? 'Subject'),
                  const Spacer(),
                  _groupBadge(p.groupNo, p.presentationOrder),
                  PopupMenuButton<String>(
                    icon: Icon(Icons.more_horiz,
                        color: Colors.grey.shade600,),
                    padding: EdgeInsets.zero,
                    onSelected: (v) {
                      if (v == 'edit') _openEdit(p);
                      if (v == 'delete') _confirmDelete(p);
                    },
                    itemBuilder: (_) => const [
                      PopupMenuItem(
                        value: 'edit',
                        child: Text('Edit'),
                      ),
                      PopupMenuItem(
                        value: 'delete',
                        child: Text('Delete',
                            style: TextStyle(color: Colors.red),),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: _PresentationUi.md),
              Text(
                p.title,
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                  color: _PresentationUi.textPrimary,
                  height: 1.3,
                  letterSpacing: -0.3,
                ),
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: _PresentationUi.lg),
              const Divider(height: 1, color: _PresentationUi.border),
              const SizedBox(height: _PresentationUi.md),
              _metaLine(
                Icons.person_outline,
                'Leader',
                p.leaderDisplay,
              ),
              const SizedBox(height: _PresentationUi.sm),
              _metaLine(
                Icons.class_outlined,
                'Class',
                p.className ?? '—',
              ),
              const SizedBox(height: _PresentationUi.sm),
              Row(
                children: [
                  Expanded(
                    child: _metaLine(
                      Icons.calendar_today_outlined,
                      'Date',
                      p.presentationDate,
                      compact: true,
                    ),
                  ),
                  const SizedBox(width: _PresentationUi.md),
                  Expanded(
                    child: _metaLine(
                      Icons.people_outline,
                      'Members',
                      '${p.memberCount}',
                      compact: true,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _subjectBadge(String subject) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: _PresentationUi.sm,
        vertical: 6,
      ),
      decoration: BoxDecoration(
        color: _PresentationUi.primary.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        subject,
        style: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: _PresentationUi.primary,
        ),
      ),
    );
  }

  Widget _groupBadge(int groupNo, int order) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: _PresentationUi.sm,
        vertical: 6,
      ),
      decoration: BoxDecoration(
        color: _PresentationUi.surface,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: _PresentationUi.border),
      ),
      child: Text(
        'Group $groupNo · #$order',
        style: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w500,
          color: _PresentationUi.textSecondary,
        ),
      ),
    );
  }

  Widget _metaLine(
    IconData icon,
    String label,
    String value, {
    bool compact = false,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 18, color: _PresentationUi.textSecondary),
        const SizedBox(width: _PresentationUi.sm),
        if (!compact)
          SizedBox(
            width: 56,
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 13,
                color: _PresentationUi.textSecondary,
              ),
            ),
          ),
        Expanded(
          child: Text(
            compact ? '$label · $value' : value,
            style: TextStyle(
              fontSize: compact ? 13 : 14,
              fontWeight: compact ? FontWeight.w500 : FontWeight.w600,
              color: _PresentationUi.textPrimary,
            ),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }
}
