package com.zzan.zzan

import android.content.Context
import android.content.Intent
import android.net.Uri
import android.media.AudioAttributes
import android.media.MediaPlayer
import android.media.SoundPool
import android.os.Build
import android.os.SystemClock
import android.os.VibrationEffect
import android.speech.tts.TextToSpeech
import java.util.Locale
import android.os.Vibrator
import android.os.VibratorManager
import io.flutter.FlutterInjector
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File
import kotlin.math.roundToInt

class MainActivity : FlutterActivity() {
    private var nearbyBridge: NearbyBridge? = null
    private val effects = setOf(
        "tap", "tick", "impact", "correct", "wrong", "countdown", "heartbeat", "reveal", "finish", "celebration",
        "tap_alt", "tick_alt", "impact_alt", "correct_alt", "wrong_alt", "reveal_alt", "celebration_alt",
        "clap", "ratchet", "flick", "land", "dice", "spin", "card", "pour", "splash", "bomb", "shake", "hit", "ready"
    ) + (0..8).map { "note$it" }
    private val tracks = setOf("party_retro", "party_arcade", "party_groove", "party_mystery", "party_chill")
    private val attributes = AudioAttributes.Builder().setUsage(AudioAttributes.USAGE_GAME)
        .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION).build()
    private var sounds: SoundPool? = null
    private val sampleIds = mutableMapOf<String, Int>()
    private val loaded = mutableSetOf<Int>()
    private data class PendingSound(val volume: Float, val priority: Int, val deadline: Long)
    private val pending = mutableMapOf<Int, PendingSound>()
    private var musicPlayer: MediaPlayer? = null
    private var musicTrack: String? = null
    private var foreground = false
    private var speech: TextToSpeech? = null
    private var speechReady = false

    @Suppress("DEPRECATION")
    private val vibrator: Vibrator
        get() = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            (getSystemService(Context.VIBRATOR_MANAGER_SERVICE) as VibratorManager).defaultVibrator
        } else {
            getSystemService(Context.VIBRATOR_SERVICE) as Vibrator
        }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        nearbyBridge = NearbyBridge(this, flutterEngine.dartExecutor.binaryMessenger)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "com.zzan/support")
            .setMethodCallHandler { call, result ->
                if (call.method != "openEmail") { result.notImplemented(); return@setMethodCallHandler }
                val value = call.arguments as? String
                if (value == null || !value.startsWith("mailto:visionwill3322@gmail.com?")) {
                    result.success(false); return@setMethodCallHandler
                }
                try {
                    startActivity(Intent(Intent.ACTION_SENDTO, Uri.parse(value)))
                    result.success(true)
                } catch (_: Exception) { result.success(false) }
            }
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "com.zzan/purchase")
            .setMethodCallHandler { call, result ->
                if (call.method != "verifyGooglePurchase") { result.notImplemented(); return@setMethodCallHandler }
                try {
                    val data = call.argument<String>("data") ?: error("missing data")
                    val signature = call.argument<String>("signature") ?: error("missing signature")
                    val key = call.argument<String>("key") ?: error("missing public key")
                    val receipt = org.json.JSONObject(data)
                    val validPackage = receipt.optString("packageName") == packageName
                    val validProduct = receipt.optString("productId") == "zzan_remove_ads" ||
                        (receipt.optJSONArray("productIds")?.let { ids -> (0 until ids.length()).any { ids.optString(it) == "zzan_remove_ads" } } ?: false)
                    val publicKey = java.security.KeyFactory.getInstance("RSA").generatePublic(java.security.spec.X509EncodedKeySpec(android.util.Base64.decode(key, android.util.Base64.DEFAULT)))
                    val verifier = java.security.Signature.getInstance("SHA1withRSA")
                    verifier.initVerify(publicKey)
                    verifier.update(data.toByteArray(Charsets.UTF_8))
                    result.success(validPackage && validProduct && receipt.optInt("purchaseState", -1) == 0 && verifier.verify(android.util.Base64.decode(signature, android.util.Base64.DEFAULT)))
                } catch (_: Exception) { result.success(false) }
            }
        if (speech == null) {
            speech = TextToSpeech(applicationContext) { status ->
                speechReady = status == TextToSpeech.SUCCESS
            }
        }
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "com.zzan/feedback")
            .setMethodCallHandler { call, result ->
                try {
                    when (call.method) {
                        "prepare" -> { prepareSounds(); result.success(true) }
                        "speak" -> result.success(speakTutorial(
                            call.argument<String>("text") ?: "",
                            call.argument<String>("locale") ?: "ko-KR"))
                        "stopSpeech" -> { speech?.stop(); result.success(true) }
                        "stop" -> { stopFeedback(); result.success(true) }
                        "stopHaptics" -> { vibrator.cancel(); result.success(true) }
                        "stopSounds" -> { stopSounds(); result.success(true) }
                        "sound" -> {
                            val kind = call.argument<String>("kind") ?: "tap"
                            val volume = (call.argument<Double>("volume") ?: .75).toFloat().coerceIn(0f, 1f)
                            val sample = call.argument<String>("sample") ?: kind
                            val priority = if (kind in setOf("finish", "celebration", "reveal", "wrong")) 3 else 1
                            result.success(playSound(if (sample in effects) sample else kind, volume, priority))
                        }
                        "music" -> {
                            val enabled = call.argument<Boolean>("enabled") ?: false
                            val volume = (call.argument<Double>("volume") ?: .35).toFloat().coerceIn(0f, 1f)
                            val track = call.argument<String>("track") ?: "party_retro"
                            result.success(playMusic(enabled, volume, track))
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

    private fun assetKey(name: String, extension: String = "wav"): String =
        FlutterInjector.instance().flutterLoader().getLookupKeyForAsset("assets/audio/$name.$extension")

    // APK packaging normally leaves WAV uncompressed; use a private cache file
    // as a fallback if a packaging configuration compresses the asset.
    private fun cacheAsset(name: String, extension: String = "wav"): File {
        val file = File(cacheDir, "zzan_120_$name.$extension")
        if (!file.exists()) assets.open(assetKey(name, extension)).use { input -> file.outputStream().use { input.copyTo(it) } }
        return file
    }

    private fun ensurePool(): SoundPool {
        sounds?.let { return it }
        val pool = SoundPool.Builder().setMaxStreams(8).setAudioAttributes(attributes).build()
        pool.setOnLoadCompleteListener { p, id, status ->
            if (sounds !== p) return@setOnLoadCompleteListener
            if (status == 0) {
                loaded.add(id)
                val sound = pending.remove(id)
                if (sound != null && foreground && SystemClock.uptimeMillis() <= sound.deadline) {
                    p.play(id, sound.volume, sound.volume, sound.priority, 0, 1f)
                }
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

    private fun playSound(name: String, volume: Float, priority: Int): Boolean {
        if (!foreground || volume <= 0f) return true
        if (name !in effects) return false
        val id = sample(name)
        if (id == 0) return false
        if (id !in loaded) { pending[id] = PendingSound(volume, priority, SystemClock.uptimeMillis() + (if (priority > 1) 700L else 250L)); return true }
        ensurePool().autoResume()
        return ensurePool().play(id, volume, volume, priority, 0, 1f) != 0
    }

    private fun playMusic(enabled: Boolean, volume: Float, track: String): Boolean {
        if (!enabled || !foreground) {
            musicPlayer?.let { if (it.isPlaying) it.pause(); it.seekTo(0) }
            return true
        }
        val selected = if (track in tracks) track else "party_retro"
        if (musicTrack != selected) {
            musicPlayer?.release()
            musicPlayer = null
        }
        val player = musicPlayer ?: run {
            val created = MediaPlayer()
            try {
                created.setAudioAttributes(AudioAttributes.Builder().setUsage(AudioAttributes.USAGE_GAME)
                    .setContentType(AudioAttributes.CONTENT_TYPE_MUSIC).build())
                try { assets.openFd(assetKey(selected, "m4a")).use { created.setDataSource(it.fileDescriptor, it.startOffset, it.length) } }
                catch (_: Exception) { created.setDataSource(cacheAsset(selected, "m4a").absolutePath) }
                created.isLooping = true
                created.prepare()
                musicPlayer = created
                musicTrack = selected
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

    private fun speakTutorial(text: String, tag: String): Boolean {
        val engine = speech ?: return false
        if (!speechReady || !foreground || text.isBlank() || tag !in setOf("ko-KR", "ja-JP", "en-US")) return false
        val lang = Locale.forLanguageTag(tag)
        // Never select a cloud voice: tutorials must work offline.
        val voice = engine.voices?.filter {
            it.locale.language == lang.language && !it.isNetworkConnectionRequired &&
                !(it.features?.contains(TextToSpeech.Engine.KEY_FEATURE_NOT_INSTALLED) ?: false)
        }?.sortedByDescending { it.locale.country == lang.country }?.firstOrNull() ?: return false
        if (engine.setVoice(voice) != TextToSpeech.SUCCESS) return false
        engine.setSpeechRate(.95f)
        return engine.speak(text, TextToSpeech.QUEUE_FLUSH, null, "tutorial") == TextToSpeech.SUCCESS
    }

    private fun stopFeedback() {
        speech?.stop()
        vibrator.cancel()
        stopSounds()
        musicPlayer?.release()
        musicPlayer = null
        musicTrack = null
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
    override fun onRequestPermissionsResult(requestCode: Int, permissions: Array<out String>, grantResults: IntArray) {
        super.onRequestPermissionsResult(requestCode,permissions,grantResults)
        nearbyBridge?.onPermissionResult(requestCode)
    }
    override fun onDestroy() { nearbyBridge?.close(); stopFeedback(); speech?.shutdown(); speech = null; speechReady = false; super.onDestroy() }
}
