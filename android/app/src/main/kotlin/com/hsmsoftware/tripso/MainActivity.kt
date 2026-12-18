package com.hsmsoftware.tripso

import android.content.ComponentName
import android.content.pm.PackageManager
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        // Owner-controlled seasonal icon (Ramadan/Eid/...): Hussein sets
        // the variant via Remote Config; the user never chooses it.
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "tripso/seasonal_icon")
            .setMethodCallHandler { call, result ->
                if (call.method == "setVariant") {
                    val variant = call.argument<String>("variant") ?: ""
                    val aliases = mapOf(
                        "ramadan" to ".MainActivityRamadan",
                        "eid_fitr" to ".MainActivityEidFitr",
                        "eid_adha" to ".MainActivityEidAdha",
                    )
                    val pm = packageManager
                    for ((id, alias) in aliases) {
                        pm.setComponentEnabledSetting(
                            ComponentName(packageName, packageName + alias),
                            if (id == variant) PackageManager.COMPONENT_ENABLED_STATE_ENABLED
                            else PackageManager.COMPONENT_ENABLED_STATE_DISABLED,
                            PackageManager.DONT_KILL_APP,
                        )
                    }
                    // Original launcher entry stays enabled only when no
                    // seasonal variant is active, so one icon shows.
                    pm.setComponentEnabledSetting(
                        ComponentName(packageName, packageName + ".MainActivity"),
                        if (variant.isEmpty()) PackageManager.COMPONENT_ENABLED_STATE_ENABLED
                        else PackageManager.COMPONENT_ENABLED_STATE_DISABLED,
                        PackageManager.DONT_KILL_APP,
                    )
                    result.success(true)
                } else {
                    result.notImplemented()
                }
            }
    }
}
