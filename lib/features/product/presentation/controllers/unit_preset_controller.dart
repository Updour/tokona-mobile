import 'dart:convert';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

const List<String> kDefaultUnitPresets = [
  'Pcs',
  'Gelas',
  'Bungkus',
  'Pack',
  'Slop',
  'Dus',
  'Kg',
  'Liter',
];

final unitPresetProvider =
    StateNotifierProvider<UnitPresetController, List<String>>((ref) {
  return UnitPresetController();
});

class UnitPresetController extends StateNotifier<List<String>> {
  UnitPresetController() : super(List<String>.from(kDefaultUnitPresets)) {
    _load();
  }

  Future<File> _getFile() async {
    final docsDir = await getApplicationDocumentsDirectory();
    return File(p.join(docsDir.path, 'tokona_unit_presets.json'));
  }

  Future<void> _load() async {
    try {
      final file = await _getFile();
      if (await file.exists()) {
        final decoded = (jsonDecode(await file.readAsString()) as List).cast<String>();
        if (decoded.isNotEmpty) state = decoded;
      }
    } catch (_) {}
  }

  Future<void> _persist() async {
    try {
      final file = await _getFile();
      await file.writeAsString(jsonEncode(state));
    } catch (_) {}
  }

  Future<bool> addUnit(String rawName) async {
    final cleaned = rawName.trim();
    if (cleaned.isEmpty) return false;
    final exists = state.any((u) => u.toLowerCase() == cleaned.toLowerCase());
    if (exists) return false;
    state = [...state, cleaned];
    await _persist();
    return true;
  }

  Future<void> removeUnit(String unitName) async {
    if (state.length <= 1) return;
    state = state.where((u) => u != unitName).toList();
    await _persist();
  }

  Future<void> resetDefaults() async {
    state = List<String>.from(kDefaultUnitPresets);
    await _persist();
  }
}
