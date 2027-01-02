import 'dart:typed_data';
import '../../zen/service/zen_service.dart';
import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'dart:io';
import 'package:drewardsystem/core/storage/habit_store.dart';

class HabitSettingsController {
  HabitSettingsController(this.store, this.id);
  final HabitStore store;
  final int id;
  Map? get row => store.box.get(id);
  bool get zenSupported => ZenService.supported;
  Set<String> get zenSelection => Set<String>.from(row?['zenApps'] ?? const []);
  final _icons = <String, Future<Uint8List?>>{};
  Future<Uint8List?> icon(String package) =>
      _icons.putIfAbsent(package, () => ZenService.icon(package));

  Future<List<Map<String, String>>> loadApps() async {
    final apps = await ZenService.installedApps();
    await Future<void>.delayed(const Duration(milliseconds: 250));
    return apps;
  }

  List<Map<String, String>> filterApps(
    List<Map<String, String>> apps,
    String search,
  ) {
    final query = search.trim().toLowerCase();
    if (query.isEmpty) return apps;
    return apps
        .where(
          (app) =>
              (app['label'] ?? '').toLowerCase().contains(query) ||
              (app['package'] ?? '').toLowerCase().contains(query),
        )
        .toList();
  }

  Future<void> saveZen(Set<String> selected) async {
    final current = row;
    if (current != null) {
      await store.box.put(id, {...current, 'zenApps': selected.toList()});
    }
  }

  Future<PlatformFile?> pickImage() async {
    final files = await FilePicker.pickFiles(type: FileType.image);

    return files.isEmpty ? null : files.single;
  }

  Future<void> saveImage(PlatformFile? picked, bool useForAffirmations) async {
    final reset = picked == null;
    final source = picked == null ? null : File(picked.path!);
    final dir = await getApplicationSupportDirectory();
    File? copy;
    if (source != null) {
      final decoded = await decodeImageFromList(await source.readAsBytes());
      decoded.dispose();
      copy = await source.copy(
        '${dir.path}/background-$id-${DateTime.now().microsecondsSinceEpoch}',
      );
    }
    final current = store.box.get(id);
    if (current == null) return;
    await store.box.put(id, {
      ...current,
      'backgroundPath': copy?.path,
      'backgroundName': picked?.name,
      'backgroundAffirmations': reset ? false : useForAffirmations,
    });
  }

  Future<void> resetMusic(String musicKey) async {
    final row = this.row;
    if (row == null) return;
    await store.box.put(id, {
      ...row,
      '${musicKey}Path': null,
      '${musicKey}Name': null,
    });
  }

  Future<PlatformFile?> pickMusic() async {
    final result = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['mp3', 'wav'],
    );
    if (result.isEmpty) return null;
    final file = result.single;
    final ext = file.extension?.toLowerCase();
    if (file.path == null || !['mp3', 'wav'].contains(ext)) {
      throw const FormatException();
    }

    return file;
  }

  Future<String?> saveMusic(String musicKey, PlatformFile file) async {
    final ext = file.extension!.toLowerCase();
    final dir = await getApplicationSupportDirectory();
    final copy = await File(file.path!).copy(
      '${dir.path}/habit-$id-${DateTime.now().microsecondsSinceEpoch}.$ext',
    );
    final row = store.box.get(id);
    if (row == null) return null;
    await store.box.put(id, {
      ...row,
      '${musicKey}Path': copy.path,
      '${musicKey}Name': file.name,
    });

    return row['name'] as String;
  }
}
