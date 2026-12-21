// Предпросмотр перед печатью: лист показывают на экране таким, каким он
// выйдет из принтера.
//
// Без него печать — это лотерея на бумаге: кассир узнаёт, что ведомость
// вышла без остатков или на двух листах, только забрав её из лотка. Бумагу
// и время тратят по-настоящему, поэтому смотрят до, а не после (Расул,
// 21 дек 2026).

import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:printing/printing.dart';

import '../utils/colors.dart';
import '../utils/style.dart';
import '../utils/tokens.dart';

/// Показывает лист и отдаёт его на печать.
///
/// [build] зовут заново при каждой перерисовке предпросмотра — в том числе
/// когда переключили галочку в [options]. Поэтому это функция, а не готовые
/// байты: иначе переключатель менял бы подпись, но не сам лист.
class PaperPreviewScreen extends StatelessWidget {
  const PaperPreviewScreen({
    super.key,
    required this.title,
    required this.document,
    this.options,
    this.fileName,
  });

  final String title;
  final Future<Uint8List> Function() document;

  /// Переключатели над листом: «печатать остатки» и подобные. Лежат здесь,
  /// а не на экране склада, потому что относятся к бумаге, а не к работе:
  /// на складе от них ничего не меняется.
  final Widget? options;

  final String? fileName;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.backgroundSecondary,
      appBar: AppBar(
        backgroundColor: AppColors.white,
        surfaceTintColor: AppColors.white,
        title: Text(title, style: AppStyle.h4Semibold),
        leading: IconButton(
          icon: const Icon(Icons.close),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: Column(
        children: [
          if (options != null)
            Container(
              width: double.infinity,
              color: AppColors.white,
              padding: const EdgeInsets.fromLTRB(
                AppSpace.s4,
                AppSpace.s2,
                AppSpace.s4,
                AppSpace.s2,
              ),
              child: options,
            ),
          Expanded(
            child: PdfPreview(
              build: (_) => document(),
              pdfFileName: fileName,
              // Лист уже свёрстан под A4: менять формат и поворот здесь
              // значит обещать то, чего документ не умеет.
              canChangePageFormat: false,
              canChangeOrientation: false,
              canDebug: false,
              // Касса стоит у принтера, и печатают с неё же. «Поделиться»
              // на Windows открывает чужое окно и уводит кассира из кассы.
              allowSharing: false,
              useActions: true,
              loadingWidget: const Center(
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Открывает предпросмотр поверх текущего экрана.
Future<void> showPaperPreview(
  BuildContext context, {
  required String title,
  required Future<Uint8List> Function() document,
  Widget? options,
  String? fileName,
}) {
  return Navigator.of(context).push(
    MaterialPageRoute(
      fullscreenDialog: true,
      builder: (_) => PaperPreviewScreen(
        title: title,
        document: document,
        options: options,
        fileName: fileName,
      ),
    ),
  );
}
