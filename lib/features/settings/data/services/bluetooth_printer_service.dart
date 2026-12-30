import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

class PairedBluetoothPrinter {
  final String name;
  final String address;

  const PairedBluetoothPrinter({required this.name, required this.address});
}

class BluetoothPrinterStatus {
  final bool supported;
  final bool enabled;
  final bool hasPermission;

  const BluetoothPrinterStatus({
    required this.supported,
    required this.enabled,
    required this.hasPermission,
  });
}

class BluetoothPrinterService {
  BluetoothPrinterService._();

  static const _channel = MethodChannel('com.tokona.app/bluetooth_printer');
  static const _prefName = 'bt_printer_name';
  static const _prefAddress = 'bt_printer_address';

  static Future<BluetoothPrinterStatus> getStatus() async {
    try {
      final raw = await _channel.invokeMapMethod<String, dynamic>('status');
      return BluetoothPrinterStatus(
        supported: raw?['supported'] == true,
        enabled: raw?['enabled'] == true,
        hasPermission: raw?['hasPermission'] == true,
      );
    } catch (_) {
      return const BluetoothPrinterStatus(supported: false, enabled: false, hasPermission: false);
    }
  }

  static Future<bool> requestPermission() async {
    try {
      return await _channel.invokeMethod<bool>('requestPermission') ?? false;
    } catch (_) {
      return false;
    }
  }

  static Future<List<PairedBluetoothPrinter>> getPairedDevices() async {
    try {
      final list = await _channel.invokeListMethod<dynamic>('getPairedDevices') ?? const [];
      return list
          .whereType<Map<dynamic, dynamic>>()
          .map((m) => PairedBluetoothPrinter(
                name: m['name']?.toString() ?? 'Printer Bluetooth',
                address: m['address']?.toString() ?? '',
              ))
          .where((d) => d.address.isNotEmpty)
          .toList();
    } catch (_) {
      return const [];
    }
  }

  static Future<PairedBluetoothPrinter?> getSavedPrinter() async {
    final prefs = await SharedPreferences.getInstance();
    final address = prefs.getString(_prefAddress)?.trim() ?? '';
    if (address.isEmpty) return null;
    final name = prefs.getString(_prefName)?.trim();
    return PairedBluetoothPrinter(name: (name != null && name.isNotEmpty) ? name : 'Printer Bluetooth', address: address);
  }

  static Future<void> saveDefaultPrinter(PairedBluetoothPrinter device) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_prefName, device.name);
    await prefs.setString(_prefAddress, device.address);
  }

  static Future<void> clearDefaultPrinter() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_prefName);
    await prefs.remove(_prefAddress);
  }

  static Future<({bool ok, String message})> printEscPos({
    required String address,
    required String text,
    int feedLines = 3,
    bool autoCut = false,
  }) async {
    try {
      await _channel.invokeMethod<bool>('printEscPos', {
        'address': address,
        'text': text,
        'feedLines': feedLines,
        'autoCut': autoCut,
      });
      return (ok: true, message: 'Struk berhasil dikirim ke printer');
    } on PlatformException catch (e) {
      return (ok: false, message: e.message ?? 'Gagal mencetak ke printer Bluetooth');
    } catch (e) {
      return (ok: false, message: 'Gagal mencetak: $e');
    }
  }
}
