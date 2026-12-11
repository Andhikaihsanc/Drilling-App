import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

class MediaValidationException implements Exception {
  final String message;
  const MediaValidationException(this.message);

  @override
  String toString() => message;
}

enum _ImageFormat { jpeg, png, webp, heic }

class MediaService {
  static const int maxFileSizeBytes = 100 * 1024; // 100 KB

  static const Set<String> _allowedExtensions = {
    '.jpg',
    '.jpeg',
    '.png',
    '.webp',
    '.heic',
    '.heif',
  };

  static const List<int> _jpegSignature = [0xFF, 0xD8, 0xFF];
  static const List<int> _pngSignature = [
    0x89,
    0x50,
    0x4E,
    0x47,
    0x0D,
    0x0A,
    0x1A,
    0x0A,
  ];

  final ImagePicker _picker = ImagePicker();

  Future<File?> pickAndCompressImage(ImageSource source) async {
    final pickedFile = await _picker.pickImage(
      source: source,
      imageQuality: 85,
    );

    if (pickedFile == null) return null;

    final originalFile = File(pickedFile.path);
    if (!await originalFile.exists()) {
      throw const MediaValidationException(
        'The selected image could not be read. Please try again.',
      );
    }

    final originalSize = await originalFile.length();
    if (originalSize <= 0) {
      throw const MediaValidationException(
        'The selected image is empty or corrupted. Please choose another photo.',
      );
    }

    final extension = p.extension(pickedFile.path).toLowerCase();
    if (!_allowedExtensions.contains(extension)) {
      throw MediaValidationException(
        'Unsupported image format "${extension.isEmpty ? 'unknown' : extension}". '
        'Please use JPG, PNG, WebP, HEIC, or HEIF.',
      );
    }

    final header = await _readHeader(originalFile, 16);
    final detected = _detectFormat(header);
    if (detected == null) {
      throw const MediaValidationException(
        'The selected file is not a valid image or is corrupted. '
        'Please choose another photo.',
      );
    }

    final expected = _formatForExtension(extension);
    if (expected != null && expected != detected) {
      throw const MediaValidationException(
        'The file extension does not match its image content. '
        'Please choose another photo.',
      );
    }

    await _ensureDecodable(
      originalFile,
      'The selected image appears to be corrupted and cannot be opened. '
      'Please choose another photo.',
    );

    final appDir = await getApplicationDocumentsDirectory();
    final fileName = 'drilling_${DateTime.now().millisecondsSinceEpoch}.jpg';
    final targetPath = p.join(appDir.path, fileName);

    if (detected == _ImageFormat.jpeg && originalSize < maxFileSizeBytes) {
      final copied = await originalFile.copy(targetPath);
      if (await copied.length() < maxFileSizeBytes) {
        return copied;
      }
      await copied.delete();
    }

    return _compressToJpeg(originalFile, targetPath);
  }

  Future<File> _compressToJpeg(File source, String targetPath) async {
    const qualities = [85, 70, 55, 40, 25, 15];
    var width = 1080;
    var height = 1080;
    var sawTooLarge = false;

    for (final quality in qualities) {
      try {
        final result = await FlutterImageCompress.compressAndGetFile(
          source.absolute.path,
          targetPath,
          quality: quality,
          minWidth: width,
          minHeight: height,
          format: CompressFormat.jpeg,
        );

        if (result != null) {
          final compressedFile = File(result.path);
          if (await compressedFile.exists()) {
            final size = await compressedFile.length();
            final outputHeader = await _readHeader(compressedFile, 3);
            final validJpeg = _matches(outputHeader, _jpegSignature);
            if (size > 0 && validJpeg) {
              if (size < maxFileSizeBytes) {
                try {
                  await _ensureDecodable(
                    compressedFile,
                    'The compressed image is corrupted and cannot be '
                    'displayed. Please choose another photo.',
                  );
                  return compressedFile;
                } catch (_) {
                  if (await compressedFile.exists()) {
                    await compressedFile.delete();
                  }
                  rethrow;
                }
              }
              sawTooLarge = true;
            }
          }
        }
      } catch (_) {
        // Try the next quality/dimension step.
      }

      if (width > 640) {
        width = (width * 0.8).round();
        height = (height * 0.8).round();
      }
    }

    final leftover = File(targetPath);
    if (await leftover.exists()) {
      await leftover.delete();
    }

    if (sawTooLarge) {
      throw const MediaValidationException(
        'The image is still larger than 100 KB after compression. '
        'Please choose a smaller photo.',
      );
    }

    throw const MediaValidationException(
      'The image could not be processed. It may be corrupted or in an '
      'unsupported format. Please choose another photo.',
    );
  }

  Future<void> _ensureDecodable(File file, String errorMessage) async {
    try {
      final bytes = await file.readAsBytes();
      final codec = await ui.instantiateImageCodec(bytes, targetWidth: 64);
      final frame = await codec.getNextFrame();
      frame.image.dispose();
      codec.dispose();
    } catch (_) {
      throw MediaValidationException(errorMessage);
    }
  }

  Future<Uint8List> _readHeader(File file, int count) async {
    final handle = await file.open();
    try {
      final buffer = await handle.read(count);
      return buffer;
    } finally {
      await handle.close();
    }
  }

  _ImageFormat? _detectFormat(List<int> header) {
    if (_matches(header, _jpegSignature)) return _ImageFormat.jpeg;
    if (_matches(header, _pngSignature)) return _ImageFormat.png;
    if (header.length >= 12) {
      final riff = String.fromCharCodes(header.sublist(0, 4));
      final webp = String.fromCharCodes(header.sublist(8, 12));
      if (riff == 'RIFF' && webp == 'WEBP') return _ImageFormat.webp;
    }
    if (header.length >= 12 &&
        String.fromCharCodes(header.sublist(4, 8)) == 'ftyp') {
      final brand = String.fromCharCodes(header.sublist(8, 12));
      const heicBrands = {
        'heic',
        'heix',
        'hevc',
        'hevx',
        'mif1',
        'msf1',
        'avif',
      };
      if (heicBrands.contains(brand)) return _ImageFormat.heic;
    }
    return null;
  }

  _ImageFormat? _formatForExtension(String extension) {
    switch (extension) {
      case '.jpg':
      case '.jpeg':
        return _ImageFormat.jpeg;
      case '.png':
        return _ImageFormat.png;
      case '.webp':
        return _ImageFormat.webp;
      case '.heic':
      case '.heif':
        return _ImageFormat.heic;
      default:
        return null;
    }
  }

  bool _matches(List<int> data, List<int> signature) {
    if (data.length < signature.length) return false;
    for (var i = 0; i < signature.length; i++) {
      if (data[i] != signature[i]) return false;
    }
    return true;
  }
}
