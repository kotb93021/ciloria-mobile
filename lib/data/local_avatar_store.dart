import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:image/image.dart' as img;
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';

/// Device-local profile avatar (PROMPT 40). Never uploaded to the server.
class LocalAvatarStore {
  LocalAvatarStore({ImagePicker? picker}) : _picker = picker ?? ImagePicker();

  final ImagePicker _picker;
  static const _fileName = 'profile_avatar.jpg';
  static const int _edge = 512;

  Future<File> _avatarFile() async {
    final dir = await getApplicationDocumentsDirectory();
    return File('${dir.path}${Platform.pathSeparator}$_fileName');
  }

  Future<File?> load() async {
    final file = await _avatarFile();
    if (await file.exists()) return file;
    // Migrate older PNG avatars if present.
    final png = File(
      '${(await getApplicationDocumentsDirectory()).path}'
      '${Platform.pathSeparator}profile_avatar.png',
    );
    if (await png.exists()) {
      return saveFromPath(png.path);
    }
    return null;
  }

  Future<File?> pickFromCamera() => _pick(ImageSource.camera);

  Future<File?> pickFromGallery() => _pick(ImageSource.gallery);

  Future<File?> _pick(ImageSource source) async {
    final x = await _picker.pickImage(
      source: source,
      maxWidth: _edge.toDouble() * 2,
      maxHeight: _edge.toDouble() * 2,
      imageQuality: 92,
    );
    if (x == null) return null;
    return saveFromPath(x.path);
  }

  /// Persist a local image after square crop (~512px JPEG).
  Future<File> saveFromPath(String path) async {
    final bytes = await File(path).readAsBytes();
    final normalized = _squareJpeg(bytes, _edge);
    final dest = await _avatarFile();
    await dest.writeAsBytes(normalized, flush: true);
    return dest;
  }

  Future<void> remove() async {
    final file = await _avatarFile();
    if (await file.exists()) {
      await file.delete();
    }
  }

  static Uint8List _squareJpeg(Uint8List bytes, int edge) {
    final decoded = img.decodeImage(bytes);
    if (decoded == null) {
      throw StateError('Could not decode avatar image');
    }
    final side = math.min(decoded.width, decoded.height);
    final ox = ((decoded.width - side) / 2).round();
    final oy = ((decoded.height - side) / 2).round();
    final cropped = img.copyCrop(
      decoded,
      x: ox,
      y: oy,
      width: side,
      height: side,
    );
    final resized = img.copyResize(cropped, width: edge, height: edge);
    return Uint8List.fromList(img.encodeJpg(resized, quality: 90));
  }
}
