package com.tokona.app.tokona

import android.app.Notification
import android.content.Context
import android.service.notification.NotificationListenerService
import android.service.notification.StatusBarNotification
import android.util.Log
import org.json.JSONArray
import org.json.JSONObject

class ShopeeNotificationListener : NotificationListenerService() {

    companion object {
        const val PREFS_NAME = "tokona_notif_queue"
        const val KEY_QUEUE = "pending_events"

        var listenerCallback: ((packageName: String, title: String, text: String, subText: String, time: Long) -> Unit)? = null

        private val allowedKeywords = listOf(
            "shopee", "spx", "jne", "jnt", "sicepat", "anteraja", "ninja",
            "seabank", "bca", "mybca", "bri", "brimo", "mandiri", "livin",
            "bni", "bsi", "cimb", "octo", "permata", "jago", "bank",
            "dana", "gopay", "gojek", "ovo", "linkaja", "blu", "neobank", "qris"
        )

        fun drainQueue(context: Context): List<Map<String, Any>> {
            val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            val raw = prefs.getString(KEY_QUEUE, null) ?: return emptyList()
            prefs.edit().remove(KEY_QUEUE).apply()
            val result = mutableListOf<Map<String, Any>>()
            try {
                val arr = JSONArray(raw)
                for (i in 0 until arr.length()) {
                    val obj = arr.getJSONObject(i)
                    result.add(
                        mapOf(
                            "packageName" to obj.optString("packageName"),
                            "title" to obj.optString("title"),
                            "text" to obj.optString("text"),
                            "subText" to obj.optString("subText"),
                            "timestamp" to obj.optLong("timestamp")
                        )
                    )
                }
            } catch (e: Exception) {
                Log.e("TokonaNotif", "Drain error: ${e.message}")
            }
            return result
        }
    }

    override fun onNotificationPosted(sbn: StatusBarNotification?) {
        super.onNotificationPosted(sbn)
        if (sbn == null) return

        val pkg = (sbn.packageName ?: "").lowercase()
        if (allowedKeywords.none { pkg.contains(it) }) return

        val extras = sbn.notification?.extras ?: return
        val title = extras.getCharSequence(Notification.EXTRA_TITLE)?.toString() ?: ""
        val text = extras.getCharSequence(Notification.EXTRA_TEXT)?.toString() ?: ""
        val bigText = extras.getCharSequence(Notification.EXTRA_BIG_TEXT)?.toString() ?: ""
        val lines = extras.getCharSequenceArray(Notification.EXTRA_TEXT_LINES)
            ?.joinToString(" ") { it?.toString() ?: "" }
            ?: ""
        val mergedText = when {
            bigText.isNotBlank() -> bigText
            text.isNotBlank() -> text
            else -> lines
        }
        val subText = extras.getCharSequence(Notification.EXTRA_SUB_TEXT)?.toString() ?: ""
        val postTime = sbn.postTime
        val rawPkg = sbn.packageName ?: pkg

        Log.d("TokonaNotif", "Captured pkg=$rawPkg title=$title text=$mergedText")

        val cb = listenerCallback
        if (cb != null) {
            cb.invoke(rawPkg, title, mergedText, subText, postTime)
        } else {
            enqueueEvent(rawPkg, title, mergedText, subText, postTime)
        }
    }

    private fun enqueueEvent(pkg: String, title: String, text: String, subText: String, time: Long) {
        try {
            val prefs = getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            val arr = try {
                JSONArray(prefs.getString(KEY_QUEUE, "[]"))
            } catch (_: Exception) {
                JSONArray()
            }
            val obj = JSONObject().apply {
                put("packageName", pkg)
                put("title", title)
                put("text", text)
                put("subText", subText)
                put("timestamp", time)
            }
            arr.put(obj)
            val trimmed = JSONArray()
            val start = (arr.length() - 30).coerceAtLeast(0)
            for (i in start until arr.length()) {
                trimmed.put(arr.get(i))
            }
            prefs.edit().putString(KEY_QUEUE, trimmed.toString()).apply()
        } catch (e: Exception) {
            Log.e("TokonaNotif", "Enqueue error: ${e.message}")
        }
    }
}
