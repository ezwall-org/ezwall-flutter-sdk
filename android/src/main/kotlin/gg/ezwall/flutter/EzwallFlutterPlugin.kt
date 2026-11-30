package gg.ezwall.flutter

import android.app.Activity
import android.os.Handler
import android.os.Looper
import gg.ezwall.sdk.Ezwall
import gg.ezwall.sdk.EzwallError
import gg.ezwall.sdk.EzwallListener
import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.embedding.engine.plugins.activity.ActivityAware
import io.flutter.embedding.engine.plugins.activity.ActivityPluginBinding
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import io.flutter.plugin.common.MethodChannel.MethodCallHandler
import io.flutter.plugin.common.MethodChannel.Result

class EzwallFlutterPlugin : FlutterPlugin, MethodCallHandler, ActivityAware {
    private var channel: MethodChannel? = null
    private var activity: Activity? = null
    private val mainHandler = Handler(Looper.getMainLooper())

    override fun onAttachedToEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        val methodChannel = MethodChannel(binding.binaryMessenger, CHANNEL_NAME)
        methodChannel.setMethodCallHandler(this)
        channel = methodChannel
    }

    override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        channel?.setMethodCallHandler(null)
        channel = null
    }

    override fun onAttachedToActivity(binding: ActivityPluginBinding) {
        activity = binding.activity
    }

    override fun onDetachedFromActivityForConfigChanges() {
        activity = null
    }

    override fun onReattachedToActivityForConfigChanges(binding: ActivityPluginBinding) {
        activity = binding.activity
    }

    override fun onDetachedFromActivity() {
        activity = null
    }

    override fun onMethodCall(call: MethodCall, result: Result) {
        when (call.method) {
            "configure" -> handleConfigure(call, result)
            "showOfferwall" -> handleShowOfferwall(call, result)
            "showOfferwallWithSessionUrl" -> handleShowOfferwallWithSessionUrl(call, result)
            else -> result.notImplemented()
        }
    }

    private fun handleConfigure(call: MethodCall, result: Result) {
        val baseUrl = call.argument<String>("baseUrl")
        val collectGaid = call.argument<Boolean>("collectGaid") ?: true
        try {
            Ezwall.configure(EzwallFlutterMapper.buildConfig(baseUrl, collectGaid))
            result.success(null)
        } catch (error: IllegalArgumentException) {
            result.error("INVALID_CONFIG", error.message ?: "Invalid Ezwall configuration.", null)
        }
    }

    private fun handleShowOfferwall(call: MethodCall, result: Result) {
        val hostActivity = activity
        if (hostActivity == null) {
            result.error("INVALID_PARAMETERS", "Android Activity is not attached.", null)
            return
        }
        val placementId = call.argument<String>("placementId").orEmpty()
        val externalUserId = call.argument<String>("externalUserId").orEmpty()
        val options = EzwallFlutterMapper.buildOptions(
            viewName = call.argument<String>("view"),
            subId1 = call.argument<String>("subId1"),
            subId2 = call.argument<String>("subId2"),
            subId3 = call.argument<String>("subId3"),
        )
        val listener = createListener()
        hostActivity.runOnUiThread {
            Ezwall.showOfferwall(hostActivity, placementId, externalUserId, options, listener)
        }
        result.success(null)
    }

    private fun handleShowOfferwallWithSessionUrl(call: MethodCall, result: Result) {
        val hostActivity = activity
        if (hostActivity == null) {
            result.error("INVALID_PARAMETERS", "Android Activity is not attached.", null)
            return
        }
        val sessionUrl = call.argument<String>("sessionUrl").orEmpty()
        val listener = createListener()
        hostActivity.runOnUiThread {
            Ezwall.showOfferwallWithSessionUrl(hostActivity, sessionUrl, listener)
        }
        result.success(null)
    }

    private fun createListener(): EzwallListener = object : EzwallListener {
        override fun onOpened() {
            mainHandler.post {
                channel?.invokeMethod("onOpened", null)
            }
        }

        override fun onClosed() {
            mainHandler.post {
                channel?.invokeMethod("onClosed", null)
            }
        }

        override fun onError(error: EzwallError) {
            val payload = mapOf(
                "code" to error.code.name,
                "message" to error.message,
            )
            mainHandler.post {
                channel?.invokeMethod("onError", payload)
            }
        }
    }

    companion object {
        private const val CHANNEL_NAME = "gg.ezwall.sdk/methods"
    }
}
