package com.zzan.zzan

import android.content.Context
import android.os.Build
import android.os.VibrationEffect
import android.os.Vibrator
import android.os.VibratorManager
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import kotlin.math.roundToInt

class MainActivity : FlutterActivity() {
    @Suppress("DEPRECATION")
    private val vibrator: Vibrator
        get() = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            (getSystemService(Context.VIBRATOR_MANAGER_SERVICE) as VibratorManager).defaultVibrator
        } else {
            getSystemService(Context.VIBRATOR_SERVICE) as Vibrator
        }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "com.zzan/feedback")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "stop" -> { vibrator.cancel(); result.success(null) }
                    "play" -> {
                        val strength = (call.argument<Double>("strength") ?: 1.0).coerceIn(0.0, 1.0)
                        val kind = call.argument<String>("kind") ?: "tap"
                        if (!vibrator.hasVibrator() || strength == 0.0) {
                            result.success(true)
                        } else {
                            try { play(kind, strength); result.success(true) }
                            catch (_: Exception) { result.success(false) }
                        }
                    }
                    else -> result.notImplemented()
                }
            }
    }

    @Suppress("DEPRECATION")
    private fun play(kind: String, strength: Double) {
        val (timing, amplitudes) = when (kind) {
            "tick" -> longArrayOf(0, 9) to intArrayOf(0, 55)
            "impact" -> longArrayOf(0, 42) to intArrayOf(0, 220)
            "correct" -> longArrayOf(0, 24, 35, 46) to intArrayOf(0, 110, 0, 185)
            "wrong" -> longArrayOf(0, 65, 35, 55) to intArrayOf(0, 220, 0, 140)
            "countdown" -> longArrayOf(0, 29) to intArrayOf(0, 135)
            "heartbeat" -> longArrayOf(0, 38, 95, 22) to intArrayOf(0, 150, 0, 95)
            "reveal" -> longArrayOf(0, 12, 22, 55) to intArrayOf(0, 105, 0, 230)
            "finish" -> longArrayOf(0, 85, 55, 45) to intArrayOf(0, 255, 0, 160)
            "celebration" -> longArrayOf(0, 24, 40, 36, 45, 58) to intArrayOf(0, 100, 0, 160, 0, 220)
            else -> longArrayOf(0, 13) to intArrayOf(0, 100)
        }
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val scaled = amplitudes.map { if (it == 0) 0 else (it * strength).roundToInt().coerceIn(1, 255) }.toIntArray()
            vibrator.vibrate(VibrationEffect.createWaveform(timing, scaled, -1))
        } else {
            vibrator.vibrate(timing, -1)
        }
    }

    override fun onPause() {
        vibrator.cancel()
        super.onPause()
    }
}
