import 'dart:io';
import 'package:syncfusion_flutter_pdf/pdf.dart';

void main() async {
  final file = File(r'c:\Users\hugui\OneDrive\Escritorio\Claude_Code\Extracto de cuenta.pdf');
  final bytes = await file.readAsBytes();
  final document = PdfDocument(inputBytes: bytes);
  String text = PdfTextExtractor(document).extractText();
  document.dispose();
  
  print('--- PDF TEXT EXTRACTION START ---');
  print(text);
  print('--- PDF TEXT EXTRACTION END ---');
}
