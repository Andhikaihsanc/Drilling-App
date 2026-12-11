import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:test_app/services/cache_service.dart';

Future<Directory> _createCacheDirectory() async {
  final directory = await Directory.systemTemp.createTemp('cache_service_');
  addTearDown(() async {
    if (await directory.exists()) {
      await directory.delete(recursive: true);
    }
  });
  return directory;
}

Future<File> _writeFile(
  Directory directory,
  String name,
  List<int> bytes,
) async {
  return File('${directory.path}/$name').writeAsBytes(bytes);
}

void main() {
  group('CacheService', () {
    test(
      'scans drilling images and reports file count and byte size',
      () async {
        final directory = await _createCacheDirectory();
        await _writeFile(directory, 'drilling_active.jpg', [1, 2, 3]);
        await _writeFile(directory, 'drilling_orphan.jpg', [4, 5]);
        await _writeFile(directory, 'notes.txt', [6, 7, 8, 9]);

        final summary = await CacheService(directory: directory).scan();

        expect(summary.fileCount, 2);
        expect(summary.totalBytes, 5);
      },
    );

    test(
      'deletes only orphan images and preserves referenced images',
      () async {
        final directory = await _createCacheDirectory();
        final referenced = await _writeFile(directory, 'drilling_active.jpg', [
          1,
          2,
          3,
        ]);
        final orphan = await _writeFile(directory, 'drilling_orphan.png', [
          4,
          5,
          6,
          7,
        ]);
        final unrelated = await _writeFile(directory, 'keep.txt', [8]);

        final result = await CacheService(directory: directory)
            .clearUnused({referenced.path});

        expect(result.deletedFileCount, 1);
        expect(result.deletedBytes, 4);
        expect(await referenced.exists(), isTrue);
        expect(await orphan.exists(), isFalse);
        expect(await unrelated.exists(), isTrue);
        expect(result.summary.fileCount, 1);
        expect(result.summary.totalBytes, 3);
      },
    );

    test(
      'normalizes referenced paths and ignores missing directories',
      () async {
        final directory = await _createCacheDirectory();
        final referenced = await _writeFile(directory, 'drilling_active.webp', [
          1,
        ]);
        final service = CacheService(directory: directory);

        final result = await service.clearUnused({
          '${directory.path}/./${referenced.uri.pathSegments.last}',
          '${directory.path}/missing.jpg',
        });

        expect(result.deletedFileCount, 0);
        expect(await referenced.exists(), isTrue);

        final missing = CacheService(
          directory: Directory('${directory.path}/missing'),
        );
        expect((await missing.scan()).isEmpty, isTrue);
        expect((await missing.clearUnused({})).deletedFileCount, 0);
      },
    );
  });
}
