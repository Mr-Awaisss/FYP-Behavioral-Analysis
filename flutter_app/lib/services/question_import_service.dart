import 'dart:convert';
import 'dart:typed_data';
import 'package:excel/excel.dart';
import '../models/question_model.dart';

class ImportRowError {
  final int rowNumber;
  final String rawPreview;
  final List<String> errors;

  const ImportRowError({
    required this.rowNumber,
    required this.rawPreview,
    required this.errors,
  });
}

class ImportPreviewResult {
  final int totalRows;
  final List<QuestionModel> validQuestions;
  final List<ImportRowError> invalidRows;
  final int duplicateCount;
  final List<String> fileLevelErrors;

  const ImportPreviewResult({
    required this.totalRows,
    required this.validQuestions,
    required this.invalidRows,
    required this.duplicateCount,
    required this.fileLevelErrors,
  });

  bool get canImport =>
      fileLevelErrors.isEmpty && invalidRows.isEmpty && validQuestions.isNotEmpty;
}

/// Parses and validates CSV, Excel (.xlsx), and JSON question banks.
class QuestionImportService {
  static const List<String> requiredColumns = [
    'question_id',
    'question_text',
    'test_category',
    'difficulty',
  ];

  static const List<String> templateColumns = [
    'question_id',
    'question_text',
    'test_category',
    'difficulty',
    'question_type',
    'order',
    'estimated_time',
    'is_active',
  ];

  String generateCsvTemplate() {
    return [
      templateColumns.join(','),
      '101,"Describe a situation where you felt confident under time pressure.",confidence,Easy,open_ended,1,60,true',
      '102,"How do you prioritize tasks when multiple deadlines overlap?",confidence,Medium,scenario,2,90,true',
    ].join('\n');
  }

  ImportPreviewResult parseAndValidate({
    required Uint8List bytes,
    required String extension,
    required String targetTestId,
    Set<String> existingQuestionIds = const {},
  }) {
    final ext = extension.toLowerCase().replaceAll('.', '');
    try {
      if (ext == 'csv') {
        return _validateRows(
          rows: _parseCsv(utf8.decode(bytes, allowMalformed: true)),
          targetTestId: targetTestId,
          existingQuestionIds: existingQuestionIds,
        );
      } else if (ext == 'xlsx') {
        return _validateRows(
          rows: _parseXlsx(bytes),
          targetTestId: targetTestId,
          existingQuestionIds: existingQuestionIds,
        );
      } else if (ext == 'json') {
        return _validateJson(
          rawJson: utf8.decode(bytes, allowMalformed: true),
          targetTestId: targetTestId,
          existingQuestionIds: existingQuestionIds,
        );
      }
      return ImportPreviewResult(
        totalRows: 0,
        validQuestions: const [],
        invalidRows: const [],
        duplicateCount: 0,
        fileLevelErrors: ['Unsupported file format ".$ext". Use CSV, XLSX, or JSON.'],
      );
    } catch (e) {
      return ImportPreviewResult(
        totalRows: 0,
        validQuestions: const [],
        invalidRows: const [],
        duplicateCount: 0,
        fileLevelErrors: ['Failed to parse file: $e'],
      );
    }
  }

  List<List<String>> _parseCsv(String content) {
    final lines = <List<String>>[];
    final currentRow = <String>[];
    final currentField = StringBuffer();
    bool inQuotes = false;

    for (int i = 0; i < content.length; i++) {
      final ch = content[i];
      if (inQuotes) {
        if (ch == '"') {
          if (i + 1 < content.length && content[i + 1] == '"') {
            currentField.write('"');
            i++;
          } else {
            inQuotes = false;
          }
        } else {
          currentField.write(ch);
        }
      } else {
        if (ch == '"') {
          inQuotes = true;
        } else if (ch == ',') {
          currentRow.add(currentField.toString().trim());
          currentField.clear();
        } else if (ch == '\r') {
          continue;
        } else if (ch == '\n') {
          currentRow.add(currentField.toString().trim());
          currentField.clear();
          if (currentRow.any((cell) => cell.isNotEmpty)) {
            lines.add(List<String>.from(currentRow));
          }
          currentRow.clear();
        } else {
          currentField.write(ch);
        }
      }
    }
    if (currentField.isNotEmpty || currentRow.isNotEmpty) {
      currentRow.add(currentField.toString().trim());
      if (currentRow.any((cell) => cell.isNotEmpty)) {
        lines.add(List<String>.from(currentRow));
      }
    }
    return lines;
  }

  List<List<String>> _parseXlsx(Uint8List bytes) {
    final excel = Excel.decodeBytes(bytes);
    if (excel.tables.isEmpty) return [];
    final sheet = excel.tables.values.first;
    final rows = <List<String>>[];
    for (final row in sheet.rows) {
      final values = row.map((cell) => cell?.value?.toString().trim() ?? '').toList();
      if (values.any((v) => v.isNotEmpty)) {
        rows.add(values);
      }
    }
    return rows;
  }

  ImportPreviewResult _validateJson({
    required String rawJson,
    required String targetTestId,
    required Set<String> existingQuestionIds,
  }) {
    final decoded = jsonDecode(rawJson);
    if (decoded is! List) {
      return const ImportPreviewResult(
        totalRows: 0,
        validQuestions: [],
        invalidRows: [],
        duplicateCount: 0,
        fileLevelErrors: ['JSON root must be an array of question objects.'],
      );
    }
    final mappedRows = <Map<String, String>>[];
    for (final item in decoded) {
      if (item is Map) {
        mappedRows.add(
          item.map((k, v) => MapEntry(k.toString().trim().toLowerCase(), v?.toString().trim() ?? '')),
        );
      } else {
        mappedRows.add({});
      }
    }
    return _validateMappedRows(
      mappedRows: mappedRows,
      targetTestId: targetTestId,
      existingQuestionIds: existingQuestionIds,
      hasHeaderCheck: true,
    );
  }

  ImportPreviewResult _validateRows({
    required List<List<String>> rows,
    required String targetTestId,
    required Set<String> existingQuestionIds,
  }) {
    if (rows.isEmpty) {
      return const ImportPreviewResult(
        totalRows: 0,
        validQuestions: [],
        invalidRows: [],
        duplicateCount: 0,
        fileLevelErrors: ['File is empty.'],
      );
    }
    final headers = rows.first.map((h) => h.trim().toLowerCase().replaceAll('\ufeff', '')).toList();
    final missingCols = requiredColumns.where((c) => !headers.contains(c)).toList();
    if (missingCols.isNotEmpty) {
      return ImportPreviewResult(
        totalRows: rows.length - 1,
        validQuestions: const [],
        invalidRows: const [],
        duplicateCount: 0,
        fileLevelErrors: ['Missing required columns: ${missingCols.join(', ')}'],
      );
    }

    final mappedRows = <Map<String, String>>[];
    for (int r = 1; r < rows.length; r++) {
      final map = <String, String>{};
      for (int c = 0; c < headers.length; c++) {
        map[headers[c]] = c < rows[r].length ? rows[r][c] : '';
      }
      mappedRows.add(map);
    }

    return _validateMappedRows(
      mappedRows: mappedRows,
      targetTestId: targetTestId,
      existingQuestionIds: existingQuestionIds,
      hasHeaderCheck: false,
    );
  }

  ImportPreviewResult _validateMappedRows({
    required List<Map<String, String>> mappedRows,
    required String targetTestId,
    required Set<String> existingQuestionIds,
    required bool hasHeaderCheck,
  }) {
    final valid = <QuestionModel>[];
    final invalid = <ImportRowError>[];
    final seenIds = <String>{};
    int duplicateCount = 0;

    for (int idx = 0; idx < mappedRows.length; idx++) {
      final row = mappedRows[idx];
      final rowNum = idx + (hasHeaderCheck ? 1 : 2);
      final errors = <String>[];

      if (hasHeaderCheck) {
        final missing = requiredColumns.where((c) => !row.containsKey(c)).toList();
        if (missing.isNotEmpty) {
          errors.add('Missing required keys: ${missing.join(', ')}');
        }
      }

      final qId = (row['question_id'] ?? '').trim();
      if (qId.isEmpty) {
        errors.add('question_id cannot be empty.');
      } else if (seenIds.contains(qId)) {
        duplicateCount++;
        errors.add('Duplicate question_id "$qId" within uploaded file.');
      } else if (existingQuestionIds.contains(qId)) {
        duplicateCount++;
        errors.add('question_id "$qId" already exists in this test bank.');
      } else {
        seenIds.add(qId);
      }

      final text = (row['question_text'] ?? '').trim();
      if (text.isEmpty) {
        errors.add('question_text cannot be empty.');
      }

      final category = (row['test_category'] ?? '').trim();
      if (category.isEmpty) {
        errors.add('test_category cannot be empty.');
      }

      final diffParsed = _parseDifficulty(row['difficulty'] ?? '');
      if (diffParsed == null) {
        errors.add('Invalid difficulty "${row['difficulty'] ?? ''}" (expected Easy/1, Medium/2, or Hard/3).');
      }

      final orderRaw = (row['order'] ?? '').trim();
      final order = orderRaw.isEmpty ? idx + 1 : int.tryParse(orderRaw);
      if (order == null || order < 0) {
        errors.add('Invalid order "$orderRaw" (must be non-negative integer).');
      }

      final estRaw = (row['estimated_time'] ?? '').trim();
      final estTime = estRaw.isEmpty ? 60 : int.tryParse(estRaw);
      if (estTime == null || estTime <= 0) {
        errors.add('Invalid estimated_time "$estRaw" (must be positive integer seconds).');
      }

      final activeRaw = (row['is_active'] ?? '').trim().toLowerCase();
      final isActive = _parseBool(activeRaw);
      if (isActive == null) {
        errors.add('Invalid is_active "$activeRaw" (expected true/false or 1/0).');
      }

      if (errors.isNotEmpty) {
        invalid.add(ImportRowError(
          rowNumber: rowNum,
          rawPreview: text.isNotEmpty ? text : 'question_id=$qId',
          errors: errors,
        ));
      } else {
        final qType = (row['question_type'] ?? '').trim();
        valid.add(QuestionModel(
          docId: '${targetTestId}_q${QuestionModel.sanitizeId(qId)}',
          testId: targetTestId,
          questionId: qId,
          category: category.toLowerCase(),
          difficulty: diffParsed!,
          isBaseline: category.toLowerCase() == 'baseline',
          promptText: text,
          questionType: qType.isEmpty ? 'open_ended' : qType,
          displayOrder: order!,
          estimatedTimeSeconds: estTime!,
          isActive: isActive!,
        ));
      }
    }

    return ImportPreviewResult(
      totalRows: mappedRows.length,
      validQuestions: valid,
      invalidRows: invalid,
      duplicateCount: duplicateCount,
      fileLevelErrors: const [],
    );
  }

  int? _parseDifficulty(String raw) {
    final norm = raw.trim().toLowerCase();
    if (norm == '1' || norm == 'easy') return 1;
    if (norm == '2' || norm == 'medium') return 2;
    if (norm == '3' || norm == 'hard') return 3;
    return null;
  }

  bool? _parseBool(String raw) {
    if (raw.isEmpty || raw == 'true' || raw == '1' || raw == 'yes') return true;
    if (raw == 'false' || raw == '0' || raw == 'no') return false;
    return null;
  }
}
