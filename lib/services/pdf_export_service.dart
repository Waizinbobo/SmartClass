import 'dart:io';

import 'package:flutter/services.dart' show rootBundle;
import 'package:path/path.dart' as path;
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:permission_handler/permission_handler.dart';
import 'package:printing/printing.dart';

import '../models/event_model.dart';
import '../models/presentation_model.dart';
import 'database_service.dart';

/// Generates and saves SmartClass reports as PDF files.
class PdfExportService {
  final DatabaseService _db = DatabaseService();

  static const _primaryColor = PdfColor.fromInt(0xFF6A5AE0);
  static const _headerTextColor = PdfColors.white;
  static const _accentLight = PdfColor.fromInt(0xFFF0EDFF);

  static _PdfFontSet? _cachedFonts;

  /// Saved under Downloads/SmartClass_Reports.
  Future<String> getReportsDirectoryPath() async {
    final dir = await _getReportsDirectory();
    return dir.path;
  }

  /// Class report: name, teacher, room, total students, student table.
  Future<String> exportClassReport(int classId) async {
    final classData = await _db.getClass(classId);
    if (classData == null) {
      throw Exception('Class not found');
    }

    final students = await _db.getStudents(classId);
    final className = classData['name']?.toString() ?? 'Class';
    final teacherName = classData['teacher_name']?.toString() ?? '—';
    final room = classData['room_number']?.toString() ?? '—';

    final doc = pw.Document();
    final fonts = await _loadFonts();

    doc.addPage(
      pw.MultiPage(
        pageTheme: _pageTheme(fonts),
        build: (context) => [
          _reportTitle('Class Report', fonts),
          pw.SizedBox(height: 16),
          _infoGrid(fonts, [
            _InfoItem('Class Name', className),
            _InfoItem('Teacher Name', teacherName),
            _InfoItem('Room', room),
            _InfoItem('Total Students', '${students.length}'),
          ]),
          pw.SizedBox(height: 24),
          _sectionHeading('Student List', fonts),
          pw.SizedBox(height: 8),
          _dataTable(
            fonts: fonts,
            headers: ['Roll No', 'Name', 'Phone', 'Address'],
            rows: students
                .map(
                  (s) => [
                    s['roll_no']?.toString() ?? '',
                    s['stu_name']?.toString() ?? '',
                    s['ph_no']?.toString() ?? '—',
                    s['address']?.toString() ?? '—',
                  ],
                )
                .toList(),
            columnFlex: const [1, 2, 2, 3],
          ),
          pw.SizedBox(height: 16),
          _footer(fonts, 'SmartClass Class Report'),
        ],
      ),
    );

    final filename =
        'class_report_${_sanitize(className)}_${_timestamp()}.pdf';
    return _savePdf(doc, filename);
  }

  /// Event report: event info + dynamic student/event table.
  Future<String> exportEventReport(int eventId) async {
    final raw = await _db.getEventDetailData(eventId);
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

    final data = EventDetailData(
      event: event,
      columns: columns,
      rows: rows,
      valuesByRowAndColumn: valuesByRowAndColumn,
    );

    return exportEventReportFromData(data);
  }

  Future<String> exportEventReportFromData(EventDetailData data) async {
    final event = data.event;
    final doc = pw.Document();
    final fonts = await _loadFonts();

    final tableHeaders = [
      'Roll No',
      'Student Name',
      ...data.columns.map((c) => c.name),
    ];

    final tableRows = data.rows.map((row) {
      final rowId = row.id!;
      return [
        row.rollNo,
        row.studentName,
        ...data.columns.map((col) {
          final value = data.valueFor(rowId, col.id!);
          return _formatEventCellValue(col.columnType, value);
        }),
      ];
    }).toList();

    doc.addPage(
      pw.MultiPage(
        pageTheme: _pageTheme(fonts),
        build: (context) => [
          _reportTitle('Event Report', fonts),
          pw.SizedBox(height: 16),
          _infoGrid(fonts, [
            _InfoItem('Event Title', event.title),
            _InfoItem('Class', event.className ?? '—'),
            _InfoItem('Total Records', '${data.rows.length}'),
            _InfoItem('Custom Columns', '${data.columns.length}'),
          ]),
          pw.SizedBox(height: 24),
          _sectionHeading('Event Records', fonts),
          pw.SizedBox(height: 8),
          _dataTable(
            fonts: fonts,
            headers: tableHeaders,
            rows: tableRows,
          ),
          pw.SizedBox(height: 16),
          _footer(fonts, 'SmartClass Event Report'),
        ],
      ),
    );

    final filename =
        'event_report_${_sanitize(event.title)}_${_timestamp()}.pdf';
    return _savePdf(doc, filename);
  }

  /// Presentation report filtered by subject (presentation type).
  Future<String> exportPresentationReportBySubject(int typeId) async {
    final types = await _db.getPresentationTypes();
    final typeMatch =
        types.where((t) => t['id'] == typeId).toList();
    if (typeMatch.isEmpty) {
      throw Exception('Subject type not found');
    }

    final subjectName = typeMatch.first['name']?.toString() ?? 'Subject';
    final subjectDescription =
        typeMatch.first['description']?.toString() ?? '';

    final rawPresentations = await _db.getPresentations(
      presentationTypeId: typeId,
    );
    if (rawPresentations.isEmpty) {
      throw Exception('No presentations found for this subject');
    }

    final presentations =
        rawPresentations.map((m) => PresentationModel.fromMap(m)).toList()
          ..sort((a, b) {
            final groupCompare = a.groupNo.compareTo(b.groupNo);
            if (groupCompare != 0) return groupCompare;
            return a.presentationOrder.compareTo(b.presentationOrder);
          });

    final membersByPresentationId = <int, List<PresentationMemberModel>>{};
    for (final p in presentations) {
      if (p.id == null) continue;
      final memberMaps = await _db.getPresentationMembers(p.id!);
      membersByPresentationId[p.id!] = memberMaps
          .map((m) => PresentationMemberModel.fromMap(m))
          .toList();
    }

    final doc = pw.Document();
    final fonts = await _loadFonts();

    final groupNos = presentations.map((p) => p.groupNo).toSet().toList()
      ..sort();

    doc.addPage(
      pw.MultiPage(
        pageTheme: _pageTheme(fonts),
        build: (context) {
          final widgets = <pw.Widget>[
            _reportTitle('Presentation Report', fonts),
            pw.SizedBox(height: 16),
            _infoGrid(fonts, [
              _InfoItem('Subject Type', subjectName),
              if (subjectDescription.isNotEmpty)
                _InfoItem('Description', subjectDescription),
              _InfoItem('Total Groups', '${groupNos.length}'),
              _InfoItem('Total Presentations', '${presentations.length}'),
            ]),
            pw.SizedBox(height: 24),
            _sectionHeading('Presentations by Group', fonts),
            pw.SizedBox(height: 8),
          ];

          for (final groupNo in groupNos) {
            final groupItems =
                presentations.where((p) => p.groupNo == groupNo).toList();

            widgets.addAll([
              pw.Container(
                margin: const pw.EdgeInsets.only(bottom: 8, top: 8),
                padding: const pw.EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                decoration: pw.BoxDecoration(
                  color: _accentLight,
                  borderRadius: pw.BorderRadius.circular(6),
                ),
                child: _mixedText(
                  'Group $groupNo',
                  fonts,
                  fontSize: 12,
                  bold: true,
                  color: _primaryColor,
                ),
              ),
              _dataTable(
                fonts: fonts,
                headers: [
                  'Group No',
                  'Presentation Order',
                  'Title',
                  'Leader',
                  'Members',
                ],
                rows: groupItems.map((p) {
                  final members = membersByPresentationId[p.id] ?? [];
                  final memberText = members.isEmpty
                      ? '—'
                      : members
                          .map((m) {
                            final roll = m.studentRoll != null &&
                                    m.studentRoll!.isNotEmpty
                                ? ' (${m.studentRoll})'
                                : '';
                            return '${m.studentName ?? 'Unknown'}$roll';
                          })
                          .join(', ');
                  return [
                    '${p.groupNo}',
                    '${p.presentationOrder}',
                    p.title,
                    p.leaderDisplay,
                    memberText,
                  ];
                }).toList(),
                columnFlex: const [1, 1, 3, 2, 3],
              ),
              pw.SizedBox(height: 12),
            ]);

            for (final p in groupItems) {
              final members = membersByPresentationId[p.id] ?? [];
              if (members.isEmpty) continue;

              widgets.addAll([
                _mixedText(
                  'Group ${p.groupNo} · Order #${p.presentationOrder} — ${p.title}',
                  fonts,
                  fontSize: 10,
                  bold: true,
                  color: PdfColors.grey800,
                ),
                pw.SizedBox(height: 4),
                _dataTable(
                  fonts: fonts,
                  headers: ['Roll No', 'Member Name'],
                  rows: members
                      .map(
                        (m) => [
                          m.studentRoll ?? '—',
                          m.studentName ?? '—',
                        ],
                      )
                      .toList(),
                  columnFlex: const [1, 3],
                ),
                pw.SizedBox(height: 12),
              ]);
            }
          }

          widgets.add(_footer(fonts, 'SmartClass Presentation Report'));
          return widgets;
        },
      ),
    );

    final filename =
        'presentation_report_${_sanitize(subjectName)}_${_timestamp()}.pdf';
    return _savePdf(doc, filename);
  }

  Future<void> previewPdf(String filePath) async {
    final bytes = await File(filePath).readAsBytes();
    await Printing.layoutPdf(onLayout: (_) async => bytes);
  }

  Future<void> sharePdf(String filePath) async {
    final bytes = await File(filePath).readAsBytes();
    await Printing.sharePdf(
      bytes: bytes,
      filename: path.basename(filePath),
    );
  }

  // ——— PDF building helpers ———

  Future<_PdfFontSet> _loadFonts() async {
    if (_cachedFonts != null) return _cachedFonts!;

    try {
      final latinRegular =
          await rootBundle.load('assets/fonts/NotoSans-Regular.ttf');
      final latinBold = await rootBundle.load('assets/fonts/NotoSans-Bold.ttf');
      final myanmarRegular =
          await rootBundle.load('assets/fonts/NotoSansMyanmar-Regular.ttf');
      final myanmarBold =
          await rootBundle.load('assets/fonts/NotoSansMyanmar-Bold.ttf');

      _cachedFonts = _PdfFontSet(
        regular: pw.Font.ttf(latinRegular),
        bold: pw.Font.ttf(latinBold),
        myanmarRegular: pw.Font.ttf(myanmarRegular),
        myanmarBold: pw.Font.ttf(myanmarBold),
      );
    } catch (_) {
      _cachedFonts = _PdfFontSet(
        regular: await PdfGoogleFonts.notoSansRegular(),
        bold: await PdfGoogleFonts.notoSansBold(),
        myanmarRegular: await PdfGoogleFonts.notoSansMyanmarRegular(),
        myanmarBold: await PdfGoogleFonts.notoSansMyanmarBold(),
      );
    }

    return _cachedFonts!;
  }

  pw.TextStyle _textStyle(
    _PdfFontSet fonts, {
    double? fontSize,
    pw.FontWeight? fontWeight,
    PdfColor? color,
  }) {
    final isBold = fontWeight == pw.FontWeight.bold;
    return pw.TextStyle(
      font: isBold ? fonts.bold : fonts.regular,
      fontSize: fontSize,
      color: color,
    );
  }

  /// Renders strings that may contain both English and Myanmar script.
  pw.Widget _mixedText(
    String text,
    _PdfFontSet fonts, {
    double fontSize = 9,
    bool bold = false,
    PdfColor? color,
  }) {
    if (text.isEmpty) {
      return pw.Text(
        text,
        style: _textStyle(
          fonts,
          fontSize: fontSize,
          fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal,
          color: color,
        ),
      );
    }

    final runs = _splitMixedText(text);
    if (runs.length == 1) {
      final run = runs.first;
      return pw.Text(
        text,
        style: pw.TextStyle(
          font: _fontForScript(fonts, run.isMyanmar, bold),
          fontSize: fontSize,
          color: color,
        ),
      );
    }

    return pw.RichText(
      text: pw.TextSpan(
        children: runs
            .map(
              (run) => pw.TextSpan(
                text: run.text,
                style: pw.TextStyle(
                  font: _fontForScript(fonts, run.isMyanmar, bold),
                  fontSize: fontSize,
                  color: color,
                ),
              ),
            )
            .toList(),
      ),
    );
  }

  pw.Font _fontForScript(_PdfFontSet fonts, bool isMyanmar, bool bold) {
    if (isMyanmar) {
      return bold ? fonts.myanmarBold : fonts.myanmarRegular;
    }
    return bold ? fonts.bold : fonts.regular;
  }

  bool _isMyanmarCodePoint(int codePoint) {
    return (codePoint >= 0x1000 && codePoint <= 0x109F) ||
        (codePoint >= 0xAA60 && codePoint <= 0xAA7F) ||
        (codePoint >= 0xA9E0 && codePoint <= 0xA9FF);
  }

  List<_TextRun> _splitMixedText(String text) {
    final runs = <_TextRun>[];
    final buffer = StringBuffer();
    bool? currentMyanmar;

    for (final codePoint in text.runes) {
      final isMyanmar = _isMyanmarCodePoint(codePoint);
      if (currentMyanmar != null && isMyanmar != currentMyanmar) {
        runs.add(_TextRun(buffer.toString(), isMyanmar: currentMyanmar));
        buffer.clear();
      }
      currentMyanmar = isMyanmar;
      buffer.writeCharCode(codePoint);
    }

    if (buffer.isNotEmpty) {
      runs.add(_TextRun(buffer.toString(), isMyanmar: currentMyanmar ?? false));
    }

    return runs;
  }

  pw.PageTheme _pageTheme(_PdfFontSet fonts) {
    return pw.PageTheme(
      margin: const pw.EdgeInsets.all(32),
      theme: pw.ThemeData.withFont(
        base: fonts.regular,
        bold: fonts.bold,
        fontFallback: fonts.fallback,
      ),
    );
  }

  pw.Widget _reportTitle(String title, _PdfFontSet fonts) {
    return pw.Container(
      width: double.infinity,
      padding: const pw.EdgeInsets.all(16),
      decoration: pw.BoxDecoration(
        color: _primaryColor,
        borderRadius: pw.BorderRadius.circular(8),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text(
            title,
            style: _textStyle(
              fonts,
              fontSize: 22,
              fontWeight: pw.FontWeight.bold,
              color: _headerTextColor,
            ),
          ),
          pw.SizedBox(height: 4),
          pw.Text(
            _formatDateTime(DateTime.now()),
            style: _textStyle(
              fonts,
              fontSize: 10,
              color: PdfColors.white,
            ),
          ),
        ],
      ),
    );
  }

  pw.Widget _sectionHeading(String text, _PdfFontSet fonts) {
    return pw.Text(
      text,
      style: _textStyle(
        fonts,
        fontSize: 14,
        fontWeight: pw.FontWeight.bold,
        color: _primaryColor,
      ),
    );
  }

  pw.Widget _infoGrid(_PdfFontSet fonts, List<_InfoItem> items) {
    return pw.Container(
      padding: const pw.EdgeInsets.all(12),
      decoration: pw.BoxDecoration(
        border: pw.Border.all(color: PdfColors.grey300),
        borderRadius: pw.BorderRadius.circular(8),
      ),
      child: pw.Wrap(
        spacing: 24,
        runSpacing: 12,
        children: items.map((item) {
          return pw.SizedBox(
            width: 220,
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text(
                  item.label,
                  style: _textStyle(
                    fonts,
                    fontSize: 9,
                    color: PdfColors.grey600,
                  ),
                ),
                pw.SizedBox(height: 2),
                _mixedText(
                  item.value,
                  fonts,
                  fontSize: 11,
                  bold: true,
                ),
              ],
            ),
          );
        }).toList(),
      ),
    );
  }

  pw.Widget _dataTable({
    required _PdfFontSet fonts,
    required List<String> headers,
    required List<List<String>> rows,
    List<int>? columnFlex,
  }) {
    if (rows.isEmpty) {
      return pw.Container(
        padding: const pw.EdgeInsets.all(16),
        decoration: pw.BoxDecoration(
          border: pw.Border.all(color: PdfColors.grey300),
          borderRadius: pw.BorderRadius.circular(6),
        ),
        child: pw.Text(
          'No records available.',
          style: _textStyle(fonts, fontSize: 10, color: PdfColors.grey600),
        ),
      );
    }

    final flex = columnFlex ??
        List<int>.filled(headers.length, 1, growable: false);

    pw.Widget cell(String text, {bool isHeader = false}) {
      final content = isHeader
          ? pw.Text(
              text,
              style: _textStyle(
                fonts,
                fontSize: 10,
                fontWeight: pw.FontWeight.bold,
                color: _headerTextColor,
              ),
            )
          : _mixedText(
              text,
              fonts,
              fontSize: 9,
              color: PdfColors.black,
            );

      return pw.Padding(
        padding: const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        child: content,
      );
    }

    return pw.Table(
      border: pw.TableBorder.all(color: PdfColors.grey300, width: 0.5),
      columnWidths: {
        for (var i = 0; i < flex.length; i++)
          i: pw.FlexColumnWidth(flex[i].toDouble()),
      },
      children: [
        pw.TableRow(
          decoration: const pw.BoxDecoration(color: _primaryColor),
          children: headers.map((h) => cell(h, isHeader: true)).toList(),
        ),
        ...rows.asMap().entries.map((entry) {
          final index = entry.key;
          final row = entry.value;
          return pw.TableRow(
            decoration: pw.BoxDecoration(
              color: index.isEven ? PdfColors.white : _accentLight,
            ),
            children: row.map((c) => cell(c)).toList(),
          );
        }),
      ],
    );
  }

  pw.Widget _footer(_PdfFontSet fonts, String label) {
    return pw.Container(
      alignment: pw.Alignment.centerRight,
      child: pw.Text(
        '$label · Generated ${_formatDateTime(DateTime.now())}',
        style: _textStyle(fonts, fontSize: 8, color: PdfColors.grey500),
      ),
    );
  }

  String _formatEventCellValue(ColumnType type, String value) {
    if (value.isEmpty) return '—';
    switch (type) {
      case ColumnType.checkbox:
        return value == '1' || value.toLowerCase() == 'true' ? 'Yes' : 'No';
      case ColumnType.currency:
        return 'MMK $value';
      case ColumnType.number:
      case ColumnType.date:
      case ColumnType.text:
        return value;
    }
  }

  String _formatDateTime(DateTime dt) {
    return '${dt.day.toString().padLeft(2, '0')}/'
        '${dt.month.toString().padLeft(2, '0')}/'
        '${dt.year} '
        '${dt.hour.toString().padLeft(2, '0')}:'
        '${dt.minute.toString().padLeft(2, '0')}';
  }

  String _sanitize(String input) {
    final cleaned = input
        .replaceAll(RegExp(r'[<>:"/\\|?*]'), '')
        .replaceAll(RegExp(r'\s+'), '_')
        .trim();
    if (cleaned.isEmpty) return 'report';
    return cleaned.length > 40 ? cleaned.substring(0, 40) : cleaned;
  }

  String _timestamp() {
    final now = DateTime.now();
    return '${now.year}${now.month.toString().padLeft(2, '0')}'
        '${now.day.toString().padLeft(2, '0')}_'
        '${now.hour.toString().padLeft(2, '0')}'
        '${now.minute.toString().padLeft(2, '0')}'
        '${now.second.toString().padLeft(2, '0')}';
  }

  Future<bool> _requestStoragePermission() async {
    if (Platform.isAndroid) {
      final status = await Permission.manageExternalStorage.request();
      if (status.isGranted) return true;

      final storageStatus = await Permission.storage.request();
      if (storageStatus.isGranted) return true;

      if (status.isPermanentlyDenied || storageStatus.isPermanentlyDenied) {
        await openAppSettings();
      }
      return false;
    }
    return true;
  }

  Future<Directory> _getReportsDirectory() async {
    final directory = await getDownloadsDirectory();
    if (directory == null) {
      throw Exception('Could not access downloads directory');
    }

    final reportsDir =
        Directory(path.join(directory.path, 'SmartClass_Reports'));
    if (!await reportsDir.exists()) {
      await reportsDir.create(recursive: true);
    }
    return reportsDir;
  }

  Future<String> _savePdf(pw.Document doc, String filename) async {
    if (!await _requestStoragePermission()) {
      throw Exception('Storage permission denied');
    }

    final reportsDir = await _getReportsDirectory();
    final filePath = path.join(reportsDir.path, filename);
    final bytes = await doc.save();
    await File(filePath).writeAsBytes(bytes);

    if (!await File(filePath).exists()) {
      throw Exception('PDF file was not created successfully');
    }

    return filePath;
  }
}

class _TextRun {
  final String text;
  final bool isMyanmar;

  const _TextRun(this.text, {required this.isMyanmar});
}

class _InfoItem {
  final String label;
  final String value;

  const _InfoItem(this.label, this.value);
}

class _PdfFontSet {
  final pw.Font regular;
  final pw.Font bold;
  final pw.Font myanmarRegular;
  final pw.Font myanmarBold;

  const _PdfFontSet({
    required this.regular,
    required this.bold,
    required this.myanmarRegular,
    required this.myanmarBold,
  });

  /// English/Latin first; Myanmar when primary lacks a glyph.
  List<pw.Font> get fallback => [myanmarRegular, myanmarBold];

  /// Bold English first; Myanmar bold/regular for Burmese script.
  List<pw.Font> get boldFallback => [myanmarBold, myanmarRegular];
}
