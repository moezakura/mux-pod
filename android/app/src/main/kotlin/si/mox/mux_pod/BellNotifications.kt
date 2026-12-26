package si.mox.mux_pod

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.os.Build
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.security.MessageDigest
import java.util.Locale
import java.util.UUID

class BellNotifications(private val context: Context) {
    private val prefs = context.getSharedPreferences("bell_notifications", Context.MODE_PRIVATE)
    private val manager = context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager

    fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        if (call.method == "available") {
            ensureChannel()
            val appEnabled = Build.VERSION.SDK_INT < Build.VERSION_CODES.N || manager.areNotificationsEnabled()
            val channelEnabled = Build.VERSION.SDK_INT < Build.VERSION_CODES.O ||
                manager.getNotificationChannel(CHANNEL_ID)?.importance != NotificationManager.IMPORTANCE_NONE
            result.success(appEnabled && channelEnabled)
            return
        }
        if (call.method != "show") {
            result.notImplemented()
            return
        }
        val args = call.arguments as? Map<*, *>
        val connectionId = args?.get("connectionId") as? String
        val sessionId = args?.get("sessionId") as? String
        val windowId = args?.get("windowId") as? String
        val title = args?.get("title") as? String
        val body = args?.get("body") as? String
        if (connectionId == null || sessionId == null || windowId == null || title == null || body == null) {
            result.error("invalid_arguments", "Expected string arguments", null)
            return
        }
        try {
            show(connectionId, sessionId, windowId, title, body)
            result.success(null)
        } catch (e: SecurityException) {
            result.error("permission_denied", e.message, null)
        }
    }

    private fun show(connectionId: String, sessionId: String, windowId: String, title: String, body: String) {
        if (connectionId.isEmpty() || sessionId.isEmpty() || windowId.isEmpty() || title.isBlank() || body.isBlank()) {
            return
        }
        ensureChannel()
        val key = windowKey(connectionId, sessionId, windowId)
        val token = UUID.randomUUID().toString()
        prefs.edit().putString(tokenKey(key.tag), token).apply()
        val tapIntent = Intent(context, MainActivity::class.java).apply {
            action = ACTION_TAP
            addCategory(key.tag)
            addFlags(Intent.FLAG_ACTIVITY_SINGLE_TOP or Intent.FLAG_ACTIVITY_CLEAR_TOP)
            putExtra(EXTRA_CONNECTION_ID, connectionId)
            putExtra(EXTRA_SESSION_ID, sessionId)
            putExtra(EXTRA_WINDOW_ID, windowId)
            putExtra(EXTRA_TOKEN, token)
        }
        val pendingFlags = PendingIntent.FLAG_UPDATE_CURRENT or if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
            PendingIntent.FLAG_IMMUTABLE
        } else {
            0
        }
        val pendingIntent = PendingIntent.getActivity(context, key.requestCode, tapIntent, pendingFlags)
        val builder = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            Notification.Builder(context, CHANNEL_ID)
        } else {
            legacyBuilder()
        }
        val notification = builder
            .setSmallIcon(R.drawable.ic_bell)
            .setContentTitle(title)
            .setContentText(body)
            .setContentIntent(pendingIntent)
            .setAutoCancel(true)
            .build()
        manager.notify(key.tag, 0, notification)
    }

    fun tapFromIntent(intent: Intent?): Map<String, String>? {
        if (intent == null || intent.action != ACTION_TAP) return null
        if (intent.component?.packageName != context.packageName) return null
        if (intent.component?.className != MainActivity::class.java.name) return null
        val connectionId = intent.getStringExtra(EXTRA_CONNECTION_ID)
        val sessionId = intent.getStringExtra(EXTRA_SESSION_ID)
        val windowId = intent.getStringExtra(EXTRA_WINDOW_ID)
        val token = intent.getStringExtra(EXTRA_TOKEN)
        if (connectionId.isNullOrEmpty() || sessionId.isNullOrEmpty() || windowId.isNullOrEmpty() || token.isNullOrEmpty()) {
            return null
        }
        val key = windowKey(connectionId, sessionId, windowId)
        val expected = prefs.getString(tokenKey(key.tag), null) ?: return null
        if (!MessageDigest.isEqual(token.toByteArray(Charsets.UTF_8), expected.toByteArray(Charsets.UTF_8))) {
            return null
        }
        prefs.edit().remove(tokenKey(key.tag)).apply()
        return mapOf(
            "connectionId" to connectionId,
            "sessionId" to sessionId,
            "windowId" to windowId,
        )
    }

    @Suppress("DEPRECATION")
    private fun legacyBuilder(): Notification.Builder =
        Notification.Builder(context).setPriority(Notification.PRIORITY_HIGH)

    private fun ensureChannel() {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return
        if (manager.getNotificationChannel(CHANNEL_ID) != null) return
        val channel = NotificationChannel(
            CHANNEL_ID,
            context.getString(R.string.bell_channel_name),
            NotificationManager.IMPORTANCE_HIGH,
        )
        manager.createNotificationChannel(channel)
    }

    private fun windowKey(connectionId: String, sessionId: String, windowId: String): WindowKey {
        val digest = MessageDigest.getInstance("SHA-256")
            .digest("$connectionId\u0000$sessionId\u0000$windowId".toByteArray(Charsets.UTF_8))
        val tag = digest.joinToString("") { String.format(Locale.ROOT, "%02x", it) }
        val requestCode = ((digest[0].toInt() and 0xff) shl 24) or
            ((digest[1].toInt() and 0xff) shl 16) or
            ((digest[2].toInt() and 0xff) shl 8) or
            (digest[3].toInt() and 0xff)
        return WindowKey(tag, requestCode)
    }

    private fun tokenKey(tag: String) = "tap_token_$tag"

    private data class WindowKey(val tag: String, val requestCode: Int)

    companion object {
        private const val CHANNEL_ID = "muxpod_tmux_bells"
        private const val ACTION_TAP = "si.mox.mux_pod.action.BELL_TAP"
        private const val EXTRA_CONNECTION_ID = "connectionId"
        private const val EXTRA_SESSION_ID = "sessionId"
        private const val EXTRA_WINDOW_ID = "windowId"
        private const val EXTRA_TOKEN = "tapToken"
    }
}
