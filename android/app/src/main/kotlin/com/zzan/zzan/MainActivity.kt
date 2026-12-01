package com.zzan.zzan

import android.content.Context
import android.media.AudioAttributes
import android.media.MediaPlayer
import android.media.SoundPool
import android.os.Build
import android.os.VibrationEffect
import android.os.Vibrator
import android.os.VibratorManager
import io.flutter.FlutterInjector
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File
import kotlin.math.roundToInt

class MainActivity : FlutterActivity() {
    private val effects = setOf("tap", "tick", "impact", "correct", "wrong", "countdown", "heartbeat", "reveal", "finish", "celebration")
    private val attributes = AudioAttributes.Builder().setUsage(AudioAttributes.USAGE_GAME)
        .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION).build()
    private var sounds: SoundPool? = null
    private val sampleIds = mutableMapOf<String, Int>()
    private val loaded = mutableSetOf<Int>()
    private val pending = mutableMapOf<Int, Float>()
    private var musicPlayer: MediaPlayer? = null
    private var foreground = false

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
                try {
                    when (call.method) {
                        "prepare" -> { prepareSounds(); result.success(true) }
                        "stop" -> { stopFeedback(); result.success(true) }
                        "stopHaptics" -> { vibrator.cancel(); result.success(true) }
                        "stopSounds" -> { stopSounds(); result.success(true) }
                        "sound" -> {
                            val kind = call.argument<String>("kind") ?: "tap"
                            val volume = (call.argument<Double>("volume") ?: .75).toFloat().coerceIn(0f, 1f)
                            result.success(playSound(kind, volume))
                        }
                        "music" -> {
                            val enabled = call.argument<Boolean>("enabled") ?: false
                            val volume = (call.argument<Double>("volume") ?: .35).toFloat().coerceIn(0f, 1f)
                            result.success(playMusic(enabled, volume))
                        }
                        "play" -> {
                            val strength = (call.argument<Double>("strength") ?: 1.0).coerceIn(0.0, 1.0)
                            val kind = call.argument<String>("kind") ?: "tap"
                            val available = foreground && vibrator.hasVibrator() && strength > 0.0
                            if (available) play(kind, strength)
                            result.success(available)
                        }
                        else -> result.notImplemented()
                    }
                } catch (_: Exception) { result.success(false) }
            }
    }

    private fun assetKey(name: String): String =
        FlutterInjector.instance().flutterLoader().getLookupKeyForAsset("assets/audio/$name.wav")

    // APK packaging normally leaves WAV uncompressed; use a private cache file
    // as a fallback if a packaging configuration compresses the asset.
    private fun cacheAsset(name: String): File {
        val file = File(cacheDir, "zzan_110_$name.wav")
        if (!file.exists()) assets.open(assetKey(name)).use { input -> file.outputStream().use { input.copyTo(it) } }
        return file
    }

    private fun ensurePool(): SoundPool {
        sounds?.let { return it }
        val pool = SoundPool.Builder().setMaxStreams(6).setAudioAttributes(attributes).build()
        pool.setOnLoadCompleteListener { p, id, status ->
            if (sounds !== p) return@setOnLoadCompleteListener
            if (status == 0) {
                loaded.add(id)
                val volume = pending.remove(id)
                if (volume != null && foreground) p.play(id, volume, volume, 1, 0, 1f)
            } else {
                pending.remove(id)
                sampleIds.entries.removeAll { it.value == id }
            }
        }
        sounds = pool
        return pool
    }

    private fun sample(name: String): Int {
        sampleIds[name]?.let { return it }
        val pool = ensurePool()
        val id = try { assets.openFd(assetKey(name)).use { pool.load(it, 1) } }
        catch (_: Exception) { pool.load(cacheAsset(name).absolutePath, 1) }
        if (id != 0) sampleIds[name] = id
        return id
    }

    private fun prepareSounds() { for (name in effects) { try { sample(name) } catch (_: Exception) {} } }

    private fun playSound(name: String, volume: Float): Boolean {
        if (!foreground || volume <= 0f) return true
        if (name !in effects) return false
        val id = sample(name)
        if (id == 0) return false
        if (id !in loaded) { pending[id] = volume; return true }
        ensurePool().autoResume()
        return ensurePool().play(id, volume, volume, 1, 0, 1f) != 0
    }

    private fun playMusic(enabled: Boolean, volume: Float): Boolean {
        if (!enabled || !foreground) {
            musicPlayer?.let { if (it.isPlaying) it.pause(); it.seekTo(0) }
            return true
        }
        val player = musicPlayer ?: run {
            val created = MediaPlayer()
            try {
                created.setAudioAttributes(AudioAttributes.Builder().setUsage(AudioAttributes.USAGE_GAME)
                    .setContentType(AudioAttributes.CONTENT_TYPE_MUSIC).build())
                try { assets.openFd(assetKey("party")).use { created.setDataSource(it.fileDescriptor, it.startOffset, it.length) } }
                catch (_: Exception) { created.setDataSource(cacheAsset("party").absolutePath) }
                created.isLooping = true
                created.prepare()
                musicPlayer = created
            } catch (e: Exception) { created.release(); throw e }
            created
        }
        player.setVolume(volume, volume)
        if (!player.isPlaying) player.start()
        return true
    }

    private fun stopSounds() {
        pending.clear()
        sounds?.autoPause()
        // Stop all currently audible streams; rebuilding the lightweight pool
        // on demand avoids replaying a paused effect on the next interaction.
        sounds?.release()
        sounds = null
        sampleIds.clear()
        loaded.clear()
    }

    private fun stopFeedback() {
        vibrator.cancel()
        stopSounds()
        musicPlayer?.release()
        musicPlayer = null
    }

    @Suppress("DEPRECATION")
    private fun play(kind: String, strength: Double) {
        val (timing, amplitudes) = when (kind) {
            "tick" -> longArrayOf(0, 15) to intArrayOf(0, 105)
            "impact" -> longArrayOf(0, 48) to intArrayOf(0, 240)
            "correct" -> longArrayOf(0, 30, 35, 46) to intArrayOf(0, 150, 0, 220)
            "wrong" -> longArrayOf(0, 65, 35, 55) to intArrayOf(0, 240, 0, 180)
            "countdown" -> longArrayOf(0, 35) to intArrayOf(0, 175)
            "heartbeat" -> longArrayOf(0, 40, 95, 30) to intArrayOf(0, 185, 0, 125)
            "reveal" -> longArrayOf(0, 20, 22, 55) to intArrayOf(0, 145, 0, 245)
            "finish" -> longArrayOf(0, 85, 55, 45) to intArrayOf(0, 255, 0, 200)
            "celebration" -> longArrayOf(0, 30, 40, 40, 45, 60) to intArrayOf(0, 130, 0, 190, 0, 240)
            else -> longArrayOf(0, 20) to intArrayOf(0, 160)
        }
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O && vibrator.hasAmplitudeControl()) {
            val scaled = amplitudes.map { if (it == 0) 0 else (it * strength).roundToInt().coerceIn(1, 255) }.toIntArray()
            vibrator.vibrate(VibrationEffect.createWaveform(timing, scaled, -1))
        } else if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            vibrator.vibrate(VibrationEffect.createWaveform(timing, -1))
        } else { vibrator.vibrate(timing, -1) }
    }

    override fun onResume() { super.onResume(); foreground = true; prepareSounds() }
    override fun onPause() { foreground = false; stopFeedback(); super.onPause() }
    override fun onDestroy() { stopFeedback(); super.onDestroy() }
}
