package com.mohamed.masrofat

import android.content.ComponentName
import android.content.pm.PackageManager
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private val channelName = "masrofat/icon"

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channelName)
            .setMethodCallHandler { call, result ->
                if (call.method == "setIcon") {
                    val alias = call.argument<String>("alias") ?: "default"
                    try {
                        setIconAlias(alias)
                        result.success(true)
                    } catch (e: Exception) {
                        result.error("ICON_ERROR", e.message, null)
                    }
                } else {
                    result.notImplemented()
                }
            }
    }

    private fun setIconAlias(alias: String) {
        val pm = packageManager
        val components = mapOf(
            "default" to ComponentName(this, "com.mohamed.masrofat.MainActivity"),
            "blue" to ComponentName(this, "com.mohamed.masrofat.MainActivityBlue"),
            "purple" to ComponentName(this, "com.mohamed.masrofat.MainActivityPurple"),
            "orange" to ComponentName(this, "com.mohamed.masrofat.MainActivityOrange")
        )
        for ((key, component) in components) {
            val state = if (key == alias) {
                PackageManager.COMPONENT_ENABLED_STATE_ENABLED
            } else {
                PackageManager.COMPONENT_ENABLED_STATE_DISABLED
            }
            pm.setComponentEnabledSetting(component, state, PackageManager.DONT_KILL_APP)
        }
    }
}
