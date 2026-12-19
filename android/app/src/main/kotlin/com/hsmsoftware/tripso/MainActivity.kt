package com.hsmsoftware.tripso

import android.content.ComponentName
import android.content.Context
import android.content.pm.PackageManager
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.embedding.engine.FlutterEngineCache
import io.flutter.plugin.common.MethodChannel
import java.lang.ref.WeakReference

class MainActivity : FlutterActivity() {
    // The Flutter engine is cached and survives this activity.
    //
    // Why: a seasonal icon switch must (1) leave exactly ONE launcher
    // icon and (2) resume in the same place. Android finishes the
    // running activity when the alias it was launched through is
    // disabled (wm_destroy_activity / disabled-package) - even with
    // PackageManager.DONT_KILL_APP, which only spares the process,
    // not the activity. So the launched alias is disabled in onStop
    // (the moment the user leaves; the duplicate icon is never seen
    // on the launcher), Android recreates the activity, and the
    // cached engine reattaches with the Dart navigation state
    // intact - the user resumes on the same screen. If Android
    // kills the whole process meanwhile, the next launch is a
    // normal cold start, like any other app.
    // provideFlutterEngine (not getCachedEngineId, which throws when
    // the cache is empty on first launch): reuse the retained
    // engine if present, otherwise create and cache one.
    override fun provideFlutterEngine(context: Context): FlutterEngine {
        val cache = FlutterEngineCache.getInstance()
        return cache.get(ENGINE_ID) ?: FlutterEngine(context).also {
            cache.put(ENGINE_ID, it)
        }
    }

    override fun shouldDestroyEngineWithHost(): Boolean = false

    override fun onStop() {
        super.onStop()
        if (isChangingConfigurations) return
        val aliases = synchronized(pendingAliasCleanup) {
            val copy = pendingAliasCleanup.toList()
            pendingAliasCleanup.clear()
            copy
        }
        val pm = packageManager
        for (alias in aliases) {
            pm.setComponentEnabledSetting(
                ComponentName(packageName, packageName + alias),
                PackageManager.COMPONENT_ENABLED_STATE_DISABLED,
                PackageManager.DONT_KILL_APP,
            )
        }
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        // Always point the seasonal handler at the live activity;
        // the engine (and its channel handler) outlives activities.
        currentActivity = WeakReference(this)
        // Plugins + channel register once per engine instance.
        // Re-registering on every activity recreate would duplicate
        // plugin instances on the cached engine.
        if (configuredEngine === flutterEngine) return
        configuredEngine = flutterEngine
        super.configureFlutterEngine(flutterEngine)
        val appContext = applicationContext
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
                    val pm = appContext.packageManager
                    val pkg = appContext.packageName
                    // Migration: older builds disabled MainActivity itself
                    // for seasonal variants; it must always stay enabled
                    // (aliases target it) or the app cannot launch.
                    pm.setComponentEnabledSetting(
                        ComponentName(pkg, pkg + ".MainActivity"),
                        PackageManager.COMPONENT_ENABLED_STATE_ENABLED,
                        PackageManager.DONT_KILL_APP,
                    )
                    // Enable the target first so a launcher entry always
                    // exists through the transition.
                    pm.setComponentEnabledSetting(
                        ComponentName(pkg, pkg + target),
                        PackageManager.COMPONENT_ENABLED_STATE_ENABLED,
                        PackageManager.DONT_KILL_APP,
                    )
                    // Disable the others immediately, except the
                    // component this session was launched through:
                    // disabling it finishes the running activity.
                    // That one is queued and disabled in onStop, the
                    // moment the user leaves the app, so the
                    // duplicate icon never appears on the launcher
                    // and the cached engine resumes the same screen.
                    val launched = currentActivity?.get()?.componentName?.className
                    synchronized(pendingAliasCleanup) {
                        pendingAliasCleanup.clear()
                        for ((_, alias) in aliases) {
                            if (alias == target) continue
                            if (pkg + alias == launched) {
                                pendingAliasCleanup.add(alias)
                                continue
                            }
                            pm.setComponentEnabledSetting(
                                ComponentName(pkg, pkg + alias),
                                PackageManager.COMPONENT_ENABLED_STATE_DISABLED,
                                PackageManager.DONT_KILL_APP,
                            )
                        }
                    }
                    result.success(true)
                } else {
                    result.notImplemented()
                }
            }
    }

    companion object {
        private const val ENGINE_ID = "tripso_main_engine"

        // Aliases that could not be disabled yet because this session
        // was launched through them. Companion-level: the queue must
        // survive activity recreation (cached engine), and onStop of
        // whichever activity instance is live drains it.
        private val pendingAliasCleanup = mutableListOf<String>()

        @Volatile
        private var configuredEngine: FlutterEngine? = null

        @Volatile
        private var currentActivity: WeakReference<MainActivity>? = null
    }
}
