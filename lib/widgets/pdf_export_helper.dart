import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';

import '../services/pdf_export_service.dart';

/// Runs a PDF export with loading UI and success/error feedback.
Future<void> runPdfExport(
  BuildContext context,
  Future<String> Function() exportFn, {
  String successPrefix = 'PDF saved to',
  bool offerShare = true,
}) async {
  if (!context.mounted) return;

  showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (_) => const Center(
      child: Card(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircularProgressIndicator(color: Color(0xFF6A5AE0)),
              SizedBox(height: 16),
              Text('Generating PDF…'),
            ],
          ),
        ),
      ),
    ),
  );

  try {
    final filePath = await exportFn();
    if (!context.mounted) return;
    Navigator.pop(context);

    final dirPath = await PdfExportService().getReportsDirectoryPath();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('$successPrefix\n$dirPath'),
        backgroundColor: Colors.green,
        duration: const Duration(seconds: 5),
        action: offerShare
            ? SnackBarAction(
                label: 'Share',
                textColor: Colors.white,
                onPressed: () {
                  Share.shareXFiles([XFile(filePath)], text: 'SmartClass Report');
                },
              )
            : null,
      ),
    );
  } catch (e) {
    if (!context.mounted) return;
    Navigator.pop(context);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Export failed: $e'),
        backgroundColor: Colors.red,
      ),
    );
  }
}

/// Subject-type picker dialog for presentation PDF export.
Future<int?> showSubjectTypePicker(
  BuildContext context,
  List<Map<String, dynamic>> types,
) async {
  if (types.isEmpty) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Create presentation types first'),
        backgroundColor: Colors.orange,
      ),
    );
    return null;
  }

  return showDialog<int>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('Export Presentation Report'),
      content: SizedBox(
        width: double.maxFinite,
        child: ListView.separated(
          shrinkWrap: true,
          itemCount: types.length,
          separatorBuilder: (_, __) => const Divider(height: 1),
          itemBuilder: (_, index) {
            final type = types[index];
            return ListTile(
              leading: const Icon(Icons.book_outlined, color: Color(0xFF6A5AE0)),
              title: Text(type['name']?.toString() ?? 'Subject'),
              subtitle: type['description']?.toString().isNotEmpty == true
                  ? Text(type['description'].toString())
                  : null,
              onTap: () => Navigator.pop(ctx, type['id'] as int),
            );
          },
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx),
          child: const Text('Cancel'),
        ),
      ],
    ),
  );
}
