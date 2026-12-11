import 'dart:io';

import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

class MediaService {
  static const int maxFileSizeBytes = 100 * 1024; // 100 KB
  final ImagePicker _picker = ImagePicker();

  Future<File?> pickAndCompressImage(ImageSource source) async {
    final pickedFile = await _picker.pickImage(
      source: source,
      imageQuality: 85,
    );

    if (pickedFile == null) return null;

    final originalFile = File(pickedFile.path);
    final originalSize = await originalFile.length();

    final appDir = await getApplicationDocumentsDirectory();
    final fileName = 'drilling_${DateTime.now().millisecondsSinceEpoch}.jpg';
    final targetPath = p.join(appDir.path, fileName);

    if (originalSize < maxFileSizeBytes) {
      return await originalFile.copy(targetPath);
    }

    int quality = 80;
    int width = 1080;
    int height = 1080;

    while (quality >= 15) {
      final result = await FlutterImageCompress.compressAndGetFile(
        originalFile.absolute.path,
        targetPath,
        quality: quality,
        minWidth: width,
        minHeight: height,
        format: CompressFormat.jpeg,
      );

      if (result != null) {
        final compressedFile = File(result.path);
        final size = await compressedFile.length();
        if (size < maxFileSizeBytes) {
          return compressedFile;
        }
      }

      quality -= 15;
      if (width > 640) {
        width = (width * 0.8).round();
        height = (height * 0.8).round();
      }
    }

    final fallbackFile = File(targetPath);
    if (await fallbackFile.exists() &&
        await fallbackFile.length() < maxFileSizeBytes) {
      return fallbackFile;
    }

    if (await fallbackFile.exists()) {
      await fallbackFile.delete();
    }
    return null;
  }
}
