package com.hsmsoftware.tripso

import android.content.ComponentName
import android.content.pm.PackageManager
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    // Aliases that could not be disabled yet because this session was
    // launched through them (disabling the launched component finishes
    // the running activity: wm_finish_activity / disabled-package).
    // They are disabled at the earliest safe moment - when the app
    // goes to the background (onStop) - so two launcher icons show
    // only while the app is in the foreground, not until the next
    // cold launch. Android offers no way to remove the launched
    // alias sooner without closing the app.
    private val pendingAliasCleanup = mutableListOf<String>()

    override fun onStop() {
        super.onStop()
        if (isChangingConfigurations || pendingAliasCleanup.isEmpty()) return
        val pm = packageManager
        for (alias in pendingAliasCleanup) {
            pm.setComponentEnabledSetting(
                ComponentName(packageName, packageName + alias),
                PackageManager.COMPONENT_ENABLED_STATE_DISABLED,
                PackageManager.DONT_KILL_APP,
            )
        }
        pendingAliasCleanup.clear()
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        // Owner-controlled seasonal icon (Ramadan/Eid/...): Hussein sets
        // the variant via Remote Config; the user never chooses it.
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "tripso/seasonal_icon")
            .setMethodCallHandler { call, result ->
                if (call.method == "setVariant") {
                    val variant = call.argument<String>("variant") ?: ""
                    val aliases = mapOf(
                        "" to ".MainActivityDefault",
                        "ramadan" to ".MainActivityRamadan",
                        "eid_fitr" to ".MainActivityEidFitr",
                        "eid_adha" to ".MainActivityEidAdha",
                    )
                    val target = aliases[variant] ?: ".MainActivityDefault"
                    val pm = packageManager
                    // Migration: older builds disabled MainActivity itself
                    // for seasonal variants; it must always stay enabled
                    // (aliases target it) or the app cannot launch.
                    pm.setComponentEnabledSetting(
                        ComponentName(packageName, packageName + ".MainActivity"),
                        PackageManager.COMPONENT_ENABLED_STATE_ENABLED,
                        PackageManager.DONT_KILL_APP,
                    )
                    // Enable the target first so a launcher entry always
                    // exists through the transition.
                    pm.setComponentEnabledSetting(
                        ComponentName(packageName, packageName + target),
                        PackageManager.COMPONENT_ENABLED_STATE_ENABLED,
                        PackageManager.DONT_KILL_APP,
                    )
                    // Disable the others - except the component this
                    // session was launched through: disabling it finishes
                    // the running activity. That one is queued and
                    // disabled in onStop, the moment the user leaves
                    // the app, so the duplicate icon never survives
                    // into the background.
                    val launched = componentName.className
                    pendingAliasCleanup.clear()
                    for ((_, alias) in aliases) {
                        if (alias == target) continue
                        if (packageName + alias == launched) {
                            pendingAliasCleanup.add(alias)
                            continue
                        }
                        pm.setComponentEnabledSetting(
                            ComponentName(packageName, packageName + alias),
                            PackageManager.COMPONENT_ENABLED_STATE_DISABLED,
                            PackageManager.DONT_KILL_APP,
                        )
                    }
                    result.success(true)
                } else {
                    result.notImplemented()
                }
            }
    }
}
