package si.mox.mux_pod

import android.content.Context
import android.content.Intent
import android.os.PowerManager
import android.provider.Settings
import com.pravera.flutter_foreground_task.service.ForegroundServiceManager
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import si.mox.mux_pod.updater.UpdaterPlugin

class MainActivity : FlutterActivity() {
    private val channelName = "com.muxpod.app/deeplink"
    private val bellChannelName = "com.muxpod.app/bell_notifications"
    private val powerChannelName = "com.muxpod.app/power_state"
    private var methodChannel: MethodChannel? = null
    private var bellChannel: MethodChannel? = null
    private var powerChannel: MethodChannel? = null
    private var bellNotifications: BellNotifications? = null
    private var bellTapReady = false
    private var pendingBellTap: Map<String, String>? = null
    private var initialLink: String? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        flutterEngine.plugins.add(UpdaterPlugin())

        bellNotifications = BellNotifications(applicationContext)

        methodChannel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channelName)
        methodChannel?.setMethodCallHandler { call, result ->
            if (call.method == "getInitialLink") {
                result.success(initialLink)
                initialLink = null
            } else {
                result.notImplemented()
            }
        }

        bellChannel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, bellChannelName)
        bellChannel?.setMethodCallHandler { call, result ->
            if (call.method == "getInitialTap") {
                bellTapReady = true
                val tap = pendingBellTap
                pendingBellTap = null
                result.success(tap)
            } else {
                val notifications = bellNotifications
                if (notifications == null) {
                    result.notImplemented()
                } else {
                    notifications.onMethodCall(call, result)
                }
            }
        }

        powerChannel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, powerChannelName)
        powerChannel?.setMethodCallHandler { call, result ->
            if (call.method == "shouldReduceMotion") {
                result.success(shouldReduceMotion())
            } else {
                result.notImplemented()
            }
        }

        bellNotifications?.tapFromIntent(intent)?.let {
            pendingBellTap = it
            setIntent(Intent(Intent.ACTION_MAIN))
        }

        // コールドスタート時のインテントを処理
        initialLink = intent?.data?.toString()
    }

    override fun onDestroy() {
        // Flutter can tear down the engine before Dart finishes async cleanup.
        if (isFinishing) {
            val service = ForegroundServiceManager()
            if (service.isRunningService()) service.stop(applicationContext)
        }
        super.onDestroy()
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        val tap = bellNotifications?.tapFromIntent(intent)
        if (tap != null) {
            setIntent(Intent(Intent.ACTION_MAIN))
            deliverBellTap(tap)
            return
        }
        setIntent(intent)
        // ホットリンク（アプリが既に起動中）
        val uri = intent.data?.toString()
        if (uri != null) {
            methodChannel?.invokeMethod("onDeepLink", uri)
        }
    }

    private fun shouldReduceMotion(): Boolean {
        val powerManager = getSystemService(Context.POWER_SERVICE) as? PowerManager
        if (powerManager?.isPowerSaveMode == true) return true
        val scale = Settings.Global.getFloat(
            contentResolver,
            Settings.Global.ANIMATOR_DURATION_SCALE,
            1f,
        )
        return scale == 0f
    }

    private fun deliverBellTap(tap: Map<String, String>) {
        val channel = bellChannel
        if (bellTapReady && channel != null) {
            channel.invokeMethod("onTap", tap)
        } else {
            pendingBellTap = tap
        }
    }
}
