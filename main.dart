
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:image/image.dart' as img;
import 'package:path_provider/path_provider.dart';
import 'package:pdf_text/pdf_text.dart';
import 'package:open_file/open_file.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:pdf/pdf.dart';

void main() {
  runApp(const MyWritingApp());
}

class MyWritingApp extends StatelessWidget {
  const MyWritingApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'My Writing App',
      theme: ThemeData(
        primarySwatch: Colors.blue,
        scaffoldBackgroundColor: Colors.white,
        appBarTheme: const AppBarTheme(
          backgroundColor: Colors.blue,
          foregroundColor: Colors.white,
        ),
      ),
      home: const HomePage(),
      debugShowCheckedModeBanner: false,
    );
  }
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  String? handwritingPath;
  String? pdfPath;
  bool isGenerating = false;
  String status = '';
  List<File> outputPngFiles = [];
  File? outputPdfFile;

  static const String charset =
      "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789,.!?;:()[]{}-+*/= '\"";

  Future<void> pickHandwritingImage() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.image,
    );
    if (result != null && result.files.single.path != null) {
      setState(() {
        handwritingPath = result.files.single.path!;
      });
    }
  }

  Future<void> pickPdfFile() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['pdf'],
    );
    if (result != null && result.files.single.path != null) {
      setState(() {
        pdfPath = result.files.single.path!;
      });
    }
  }

  Future<String> extractTextFromPdf(String path) async {
    final doc = await PDFDoc.fromFile(File(path));
    return await doc.text;
  }

  Future<void> generateHandwrittenAssignment() async {
    if (handwritingPath == null || pdfPath == null) {
      setState(() {
        status = 'Please select handwriting image and PDF first.';
      });
      return;
    }

    setState(() {
      isGenerating = true;
      status = 'Reading PDF and generating...';
      outputPngFiles.clear();
      outputPdfFile = null;
    });

    try {
      final text = await extractTextFromPdf(pdfPath!);

      final Directory appDir = await getApplicationDocumentsDirectory();
      final outputDir = Directory('${appDir.path}/my_writing_output');
      if (!outputDir.existsSync()) {
        outputDir.createSync(recursive: true);
      }

      final result = await _renderHandwritten(
        handwritingImagePath: handwritingPath!,
        text: text,
        outputDir: outputDir,
      );

      setState(() {
        outputPngFiles = result.pngFiles;
        outputPdfFile = result.pdfFile;
        status =
            'Generation complete! ${outputPngFiles.length} page(s) created.\nPDF: ${outputPdfFile?.path.split('/').last}';
      });
    } catch (e) {
      setState(() {
        status = 'Error: $e';
      });
    } finally {
      setState(() {
        isGenerating = false;
      });
    }
  }

  Future<void> openFile(File file) async {
    await OpenFile.open(file.path);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text('My Writing App'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            Card(
              elevation: 2,
              child: Padding(
                padding: const EdgeInsets.all(12.0),
                child: Column(
                  children: [
                    ListTile(
                      title: const Text('Handwriting sample image'),
                      subtitle: Text(
                        handwritingPath ?? 'No file selected',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      trailing: ElevatedButton(
                        onPressed: isGenerating ? null : pickHandwritingImage,
                        child: const Text('Select'),
                      ),
                    ),
                    const SizedBox(height: 8),
                    ListTile(
                      title: const Text('Assignment PDF'),
                      subtitle: Text(
                        pdfPath ?? 'No file selected',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      trailing: ElevatedButton(
                        onPressed: isGenerating ? null : pickPdfFile,
                        child: const Text('Select'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed: isGenerating ? null : generateHandwrittenAssignment,
              icon: const Icon(Icons.draw),
              label: Text(isGenerating ? 'Generating...' : 'Generate Assignment'),
              style: ElevatedButton.styleFrom(
                minimumSize: const Size.fromHeight(48),
              ),
            ),
            const SizedBox(height: 16),
            Expanded(
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Status:',
                      style: theme.textTheme.titleMedium,
                    ),
                    const SizedBox(height: 4),
                    Text(status),
                    const SizedBox(height: 16),
                    if (outputPngFiles.isNotEmpty) ...[
                      Text(
                        'Output PNG pages:',
                        style: theme.textTheme.titleMedium,
                      ),
                      const SizedBox(height: 8),
                      for (final f in outputPngFiles)
                        ListTile(
                          leading: const Icon(Icons.image),
                          title: Text(
                            f.path.split('/').last,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          onTap: () => openFile(f),
                        ),
                    ],
                    if (outputPdfFile != null) ...[
                      const SizedBox(height: 16),
                      Text(
                        'Output PDF:',
                        style: theme.textTheme.titleMedium,
                      ),
                      ListTile(
                        leading: const Icon(Icons.picture_as_pdf),
                        title: Text(
                          outputPdfFile!.path.split('/').last,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        onTap: () => openFile(outputPdfFile!),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<_RenderResult> _renderHandwritten({
    required String handwritingImagePath,
    required String text,
    required Directory outputDir,
    int cols = 16,
  }) async {
    final bytes = await File(handwritingImagePath).readAsBytes();
    img.Image? base = img.decodeImage(bytes);
    if (base == null) {
      throw Exception('Unable to decode handwriting image.');
    }

    final int charCount = charset.length;
    final int rows = (charCount + cols - 1) ~/ cols;
    final int glyphWidth = base.width ~/ cols;
    final int glyphHeight = base.height ~/ rows;

    final Map<String, img.Image> glyphs = {};
    for (int index = 0; index < charCount; index++) {
      final ch = charset[index];
      final row = index ~/ cols;
      final col = index % cols;

      final int left = col * glyphWidth;
      final int top = row * glyphHeight;
      final sub = img.copyCrop(base, left, top, glyphWidth, glyphHeight);
      glyphs[ch] = sub;
    }

    glyphs[' '] =
        img.Image(width: glyphWidth, height: glyphHeight)..fill(0xFFFFFFFF);

    const int pageWidth = 1240;
    const int pageHeight = 1754;
    const int margin = 60;
    const int lineSpacing = 10;

    List<img.Image> pages = [];
    img.Image currentPage =
        img.Image(width: pageWidth, height: pageHeight)..fill(0xFFFFFFFF);

    int x = margin;
    int y = margin;

    void newPage() {
      pages.add(currentPage);
      currentPage =
          img.Image(width: pageWidth, height: pageHeight)..fill(0xFFFFFFFF);
      x = margin;
      y = margin;
    }

    for (int i = 0; i < text.length; i++) {
      final ch = text[i];

      if (ch == '\n') {
        x = margin;
        y += glyphHeight + lineSpacing;
        if (y + glyphHeight > pageHeight - margin) {
          newPage();
        }
        continue;
      }

      final glyph = glyphs[ch] ?? glyphs[' '];

      if (x + glyphWidth > pageWidth - margin) {
        x = margin;
        y += glyphHeight + lineSpacing;
      }

      if (y + glyphHeight > pageHeight - margin) {
        newPage();
      }

      img.copyInto(currentPage, glyph, dstX: x, dstY: y);
      x += glyphWidth;
    }

    pages.add(currentPage);

    List<File> pngFiles = [];
    for (int i = 0; i < pages.length; i++) {
      final pngBytes = Uint8List.fromList(img.encodePng(pages[i]));
      final file = File('${outputDir.path}/page_${i + 1}.png');
      await file.writeAsBytes(pngBytes);
      pngFiles.add(file);
    }

    final pdfDoc = pw.Document();
    for (final pg in pages) {
      final pgBytes = Uint8List.fromList(img.encodePng(pg));
      final pwImage = pw.MemoryImage(pgBytes);
      pdfDoc.addPage(
        pw.Page(
          pageFormat: PdfPageFormat.a4,
          build: (context) => pw.Center(child: pw.Image(pwImage)),
        ),
      );
    }
    final pdfFile = File('${outputDir.path}/handwritten_assignment.pdf');
    await pdfFile.writeAsBytes(await pdfDoc.save());

    return _RenderResult(pngFiles: pngFiles, pdfFile: pdfFile);
  }
}

class _RenderResult {
  final List<File> pngFiles;
  final File pdfFile;

  _RenderResult({
    required this.pngFiles,
    required this.pdfFile,
  });
}
