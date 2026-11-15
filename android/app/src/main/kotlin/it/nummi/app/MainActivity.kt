package it.nummi.app

import android.app.AlertDialog
import android.content.pm.ApplicationInfo
import android.content.pm.PackageManager
import android.hardware.biometrics.BiometricPrompt
import android.hardware.fingerprint.FingerprintManager
import android.os.Build
import android.os.Bundle
import android.os.CancellationSignal
import android.view.Gravity
import android.view.WindowManager
import android.widget.LinearLayout
import android.widget.TextView
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

/**
 * Fingerprint handled directly with Android's own APIs: on some Android 7/8 phones (e.g. Xiaomi
 * Redmi 4X) the support library used by plugins reports "no hardware" although a sensor and
 * enrolled fingerprints exist, so neither the check nor the prompt worked.
 */
class MainActivity : FlutterFragmentActivity() {
    private var cancel: CancellationSignal? = null

    override fun onCreate(savedInstanceState: Bundle?) {
        // Block screenshots and hide the content in the recent-apps preview.
        // Only debug (test) builds skip it, so the builder can check the screens.
        val debuggable = (applicationInfo.flags and ApplicationInfo.FLAG_DEBUGGABLE) != 0
        if (!debuggable) {
            window.setFlags(WindowManager.LayoutParams.FLAG_SECURE, WindowManager.LayoutParams.FLAG_SECURE)
        }
        super.onCreate(savedInstanceState)
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "nummi/fingerprint").setMethodCallHandler { call, result ->
            when (call.method) {
                "status" -> result.success(status())
                "authenticate" -> authenticate(
                    PromptText(
                        call.argument<String>("title") ?: "Nummi",
                        call.argument<String>("subtitle") ?: "",
                        call.argument<String>("cancel") ?: "PIN",
                        call.argument<String>("retry") ?: "",
                    ),
                    result,
                )
                else -> result.notImplemented()
            }
        }
    }

    @Suppress("DEPRECATION")
    private fun fingerprintManager(): FingerprintManager? =
        if (Build.VERSION.SDK_INT >= 23 && packageManager.hasSystemFeature(PackageManager.FEATURE_FINGERPRINT))
            getSystemService(FingerprintManager::class.java) else null

    @Suppress("DEPRECATION")
    private fun status(): Map<String, Boolean> {
        var hardware = false
        var enrolled = false
        try {
            val fm = fingerprintManager()
            if (fm != null) {
                hardware = fm.isHardwareDetected
                enrolled = fm.hasEnrolledFingerprints()
            }
        } catch (e: Exception) {
            // keep false
        }
        return mapOf("hardware" to hardware, "enrolled" to enrolled)
    }

    /** Texts of the fingerprint prompt, in the app language (sent by the Dart side). */
    private data class PromptText(val title: String, val subtitle: String, val cancel: String, val retry: String)

    /** Replies true when a fingerprint was recognised, false when cancelled or failed. */
    private fun authenticate(prompt: PromptText, result: MethodChannel.Result) {
        var replied = false
        fun reply(ok: Boolean) {
            if (!replied) {
                replied = true
                result.success(ok)
            }
        }
        cancel?.cancel()
        val signal = CancellationSignal()
        cancel = signal

        if (Build.VERSION.SDK_INT >= 28) {
            // Android 9+: the system fingerprint / biometric sheet.
            val sheet = BiometricPrompt.Builder(this)
                .setTitle(prompt.title)
                .setSubtitle(prompt.subtitle)
                .setNegativeButton(prompt.cancel, mainExecutor) { _, _ -> reply(false) }
                .build()
            sheet.authenticate(signal, mainExecutor, object : BiometricPrompt.AuthenticationCallback() {
                override fun onAuthenticationSucceeded(r: BiometricPrompt.AuthenticationResult?) = reply(true)
                override fun onAuthenticationError(code: Int, msg: CharSequence?) = reply(false)
            })
            return
        }

        // Android 6-8: our own small dialog over FingerprintManager.
        @Suppress("DEPRECATION")
        val fm = fingerprintManager()
        if (fm == null) {
            reply(false)
            return
        }
        val message = TextView(this).apply {
            text = prompt.subtitle
            textSize = 16f
            gravity = Gravity.CENTER
            setPadding(0, 24, 0, 8)
        }
        val icon = TextView(this).apply {
            text = "☝"
            textSize = 44f
            gravity = Gravity.CENTER
        }
        val box = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            setPadding(48, 32, 48, 8)
            addView(icon)
            addView(message)
        }
        val dialog = AlertDialog.Builder(this)
            .setTitle(prompt.title)
            .setView(box)
            .setNegativeButton(prompt.cancel) { _, _ ->
                signal.cancel()
                reply(false)
            }
            .setOnCancelListener {
                signal.cancel()
                reply(false)
            }
            .create()
        dialog.show()
        @Suppress("DEPRECATION")
        fm.authenticate(null, signal, 0, object : FingerprintManager.AuthenticationCallback() {
            override fun onAuthenticationSucceeded(r: FingerprintManager.AuthenticationResult?) {
                dialog.dismiss()
                reply(true)
            }

            override fun onAuthenticationFailed() {
                message.text = prompt.retry
            }

            override fun onAuthenticationHelp(code: Int, help: CharSequence?) {
                if (help != null) message.text = help
            }

            override fun onAuthenticationError(code: Int, err: CharSequence?) {
                if (dialog.isShowing) dialog.dismiss()
                reply(false)
            }
        }, null)
    }

    override fun onPause() {
        // never leave the sensor listening in background (Android 6-8 dialog only; the
        // Android 9+ system sheet manages itself)
        if (Build.VERSION.SDK_INT < 28) {
            cancel?.cancel()
            cancel = null
        }
        super.onPause()
    }
}
