package com.tokona.app.tokona

import android.Manifest
import android.annotation.SuppressLint
import android.bluetooth.BluetoothAdapter
import android.bluetooth.BluetoothManager
import android.bluetooth.BluetoothSocket
import android.content.Context
import android.content.pm.PackageManager
import android.os.Build
import android.os.Handler
import android.os.Looper
import androidx.core.content.ContextCompat
import io.flutter.plugin.common.MethodChannel
import java.io.IOException
import java.nio.charset.Charset
import java.util.UUID

object BluetoothPrinterHelper {
    private val sppUuid: UUID = UUID.fromString("00001101-0000-1000-8000-00805F9B34FB")

    private fun adapter(context: Context): BluetoothAdapter? {
        val manager = context.getSystemService(Context.BLUETOOTH_SERVICE) as? BluetoothManager
        return manager?.adapter
    }

    fun hasConnectPermission(context: Context): Boolean {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.S) return true
        return ContextCompat.checkSelfPermission(
            context,
            Manifest.permission.BLUETOOTH_CONNECT
        ) == PackageManager.PERMISSION_GRANTED
    }

    fun requiredPermissions(): Array<String> {
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            arrayOf(Manifest.permission.BLUETOOTH_CONNECT, Manifest.permission.BLUETOOTH_SCAN)
        } else {
            emptyArray()
        }
    }

    fun status(context: Context): Map<String, Any> {
        val bt = adapter(context)
        val hasPerm = hasConnectPermission(context)
        val enabled = try {
            bt?.isEnabled == true
        } catch (_: SecurityException) {
            false
        }
        return mapOf(
            "supported" to (bt != null),
            "enabled" to enabled,
            "hasPermission" to hasPerm
        )
    }

    @SuppressLint("MissingPermission")
    fun getPairedDevices(context: Context): List<Map<String, String>> {
        if (!hasConnectPermission(context)) return emptyList()
        val bt = adapter(context) ?: return emptyList()
        if (!bt.isEnabled) return emptyList()
        return bt.bondedDevices
            .orEmpty()
            .map { device ->
                mapOf(
                    "name" to (device.name ?: "Printer Bluetooth"),
                    "address" to (device.address ?: "")
                )
            }
            .filter { it["address"]?.isNotEmpty() == true }
            .sortedBy { it["name"]?.lowercase() }
    }

    @SuppressLint("MissingPermission")
    fun printEscPos(
        context: Context,
        address: String,
        text: String,
        feedLines: Int,
        autoCut: Boolean,
        result: MethodChannel.Result
    ) {
        if (!hasConnectPermission(context)) {
            result.error("NO_PERMISSION", "Izin Bluetooth belum diberikan", null)
            return
        }
        val bt = adapter(context)
        if (bt == null) {
            result.error("NOT_SUPPORTED", "Perangkat tidak mendukung Bluetooth", null)
            return
        }
        if (!bt.isEnabled) {
            result.error("BT_OFF", "Bluetooth HP sedang nonaktif", null)
            return
        }

        val mainHandler = Handler(Looper.getMainLooper())
        Thread {
            var socket: BluetoothSocket? = null
            try {
                try {
                    bt.cancelDiscovery()
                } catch (_: Exception) {}
                val device = bt.getRemoteDevice(address)
                socket = device.createRfcommSocketToServiceRecord(sppUuid)
                socket.connect()
                val out = socket.outputStream
                out.write(byteArrayOf(0x1B, 0x40)) // ESC @ init
                out.write(text.toByteArray(Charset.forName("UTF-8")))
                val safeFeed = feedLines.coerceIn(1, 8)
                out.write("\n".repeat(safeFeed).toByteArray(Charsets.US_ASCII))
                if (autoCut) {
                    out.write(byteArrayOf(0x1D, 0x56, 0x42, 0x00)) // GS V B 0 partial cut
                }
                out.flush()
                Thread.sleep(180)
                mainHandler.post { result.success(true) }
            } catch (e: IOException) {
                mainHandler.post {
                    result.error("PRINT_FAILED", "Gagal terhubung ke printer. Pastikan printer menyala & dalam jangkauan.", e.message)
                }
            } catch (e: Exception) {
                mainHandler.post {
                    result.error("PRINT_ERROR", e.message ?: "Gagal mencetak struk", null)
                }
            } finally {
                try {
                    socket?.close()
                } catch (_: Exception) {}
            }
        }.start()
    }
}
