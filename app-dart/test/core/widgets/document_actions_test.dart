import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/core/device/device_providers.dart';
import 'package:seniat/core/device/file_share_service.dart';
import 'package:seniat/core/documents/document_pdf.dart';
import 'package:seniat/core/theme/app_theme.dart';
import 'package:seniat/core/widgets/document_actions.dart';

const _doc = DocumentPdf(
  title: 'Requerimiento',
  fileName: 'requerimiento-rif',
  rows: [('Estado', 'Disponible')],
);

class _Share implements FileShareService {
  final files = <({Uint8List bytes, String fileName, String mimeType})>[];
  final texts = <({String title, String text})>[];

  @override
  Future<void> share({
    required Uint8List bytes,
    required String fileName,
    required String mimeType,
    required Rect origin,
  }) async {
    files.add((bytes: bytes, fileName: fileName, mimeType: mimeType));
  }

  @override
  Future<void> shareText({
    required String title,
    required String text,
    Rect? origin,
  }) async {
    texts.add((title: title, text: text));
  }
}

Future<_Share> _pump(
  WidgetTester tester,
  Widget child, {
  List<DocumentPdf>? built,
}) async {
  final share = _Share();
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        fileShareServiceProvider.overrideWithValue(share),
        documentPdfBuilderProvider.overrideWithValue((doc) async {
          built?.add(doc);
          return Uint8List.fromList([1, 2, 3]);
        }),
      ],
      child: MaterialApp(
        theme: AppTheme.light,
        home: Scaffold(body: Center(child: child)),
      ),
    ),
  );
  return share;
}

void main() {
  testWidgets('descargar muestra Preparando N % y luego Descargado 2,5 s', (
    tester,
  ) async {
    await _pump(tester, const DownloadButton(doc: _doc));

    await tester.tap(find.text('Descargar'));
    await tester.pump();
    expect(find.text('Preparando 0 %'), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 160));
    expect(find.text('Preparando 20 %'), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 800));
    await tester.pump();
    expect(find.text('Descargado'), findsOneWidget);

    await tester.pump(const Duration(milliseconds: 2400));
    expect(find.text('Descargado'), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.text('Descargar'), findsOneWidget);
  });

  testWidgets('descargar le pasa el pdf a la hoja como nombre.pdf', (
    tester,
  ) async {
    final built = <DocumentPdf>[];
    final share = await _pump(
      tester,
      const DownloadButton(doc: _doc),
      built: built,
    );

    await tester.tap(find.text('Descargar'));
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 3));

    expect(built, [_doc]);
    expect(share.files.single.fileName, 'requerimiento-rif.pdf');
    expect(share.files.single.mimeType, 'application/pdf');
  });

  testWidgets('un segundo toque mientras prepara no descarga dos veces', (
    tester,
  ) async {
    final share = await _pump(tester, const DownloadLink(doc: _doc));

    await tester.tap(find.text('Descargar'));
    await tester.pump(const Duration(milliseconds: 200));
    await tester.tap(find.text('20 %'));
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 3));

    expect(share.files, hasLength(1));
  });

  testWidgets('una descarga deshabilitada no hace nada', (tester) async {
    final share = await _pump(
      tester,
      const DownloadButton(doc: _doc, enabled: false),
    );

    await tester.tap(find.text('Descargar'));
    await tester.pump(const Duration(seconds: 2));

    expect(share.files, isEmpty);
    expect(find.text('Descargar'), findsOneWidget);
  });

  testWidgets('el enlace usa su propio rotulo', (tester) async {
    await _pump(tester, const DownloadLink(doc: _doc, label: 'Exportar'));
    expect(find.text('Exportar'), findsOneWidget);
  });

  testWidgets('compartir abre la hoja del sistema con el texto', (
    tester,
  ) async {
    final share = await _pump(
      tester,
      const Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ShareButton(title: 'Mi cartelera', text: '80 % de cumplimiento'),
          ShareLink(title: 'Otra', text: 'Texto', label: 'Enviar'),
        ],
      ),
    );

    await tester.tap(find.text('Compartir'));
    await tester.pump();
    await tester.tap(find.text('Enviar'));
    await tester.pump();

    expect(share.texts, [
      (title: 'Mi cartelera', text: '80 % de cumplimiento'),
      (title: 'Otra', text: 'Texto'),
    ]);
  });
}
