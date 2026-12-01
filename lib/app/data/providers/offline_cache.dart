import 'dart:convert';
import 'dart:io';

import 'package:get/get.dart';
import 'package:path_provider/path_provider.dart';

import '../models/user.dart';

/// The last copy the server sent of things a signed-in user should still see
/// without a connection: who they are, and their reservations.
///
/// Files live in the app's private support directory (not shared storage).
/// They belong to one account: saving a different user wipes the previous
/// one's files, and [TokenStore.clear] (sign-out, or a session the server
/// refused) wipes everything — so a signed-out phone keeps nothing.
class OfflineCache extends GetxService {
  OfflineCache([this._directory]);

  static const _userFile = 'user';

  Directory? _directory;
  Map<String, dynamic>? _user;

  /// The registered cache, or null where none is (some widget tests).
  static OfflineCache? get maybe =>
      Get.isRegistered<OfflineCache>() ? Get.find<OfflineCache>() : null;

  /// The signed-in user as last seen by the server; null if never loaded.
  User? get user => _user == null ? null : User.fromJson(_user!);

  /// Call once at start-up, before the first route is built.
  Future<OfflineCache> init() async {
    try {
      _directory ??= Directory(
        '${(await getApplicationSupportDirectory()).path}/offline',
      );
      await _directory!.create(recursive: true);
      final stored = await read(_userFile);
      _user = stored is Map ? stored.cast<String, dynamic>() : null;
    } catch (error) {
      // Without the cache the app still works online; it just can't fall back.
      Get.log('Offline cache unavailable: $error');
    }
    return this;
  }

  /// Remembers the signed-in user (the raw server JSON).
  Future<void> saveUser(Map<String, dynamic> json) async {
    final id = '${json['id'] ?? ''}';
    if (id.isEmpty) return;
    if (_user != null && '${_user!['id']}' != id) {
      // Another account signed in: nothing of the previous one may show.
      await clear();
    }
    _user = Map.of(json);
    await write(_userFile, json);
  }

  Future<void> write(String name, Object? json) async {
    final file = _file(name);
    if (file == null) return;
    try {
      // Write then rename, so a crash mid-write never leaves half a file.
      final temp = File('${file.path}.tmp');
      await temp.writeAsString(jsonEncode(json), flush: true);
      await temp.rename(file.path);
    } catch (error) {
      Get.log('Offline cache write failed ($name): $error');
    }
  }

  /// The decoded JSON saved under [name], or null.
  Future<dynamic> read(String name) async {
    final file = _file(name);
    if (file == null) return null;
    try {
      if (!await file.exists()) return null;
      return jsonDecode(await file.readAsString());
    } catch (error) {
      Get.log('Offline cache read failed ($name): $error');
      return null;
    }
  }

  /// Forgets everything — the user and all of their saved screens.
  Future<void> clear() async {
    _user = null;
    final directory = _directory;
    if (directory == null) return;
    try {
      if (await directory.exists()) {
        await directory.delete(recursive: true);
      }
      await directory.create(recursive: true);
    } catch (error) {
      Get.log('Offline cache clear failed: $error');
    }
  }

  File? _file(String name) {
    final directory = _directory;
    if (directory == null) return null;
    // Names come from ids; keep them to safe file-name characters.
    final safe = name.replaceAll(RegExp(r'[^A-Za-z0-9_-]'), '_');
    return File('${directory.path}/$safe.json');
  }
}
