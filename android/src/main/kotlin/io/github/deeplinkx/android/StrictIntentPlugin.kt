package io.github.deeplinkx.android

import android.app.Activity
import android.content.ActivityNotFoundException
import android.content.ComponentName
import android.content.Intent
import android.net.Uri
import android.os.Bundle
import android.provider.Settings
import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.embedding.engine.plugins.activity.ActivityAware
import io.flutter.embedding.engine.plugins.activity.ActivityPluginBinding
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel

/** Launches targeted intents without widening their package after a failed resolution. */
class StrictIntentPlugin : FlutterPlugin, ActivityAware, MethodChannel.MethodCallHandler {
    private var applicationId: String? = null
    private var activity: Activity? = null
    private var channel: MethodChannel? = null

    override fun onAttachedToEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        applicationId = binding.applicationContext.packageName
        channel = MethodChannel(binding.binaryMessenger, "io.github.deeplinkx/targeted_intents")
        channel?.setMethodCallHandler(this)
    }

    override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        channel?.setMethodCallHandler(null)
        channel = null
        applicationId = null
    }

    override fun onAttachedToActivity(binding: ActivityPluginBinding) { activity = binding.activity }
    override fun onDetachedFromActivity() { activity = null }
    override fun onReattachedToActivityForConfigChanges(binding: ActivityPluginBinding) = onAttachedToActivity(binding)
    override fun onDetachedFromActivityForConfigChanges() = onDetachedFromActivity()

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        if (call.method == "currentApplicationId") {
            result.success(applicationId)
            return
        }
        if (call.method != "launch" && call.method != "sendService") {
            result.notImplemented()
            return
        }
        val host = activity
        if (host == null) {
            result.error("no_activity", "No foreground activity", null)
            return
        }
        try {
            val target = requireNotNull(call.argument<String>("package")).also { require(it.isNotBlank()) }
            val action = when (val value = call.argument<String>("action")) {
                "action_view" -> Intent.ACTION_VIEW
                "action_voice" -> Intent.ACTION_VOICE_COMMAND
                "settings" -> Settings.ACTION_SETTINGS
                "action_location_source_settings" -> Settings.ACTION_LOCATION_SOURCE_SETTINGS
                "action_application_details_settings" -> Settings.ACTION_APPLICATION_DETAILS_SETTINGS
                else -> value
            }
            val intent = Intent(action).setPackage(target)
            call.argument<String>("component")?.let { intent.component = ComponentName(target, it) }
            call.argument<String>("category")?.let { intent.addCategory(it) }
            intent.setDataAndType(call.argument<String>("data")?.let(Uri::parse), call.argument<String>("type"))
            call.argument<List<Int>>("flags")?.forEach { intent.addFlags(it) }
            val extras = Bundle()
            call.argument<Map<String, Any?>>("extras")?.forEach { (key, value) -> putExtra(extras, key, value) }
            call.argument<Map<String, List<*>>>("arrays")?.forEach { (key, values) -> putArray(extras, key, values) }
            intent.putExtras(extras)
            if (call.method == "sendService") {
                if (host.startService(intent) == null) {
                    result.error("no_handler", "No service handles the targeted intent", null)
                    return
                }
            } else {
                host.startActivity(intent)
            }
            result.success(null)
        } catch (error: ActivityNotFoundException) {
            result.error("no_handler", "No activity handles the targeted intent", null)
        } catch (error: IllegalArgumentException) {
            result.error("invalid_input", "Unsupported intent argument", null)
        } catch (error: RuntimeException) {
            result.error("platform_error", error.javaClass.simpleName, null)
        }
    }

    private fun putExtra(bundle: Bundle, key: String, value: Any?) {
        when (value) {
            is String -> bundle.putString(key, value)
            is Boolean -> bundle.putBoolean(key, value)
            is Int -> bundle.putInt(key, value)
            is Long -> bundle.putLong(key, value)
            is Double -> bundle.putDouble(key, value)
            is ByteArray -> bundle.putByteArray(key, value)
            is IntArray -> bundle.putIntArray(key, value)
            is LongArray -> bundle.putLongArray(key, value)
            is DoubleArray -> bundle.putDoubleArray(key, value)
            is List<*> -> when {
                value.all { it is Int } -> bundle.putIntegerArrayList(key, ArrayList(value.filterIsInstance<Int>()))
                value.all { it is String } -> bundle.putStringArrayList(key, ArrayList(value.filterIsInstance<String>()))
                else -> throw IllegalArgumentException()
            }
            is Map<*, *> -> bundle.putBundle(key, Bundle().apply {
                value.forEach { (k, v) -> require(k is String); putExtra(this, k, v) }
            })
            else -> throw IllegalArgumentException()
        }
    }

    private fun putArray(bundle: Bundle, key: String, values: List<*>) {
        when {
            values.all { it is Boolean } -> bundle.putBooleanArray(key, values.filterIsInstance<Boolean>().toBooleanArray())
            values.all { it is Int } -> bundle.putIntArray(key, values.filterIsInstance<Int>().toIntArray())
            values.all { it is Long } -> bundle.putLongArray(key, values.filterIsInstance<Long>().toLongArray())
            values.all { it is Double } -> bundle.putDoubleArray(key, values.filterIsInstance<Double>().toDoubleArray())
            values.all { it is String } -> bundle.putStringArray(key, values.filterIsInstance<String>().toTypedArray())
            else -> throw IllegalArgumentException()
        }
    }
}
