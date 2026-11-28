import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter_image_compress/flutter_image_compress.dart';
import '../../helper/logger/app_logger.dart';

/// Helpers for the profile photo: compress → data URI → back to bytes.
class ProfileImage {
  ProfileImage._();

  static const String jpegPrefix = 'data:image/jpeg;base64,';

  /// Longest-side target is ~600px (short side is scaled to this), JPEG 80%.
  static const int _targetSize = 600;
  static const int _quality = 80;

  /// Re-encodes ANY picked image (JPEG / PNG / HEIC) as a smaller JPEG and
  /// drops EXIF data (camera model, GPS). Falls back to the original bytes
  /// if the platform cannot compress it.
  static Future<Uint8List> compress(Uint8List bytes) async {
    try {
      return await FlutterImageCompress.compressWithList(
        bytes,
        minWidth: _targetSize,
        minHeight: _targetSize,
        quality: _quality,
        format: CompressFormat.jpeg,
        keepExif: false,
        autoCorrectionAngle: true, // keep the photo upright
      );
    } catch (e, st) {
      AppLogger.e('Profile image: compress failed', error: e, stackTrace: st);
      return bytes;
    }
  }

  /// Bytes → "data:image/jpeg;base64,/9j/4AAQ..." (what the backend expects).
  static String toDataUri(Uint8List jpegBytes) =>
      '$jpegPrefix${base64Encode(jpegBytes)}';

  /// Turns whatever the server returned into image bytes:
  ///  • "data:image/...;base64,XXXX"  → decoded
  ///  • raw base64 ("/9j/..." JPEG, "iVBOR..." PNG) → decoded
  ///  • http(s) URL or anything else  → null (use Image.network)
  static Uint8List? decode(String? value) {
    final v = value?.trim() ?? '';
    if (v.isEmpty || v.startsWith('http')) return null;
    String payload = v;
    if (v.startsWith('data:')) {
      final comma = v.indexOf(',');
      if (comma < 0) return null;
      payload = v.substring(comma + 1);
    } else if (!(v.startsWith('/9j/') || v.startsWith('iVBOR'))) {
      return null;
    }
    try {
      return base64Decode(payload.replaceAll(RegExp(r'\s'), ''));
    } on FormatException {
      return null;
    }
  }
}