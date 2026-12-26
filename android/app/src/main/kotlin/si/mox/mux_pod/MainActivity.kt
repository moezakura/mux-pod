package si.mox.mux_pod

import android.content.Context
import android.content.Intent
import android.os.PowerManager
import android.provider.Settings
import android.graphics.Color
import android.view.View
import android.view.ViewGroup.LayoutParams
import android.view.WindowManager
import androidx.core.view.ViewCompat
import androidx.core.view.WindowInsetsCompat
import com.pravera.flutter_foreground_task.service.ForegroundService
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
    private var ultraDim = 0
    private var resumed = false
    private var dimLayer: View? = null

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
            } else if (call.method == "setUltraDim") {
                ultraDim = (call.arguments as Int).coerceIn(0, 80)
                if (ultraDim > 0 && dimLayer == null) {
                    dimLayer = View(this).apply {
                        visibility = View.GONE
                        importantForAccessibility = View.IMPORTANT_FOR_ACCESSIBILITY_NO
                        addContentView(
                            this,
                            LayoutParams(LayoutParams.MATCH_PARENT, LayoutParams.MATCH_PARENT),
                        )
                    }
                    val content = findViewById<View>(android.R.id.content)
                    ViewCompat.setOnApplyWindowInsetsListener(content) { _, insets ->
                        updateUltra(insets)
                        insets
                    }
                    ViewCompat.requestApplyInsets(content)
                }
                dimLayer?.setBackgroundColor(Color.argb(255 * ultraDim / 100, 0, 0, 0))
                updateUltra()
                result.success(null)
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

    override fun onResume() {
        super.onResume()
        resumed = true
        updateUltra()
    }

    override fun onPause() {
        resumed = false
        updateUltra()
        super.onPause()
    }

    override fun onWindowFocusChanged(hasFocus: Boolean) {
        super.onWindowFocusChanged(hasFocus)
        updateUltra()
    }

    private fun updateUltra(insets: WindowInsetsCompat? = null) {
        val layer = dimLayer ?: return
        val current = insets ?: ViewCompat.getRootWindowInsets(window.decorView)
        // The IME and system shade have their own surfaces and cannot be dimmed here.
        val active = ultraDim > 0 && resumed && hasWindowFocus() &&
            current?.isVisible(WindowInsetsCompat.Type.ime()) == false
        if (active == (layer.visibility == View.VISIBLE)) return
        layer.visibility = if (active) View.VISIBLE else View.GONE
        // 0.39 cleared the OnePlus 13 LTPO threshold; other panels may differ.
        val level = if (active) 0.39f else WindowManager.LayoutParams.BRIGHTNESS_OVERRIDE_NONE
        val params = window.attributes
        if (params.screenBrightness != level) {
            params.screenBrightness = level
            window.attributes = params
        }
    }

    override fun onDestroy() {
        if (isFinishing) {
            // stopWithTask may already have stopped the service. The plugin's
            // stop command would start a new foreground service in that case.
            stopService(Intent(this, ForegroundService::class.java))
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
