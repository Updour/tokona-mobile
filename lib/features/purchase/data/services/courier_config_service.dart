import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:postgres/postgres.dart';
import 'package:sqflite/sqflite.dart';
import 'package:tokona/core/database/app_database.dart';
import 'package:tokona/core/database/database_tables.dart';
import 'package:tokona/features/purchase/domain/models/courier_config_model.dart';
import 'package:tokona/features/sync/data/services/cloud_sync_service.dart';

class CourierConfigService {
  CourierConfigService._();

  static const String settingKey = 'dynamic_courier_configs';
  static const String remoteTable = 'tokona_courier_configs';
  static List<CourierConfigModel>? _memoryCache;

  static Future<List<CourierConfigModel>> getConfigs({bool includeDisabled = false}) async {
    if (_memoryCache != null && _memoryCache!.isNotEmpty) {
      return _filter(_memoryCache!, includeDisabled);
    }

    try {
      final db = await AppDatabase.instance.database;
      final rows = await db.query(
        DatabaseTables.appSettings,
        where: '${DatabaseTables.columnSettingKey} = ?',
        whereArgs: [settingKey],
        limit: 1,
      );
      if (rows.isNotEmpty) {
        final raw = rows.first[DatabaseTables.columnSettingValue] as String?;
        if (raw != null && raw.trim().isNotEmpty) {
          final parsed = CourierConfigModel.decodeList(raw);
          if (parsed.isNotEmpty) {
            final merged = _mergeWithDefaults(parsed);
            _memoryCache = merged;
            return _filter(merged, includeDisabled);
          }
        }
      }
    } catch (e) {
      debugPrint('[CourierConfig] Read cache error: $e');
    }

    _memoryCache = List.from(CourierConfigModel.defaultConfigs);
    return _filter(_memoryCache!, includeDisabled);
  }

  static Future<void> saveLocalConfigs(List<CourierConfigModel> configs) async {
    _memoryCache = List.from(configs)..sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
    try {
      final db = await AppDatabase.instance.database;
      await db.insert(
        DatabaseTables.appSettings,
        {
          DatabaseTables.columnSettingKey: settingKey,
          DatabaseTables.columnSettingValue: CourierConfigModel.encodeList(_memoryCache!),
        },
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    } catch (e) {
      debugPrint('[CourierConfig] Save cache error: $e');
    }
  }

  static Future<List<CourierConfigModel>> syncFromCloud() async {
    Connection? conn;
    try {
      conn = await Connection.open(
        Endpoint(
          host: CloudSyncService.poolerHost,
          port: 5432,
          database: CloudSyncService.database,
          username: CloudSyncService.poolerUsername,
          password: CloudSyncService.password,
        ),
        settings: const ConnectionSettings(
          sslMode: SslMode.require,
          connectTimeout: Duration(seconds: 8),
        ),
      );

      await conn.execute('''
        CREATE TABLE IF NOT EXISTS $remoteTable (
          id TEXT PRIMARY KEY,
          name TEXT NOT NULL,
          config_json TEXT NOT NULL,
          enabled BOOLEAN NOT NULL DEFAULT TRUE,
          sort_order INT NOT NULL DEFAULT 0,
          updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
        )
      ''');

      final rows = await conn.execute(
        'SELECT id, config_json, enabled, sort_order FROM $remoteTable ORDER BY sort_order ASC, name ASC',
      );

      if (rows.isEmpty) {
        for (final cfg in CourierConfigModel.defaultConfigs) {
          await conn.execute(
            Sql.named('''
              INSERT INTO $remoteTable (id, name, config_json, enabled, sort_order, updated_at)
              VALUES (@id, @name, @json, @enabled, @sort_order, NOW())
              ON CONFLICT (id) DO NOTHING
            '''),
            parameters: {
              'id': cfg.id,
              'name': cfg.name,
              'json': jsonEncode(cfg.toJson()),
              'enabled': cfg.enabled,
              'sort_order': cfg.sortOrder,
            },
          );
        }
        await saveLocalConfigs(CourierConfigModel.defaultConfigs);
        return await getConfigs();
      }

      final remoteConfigs = <CourierConfigModel>[];
      for (final row in rows) {
        final rawJson = row[1]?.toString() ?? '';
        final enabled = row[2] != false;
        final sortOrder = (row[3] as num?)?.toInt() ?? 0;
        if (rawJson.isEmpty) continue;
        try {
          final map = jsonDecode(rawJson) as Map<String, dynamic>;
          map['enabled'] = enabled;
          map['sort_order'] = sortOrder;
          remoteConfigs.add(CourierConfigModel.fromJson(map));
        } catch (e) {
          debugPrint('[CourierConfig] Invalid remote config row ${row[0]}: $e');
        }
      }

      if (remoteConfigs.isNotEmpty) {
        await saveLocalConfigs(_mergeWithDefaults(remoteConfigs));
      }
    } catch (e) {
      debugPrint('[CourierConfig] Cloud sync skipped: $e');
    } finally {
      await conn?.close();
    }
    return getConfigs();
  }

  static Future<bool> upsertConfig(CourierConfigModel config) async {
    final current = List<CourierConfigModel>.from(await getConfigs(includeDisabled: true));
    final idx = current.indexWhere((c) => c.id == config.id);
    if (idx >= 0) {
      current[idx] = config;
    } else {
      current.add(config);
    }
    await saveLocalConfigs(current);
    return _pushUpsertToCloud(config);
  }

  static Future<bool> deleteConfig(String id) async {
    final current = List<CourierConfigModel>.from(await getConfigs(includeDisabled: true));
    current.removeWhere((c) => c.id == id);
    await saveLocalConfigs(current);
    return _pushDeleteToCloud(id);
  }

  static Future<bool> _pushUpsertToCloud(CourierConfigModel cfg) async {
    Connection? conn;
    try {
      conn = await _openConnection();
      await _ensureRemoteTable(conn);
      await conn.execute(
        Sql.named('''
          INSERT INTO $remoteTable (id, name, config_json, enabled, sort_order, updated_at)
          VALUES (@id, @name, @json, @enabled, @sort_order, NOW())
          ON CONFLICT (id) DO UPDATE SET
            name = EXCLUDED.name,
            config_json = EXCLUDED.config_json,
            enabled = EXCLUDED.enabled,
            sort_order = EXCLUDED.sort_order,
            updated_at = NOW()
        '''),
        parameters: {
          'id': cfg.id,
          'name': cfg.name,
          'json': jsonEncode(cfg.toJson()),
          'enabled': cfg.enabled,
          'sort_order': cfg.sortOrder,
        },
      );
      return true;
    } catch (e) {
      debugPrint('[CourierConfig] Cloud upsert failed: $e');
      return false;
    } finally {
      await conn?.close();
    }
  }

  static Future<bool> _pushDeleteToCloud(String id) async {
    Connection? conn;
    try {
      conn = await _openConnection();
      await _ensureRemoteTable(conn);
      await conn.execute(
        Sql.named('DELETE FROM $remoteTable WHERE id = @id'),
        parameters: {'id': id},
      );
      return true;
    } catch (e) {
      debugPrint('[CourierConfig] Cloud delete failed: $e');
      return false;
    } finally {
      await conn?.close();
    }
  }

  static Future<Connection> _openConnection() {
    return Connection.open(
      Endpoint(
        host: CloudSyncService.poolerHost,
        port: 5432,
        database: CloudSyncService.database,
        username: CloudSyncService.poolerUsername,
        password: CloudSyncService.password,
      ),
      settings: const ConnectionSettings(
        sslMode: SslMode.require,
        connectTimeout: Duration(seconds: 8),
      ),
    );
  }

  static Future<void> _ensureRemoteTable(Connection conn) {
    return conn.execute('''
      CREATE TABLE IF NOT EXISTS $remoteTable (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        config_json TEXT NOT NULL,
        enabled BOOLEAN NOT NULL DEFAULT TRUE,
        sort_order INT NOT NULL DEFAULT 0,
        updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
      )
    ''');
  }

  static CourierConfigModel resolveCourier({
    required String waybillNo,
    required List<CourierConfigModel> configs,
    String? preferredName,
  }) {
    final enabled = configs.where((c) => c.enabled).toList();
    if (enabled.isEmpty) return CourierConfigModel.defaultConfigs.first;

    final byPrefix = enabled.where((c) => c.matchesWaybill(waybillNo));
    if (byPrefix.isNotEmpty) return byPrefix.first;

    if (preferredName != null && preferredName.trim().isNotEmpty) {
      final needle = preferredName.trim().toLowerCase();
      final byExact = enabled.where((c) => c.name.toLowerCase() == needle || c.id.toLowerCase() == needle);
      if (byExact.isNotEmpty) return byExact.first;

      final byContains = enabled.where(
        (c) => c.name.toLowerCase().contains(needle) || needle.contains(c.name.toLowerCase()),
      );
      if (byContains.isNotEmpty) return byContains.first;
    }

    return enabled.first;
  }

  static List<CourierConfigModel> _mergeWithDefaults(List<CourierConfigModel> saved) {
    final map = <String, CourierConfigModel>{for (final c in saved) c.id: c};
    for (final def in CourierConfigModel.defaultConfigs) {
      final existing = map[def.id];
      if (existing == null) {
        map[def.id] = def;
      } else if (def.id == 'anteraja' &&
          (existing.urlTemplate.contains('captcha={captcha}') ||
              !existing.urlTemplate.contains('captchaAnswer='))) {
        map[def.id] = def;
      }
    }
    return map.values.toList()..sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
  }

  static List<CourierConfigModel> _filter(List<CourierConfigModel> list, bool includeDisabled) {
    final result = includeDisabled ? list : list.where((c) => c.enabled).toList();
    return List.unmodifiable(result);
  }
}
