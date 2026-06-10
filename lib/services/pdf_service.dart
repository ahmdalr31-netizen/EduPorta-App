import 'dart:io';
import 'package:syncfusion_flutter_pdf/pdf.dart';

enum PdfAccessibilityStatus {
  accessible,
  partiallyAccessible,
  notAccessible,
}

class PdfService {
  static Future<String?> extractText(String filePath) async {
    try {
      final file = File(filePath);
      if (!await file.exists()) return null;

      final PdfDocument document = PdfDocument(inputBytes: file.readAsBytesSync());
      String text = PdfTextExtractor(document).extractText();
      document.dispose();
      return text.trim();
    } catch (e) {
      return null;
    }
  }

  static Future<PdfAccessibilityStatus> checkAccessibility(String filePath) async {
    final text = await extractText(filePath);
    if (text == null || text.isEmpty) {
      return PdfAccessibilityStatus.notAccessible;
    }
    return PdfAccessibilityStatus.accessible;
  }
}
