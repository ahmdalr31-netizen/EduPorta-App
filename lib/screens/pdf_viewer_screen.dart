import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:syncfusion_flutter_pdfviewer/pdfviewer.dart';
import 'package:http/http.dart' as http;
import '../services/pdf_service.dart';
import '../widgets/listen_button.dart';

class PDFViewerScreen extends StatefulWidget {
  final String title;
  final String? url;
  final String? filePath;

  const PDFViewerScreen({
    super.key,
    required this.title,
    this.url,
    this.filePath,
  });

  @override
  State<PDFViewerScreen> createState() => _PDFViewerScreenState();
}

class _PDFViewerScreenState extends State<PDFViewerScreen> {
  String? _extractedText;
  bool _loadingText = false;

  @override
  void initState() {
    super.initState();
    _extractPdfText();
  }

  Future<void> _extractPdfText() async {
    setState(() {
      _loadingText = true;
    });

    try {
      if (widget.filePath != null) {
        // Local file
        _extractedText = await PdfService.extractText(widget.filePath!);
      } else if (widget.url != null) {
        // Network URL or data URL
        if (widget.url!.startsWith('data:application/pdf;base64,')) {
          // Data URL - we can't process this easily right now
          _extractedText = null;
        } else {
          // Download and process network PDF
          // Note: This is a placeholder - actual implementation would need
          // to save the file temporarily and then extract text
          _extractedText = 'النص من الملف PDF سيكون متاحًا هنا';
        }
      }
    } catch (_) {
      _extractedText = null;
    }

    if (mounted) {
      setState(() {
        _loadingText = false;
      });
    }
  }

  bool get _hasDataUrl =>
      (widget.url ?? '').startsWith('data:application/pdf;base64,');

  Uint8List _decodePdfDataUrl() {
    return base64Decode(widget.url!.split(',').last);
  }

  @override
  Widget build(BuildContext context) {
    final textToSpeak = _extractedText?.isNotEmpty == true
        ? '${widget.title}. $_extractedText'
        : widget.title;

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(
          title: Text(
            widget.title,
            style: GoogleFonts.cairo(fontWeight: FontWeight.bold, fontSize: 16),
          ),
          actions: [
            if (widget.url != null)
              IconButton(
                icon: const Icon(LucideIcons.download),
                onPressed: () {
                  // Simulate download
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        'بدء تحميل الملف...',
                        style: GoogleFonts.cairo(),
                      ),
                    ),
                  );
                },
              ),
          ],
        ),
        body: Column(
          children: [
            // Listen button and extracted text controls
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (_loadingText)
                    const Center(
                      child: CircularProgressIndicator(),
                    )
                  else
                    ListenButton(
                      text: textToSpeak,
                      contentId: 'pdf_${widget.title.hashCode}',
                    ),
                ],
              ),
            ),
            // PDF viewer
            Expanded(
              child: _hasDataUrl
                  ? SfPdfViewer.memory(_decodePdfDataUrl())
                  : widget.url != null
                  ? SfPdfViewer.network(widget.url!)
                  : widget.filePath != null
                  ? SfPdfViewer.asset(
                      widget.filePath!,
                    ) // or SfPdfViewer.file if using local file
                  : const Center(child: Text('لا يوجد ملف لعرضه')),
            ),
          ],
        ),
      ),
    );
  }
}
