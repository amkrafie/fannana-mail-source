package com.linagora.android.tmail

import android.content.ComponentName
import android.content.Context
import android.content.pm.PackageManager
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

/* Switches the home-screen icon (owner, 2026-10-27: «Can we add all those
   icons as choices», with colours; the picker is AppIconView in Dart).

   Each icon is an activity-alias of MainActivity named `.Icon_<mark>_<colour>`
   (AndroidManifest.xml, written by branding/make_app_icons.py), and only the
   enabled alias shows on the home screen. Dart sends the icon ids, so this
   file holds no list of its own:
   - get(icons, defaultIcon) -> the id on the home screen, or the one waiting
     to be applied;
   - set(icon, icons, defaultIcon) -> keeps the choice and answers
     { pending: true }; applyPending, from MainActivity.onStop, enables that
     alias and then disables the others, so there is never a moment with no
     launcher entry.
   Why it waits for the background: disabling the alias the app was opened
   from can close the app on some phones and launchers, even with
   DONT_KILL_APP (review of #3). The launcher can take a few seconds to show
   the new icon, and some drop a shortcut pinned with the old one. */
class AppIconChannel(private val context: Context) {
    private val channel = "net.fannana.mail/app_icon"

    fun register(flutterEngine: FlutterEngine) {
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channel).setMethodCallHandler { call, result ->
            try {
                val icons = call.argument<List<String>>("icons") ?: emptyList()
                val defaultIcon = call.argument<String>("defaultIcon") ?: ""
                when (call.method) {
                    "supported" -> result.success(true)
                    "get" -> result.success(prefs(context).getString(PENDING, null)?.takeIf { it in icons }
                        ?: icons.firstOrNull { isEnabled(context, it, defaultIcon) } ?: defaultIcon)
                    "set" -> {
                        val icon = call.argument<String>("icon")
                        if (icon == null || icon !in icons) {
                            result.error("UnknownIcon", "No such icon: $icon", null)
                        } else {
                            prefs(context).edit()
                                .putString(PENDING, icon)
                                .putString(ICONS, icons.joinToString(","))
                                .putString(DEFAULT, defaultIcon)
                                .apply()
                            result.success(mapOf("pending" to true))
                        }
                    }
                    else -> result.notImplemented()
                }
            } catch (exception: Throwable) {
                result.error("UnknownError", exception.message, null)
            }
        }
    }

    companion object {
        private const val PREFS = "app_icon"
        private const val PENDING = "pending"
        private const val ICONS = "icons"
        private const val DEFAULT = "default"

        private fun prefs(context: Context) = context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)

        /* Puts the icon she picked on the home screen, once she has left the
           app (MainActivity.onStop). Nothing waiting: nothing to do. */
        fun applyPending(context: Context) {
            val prefs = prefs(context)
            val icon = prefs.getString(PENDING, null) ?: return
            val icons = prefs.getString(ICONS, "")!!.split(",").filter { it.isNotEmpty() }
            val defaultIcon = prefs.getString(DEFAULT, "")!!
            try {
                if (icon in icons) setIcon(context, icon, icons, defaultIcon)
            } finally {
                prefs.edit().remove(PENDING).apply()
            }
        }

        /* `.Icon_case_plum` for 'case-plum', in the manifest's namespace (this
           class's package), which differs from the application id. */
        private fun component(context: Context, icon: String) =
            ComponentName(context, "${AppIconChannel::class.java.name.substringBeforeLast('.')}.Icon_${icon.replace('-', '_')}")

        private fun isEnabled(context: Context, icon: String, defaultIcon: String): Boolean =
            when (context.packageManager.getComponentEnabledSetting(component(context, icon))) {
                PackageManager.COMPONENT_ENABLED_STATE_ENABLED -> true
                PackageManager.COMPONENT_ENABLED_STATE_DISABLED -> false
                // Never switched: the manifest's own value, true only for the default.
                else -> icon == defaultIcon
            }

        private fun setIcon(context: Context, icon: String, icons: List<String>, defaultIcon: String) {
            val pm = context.packageManager
            pm.setComponentEnabledSetting(component(context, icon), PackageManager.COMPONENT_ENABLED_STATE_ENABLED, PackageManager.DONT_KILL_APP)
            for (other in icons) {
                if (other != icon && isEnabled(context, other, defaultIcon)) {
                    pm.setComponentEnabledSetting(component(context, other), PackageManager.COMPONENT_ENABLED_STATE_DISABLED, PackageManager.DONT_KILL_APP)
                }
            }
        }
    }
}
