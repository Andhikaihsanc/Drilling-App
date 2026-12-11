import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

class CacheSummary {
  final int fileCount;
  final int totalBytes;

  const CacheSummary({required this.fileCount, required this.totalBytes});

  const CacheSummary.empty() : fileCount = 0, totalBytes = 0;

  bool get isEmpty => fileCount == 0;
}

class CacheCleanupResult {
  final CacheSummary summary;
  final int deletedFileCount;
  final int deletedBytes;

  const CacheCleanupResult({
    required this.summary,
    required this.deletedFileCount,
    required this.deletedBytes,
  });
}

class CacheService {
  static const String _filePrefix = 'drilling_';
  static const Set<String> _imageExtensions = {
    '.jpg',
    '.jpeg',
    '.png',
    '.webp',
    '.heic',
    '.heif',
  };

  final Directory? _directory;

  // The public parameter name intentionally stays `directory` for test injection.
  // ignore: prefer_initializing_formals
  CacheService({Directory? directory}) : _directory = directory;

  Future<CacheSummary> scan() async {
    final files = await _cacheFiles();
    var totalBytes = 0;
    for (final file in files) {
      totalBytes += await file.length();
    }
    return CacheSummary(fileCount: files.length, totalBytes: totalBytes);
  }

  Future<CacheCleanupResult> clearUnused(Set<String> referencedPaths) async {
    final referenced = referencedPaths
        .where((path) => path.trim().isNotEmpty)
        .map(_normalizePath)
        .toSet();
    final files = await _cacheFiles();
    var deletedFileCount = 0;
    var deletedBytes = 0;

    for (final file in files) {
      if (referenced.contains(_normalizePath(file.path))) continue;
      final size = await file.length();
      await file.delete();
      deletedFileCount++;
      deletedBytes += size;
    }

    return CacheCleanupResult(
      summary: await scan(),
      deletedFileCount: deletedFileCount,
      deletedBytes: deletedBytes,
    );
  }

  Future<List<File>> _cacheFiles() async {
    final directory = _directory ?? await getApplicationDocumentsDirectory();
    if (!await directory.exists()) return <File>[];

    final files = <File>[];
    await for (final entity in directory.list(followLinks: false)) {
      if (entity is! File) continue;
      final name = p.basename(entity.path).toLowerCase();
      final extension = p.extension(name);
      if (name.startsWith(_filePrefix) &&
          _imageExtensions.contains(extension)) {
        files.add(entity);
      }
    }
    return files;
  }

  String _normalizePath(String path) => p.normalize(File(path).absolute.path);
}
