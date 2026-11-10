import 'dart:io';

import 'package:flutter/foundation.dart';

import '../data/local_avatar_store.dart';

/// Local-only profile photo state for Profile header / Home greeting.
class AvatarProvider extends ChangeNotifier {
  AvatarProvider({LocalAvatarStore? store})
      : _store = store ?? LocalAvatarStore();

  final LocalAvatarStore _store;
  File? _file;
  bool _loaded = false;

  File? get file => _file;
  String? get avatarPath => _file?.path;
  bool get hasAvatar => _file != null;
  bool get isLoaded => _loaded;

  Future<void> load() async {
    _file = await _store.load();
    _loaded = true;
    notifyListeners();
  }

  Future<void> pickFromCamera() async {
    final f = await _store.pickFromCamera();
    if (f != null) {
      _file = f;
      notifyListeners();
    }
  }

  Future<void> pickFromGallery() async {
    final f = await _store.pickFromGallery();
    if (f != null) {
      _file = f;
      notifyListeners();
    }
  }

  /// Test seam — save from an existing file path.
  @visibleForTesting
  Future<void> debugSetFromPath(String path) async {
    _file = await _store.saveFromPath(path);
    _loaded = true;
    notifyListeners();
  }

  /// Test seam — set an already-persisted local file without I/O.
  @visibleForTesting
  void debugSetFile(File? file) {
    _file = file;
    _loaded = true;
    notifyListeners();
  }

  Future<void> remove() async {
    await _store.remove();
    _file = null;
    notifyListeners();
  }
}
