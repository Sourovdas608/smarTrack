import 'dart:convert';
import 'dart:io';

import 'package:path_provider/path_provider.dart';

import '../models/expense.dart';

class StorageInfo {
  const StorageInfo({
    required this.filePath,
    required this.sizeBytes,
    this.lastSaved,
  });

  final String filePath;
  final int sizeBytes;
  final DateTime? lastSaved;
}

class StorageLoadResult {
  const StorageLoadResult({
    required this.data,
    required this.isFirstRun,
    required this.info,
    this.recoveryNotice,
  });

  final AppData? data;
  final bool isFirstRun;
  final StorageInfo info;
  final String? recoveryNotice;
}

abstract class JsonStorageAdapter {
  Future<StorageLoadResult> load();
  Future<StorageInfo> save(AppData data);
  Future<String> readRaw();
}

const JsonEncoder prettyJsonEncoder = JsonEncoder.withIndent('  ');

class FileJsonStorageAdapter implements JsonStorageAdapter {
  FileJsonStorageAdapter({
    Future<Directory> Function()? directoryProvider,
  }) : _directoryProvider =
            directoryProvider ?? getApplicationDocumentsDirectory;

  static const String fileName = 'smartrack_data.json';
  static const String tempFileName = '$fileName.tmp';
  static const String corruptBackupFileName = '$fileName.corrupt.bak';

  final Future<Directory> Function() _directoryProvider;

  Future<Directory> _ensureDirectory() async {
    final dir = await _directoryProvider();
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    return dir;
  }

  String _joinPath(String dirPath, String name) {
    final separator = Platform.pathSeparator;
    if (dirPath.endsWith(separator)) {
      return '$dirPath$name';
    }
    return '$dirPath$separator$name';
  }

  Future<File> _primaryFile() async {
    final dir = await _ensureDirectory();
    return File(_joinPath(dir.path, fileName));
  }

  @override
  Future<StorageLoadResult> load() async {
    final dir = await _ensureDirectory();
    final file = File(_joinPath(dir.path, fileName));

    if (!await file.exists()) {
      return StorageLoadResult(
        data: null,
        isFirstRun: true,
        info: StorageInfo(filePath: file.path, sizeBytes: 0),
      );
    }

    final raw = await file.readAsString(encoding: utf8);
    if (raw.trim().isEmpty) {
      return StorageLoadResult(
        data: null,
        isFirstRun: true,
        info: StorageInfo(filePath: file.path, sizeBytes: 0),
      );
    }

    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map) {
        throw const FormatException('Root JSON value must be an object.');
      }
      final data = AppData.fromJson(Map<String, dynamic>.from(decoded));
      final stat = await file.stat();
      return StorageLoadResult(
        data: data,
        isFirstRun: false,
        info: StorageInfo(
          filePath: file.path,
          sizeBytes: stat.size,
          lastSaved: stat.modified,
        ),
      );
    } on FormatException catch (_) {
      final backupFile = File(_joinPath(dir.path, corruptBackupFileName));
      await file.copy(backupFile.path);
      return StorageLoadResult(
        data: null,
        isFirstRun: false,
        info: StorageInfo(
          filePath: file.path,
          sizeBytes: utf8.encode(raw).length,
        ),
        recoveryNotice:
            'Stored data could not be read. A backup was saved to $corruptBackupFileName and a fresh file was created.',
      );
    }
  }

  @override
  Future<StorageInfo> save(AppData data) async {
    final dir = await _ensureDirectory();
    final file = File(_joinPath(dir.path, fileName));
    final tempFile = File(_joinPath(dir.path, tempFileName));
    final payload = prettyJsonEncoder.convert(data.toJson());
    final bytes = utf8.encode(payload);

    await tempFile.writeAsString(payload, flush: true, encoding: utf8);
    try {
      await tempFile.rename(file.path);
    } on FileSystemException {
      await file.writeAsString(payload, flush: true, encoding: utf8);
      if (await tempFile.exists()) {
        await tempFile.delete();
      }
    }

    return StorageInfo(
      filePath: file.path,
      sizeBytes: bytes.length,
      lastSaved: data.updatedAt,
    );
  }

  @override
  Future<String> readRaw() async {
    final file = await _primaryFile();
    if (!await file.exists()) {
      return '';
    }
    return file.readAsString(encoding: utf8);
  }
}

class MemoryJsonStorageAdapter implements JsonStorageAdapter {
  MemoryJsonStorageAdapter({
    String? initialRaw,
    this.filePath = '/memory/smartrack_data.json',
  }) : _raw = initialRaw ?? '';

  final String filePath;
  String _raw;
  String? _corruptBackup;
  DateTime? _lastSaved;

  String? get corruptBackup => _corruptBackup;

  @override
  Future<StorageLoadResult> load() async {
    if (_raw.trim().isEmpty) {
      return StorageLoadResult(
        data: null,
        isFirstRun: true,
        info: StorageInfo(filePath: filePath, sizeBytes: 0),
      );
    }

    try {
      final decoded = jsonDecode(_raw);
      if (decoded is! Map) {
        throw const FormatException('Root JSON value must be an object.');
      }
      final data = AppData.fromJson(Map<String, dynamic>.from(decoded));
      return StorageLoadResult(
        data: data,
        isFirstRun: false,
        info: StorageInfo(
          filePath: filePath,
          sizeBytes: utf8.encode(_raw).length,
          lastSaved: _lastSaved ?? data.updatedAt,
        ),
      );
    } on FormatException {
      _corruptBackup = _raw;
      return StorageLoadResult(
        data: null,
        isFirstRun: false,
        info: StorageInfo(
          filePath: filePath,
          sizeBytes: utf8.encode(_raw).length,
        ),
        recoveryNotice:
            'Stored data could not be read. A backup was saved to smartrack_data.json.corrupt.bak and a fresh file was created.',
      );
    }
  }

  @override
  Future<StorageInfo> save(AppData data) async {
    _raw = prettyJsonEncoder.convert(data.toJson());
    _lastSaved = data.updatedAt;
    return StorageInfo(
      filePath: filePath,
      sizeBytes: utf8.encode(_raw).length,
      lastSaved: _lastSaved,
    );
  }

  @override
  Future<String> readRaw() async => _raw;
}
