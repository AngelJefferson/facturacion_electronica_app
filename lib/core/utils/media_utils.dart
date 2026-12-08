// Angel Jefferson Sanchez Ventura; Matricula: 2021-1816
// Cristopher Tomas Linares Peguero; Matricula: 2018-7017

import 'dart:typed_data';
import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:image_picker/image_picker.dart';
import '../config/app_config.dart';
import '../network/api_exceptions.dart';

class MediaUtils {
  static final ImagePicker _picker = ImagePicker();

  static Future<Uint8List?> pickCompressed(ImageSource source) async {
    final x = await _picker.pickImage(source: source);
    if (x == null) return null;
    return compress(x.path);
  }

  /// Comprime a JPEG hasta quedar por debajo de 6 MB (con margen).
  static Future<Uint8List> compress(String path) async {
    int quality = 85;
    int side = 1920;
    Uint8List? out;
    for (var i = 0; i < 6; i++) {
      out = await FlutterImageCompress.compressWithFile(
        path,
        minWidth: side,
        minHeight: side,
        quality: quality,
        format: CompressFormat.jpeg,
      );
      if (out != null && out.length < AppConfig.maxImageBytes - 512 * 1024) {
        return out;
      }
      quality -= 12;
      side = (side * 0.8).toInt();
    }
    if (out != null && out.length < AppConfig.maxImageBytes) return out;
    throw ApiException('La imagen es demasiado grande (máximo 6 MB).');
  }
}
