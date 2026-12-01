package com.jawwali.jawwali_kids

import android.Manifest
import android.app.ActivityManager
import android.app.NotificationManager
import android.content.Intent
import android.content.pm.PackageManager
import android.media.AudioAttributes
import android.media.AudioFormat
import android.media.AudioTrack
import android.media.MediaPlayer
import android.media.MediaRecorder
import android.os.Build
import android.provider.Settings
import android.speech.tts.TextToSpeech
import android.view.WindowManager
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.util.Locale
import kotlin.concurrent.thread
import kotlin.math.PI
import kotlin.math.min
import kotlin.math.sin

/**
 * The only native code in the app: screen pinning, voice recording/playback,
 * Arabic TTS and a tone generator. Nothing here reads other apps, contacts,
 * calls or messages; the app has no such permissions.
 */
class MainActivity : FlutterActivity() {
    private var recorder: MediaRecorder? = null
    private var player: MediaPlayer? = null
    private var playResult: MethodChannel.Result? = null
    private var micResult: MethodChannel.Result? = null
    private var tts: TextToSpeech? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        tts = TextToSpeech(this) { status ->
            if (status == TextToSpeech.SUCCESS) tts?.language = Locale("ar")
        }
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "jawwali/device")
            .setMethodCallHandler { call, result ->
                try {
                    when (call.method) {
                        "manufacturer" -> result.success(Build.MANUFACTURER)
                        // If App pinning is off in Settings, this falls back to the
                        // system's "Pin app?" confirmation or does nothing visible;
                        // Dart checks pinState() afterwards to find out which.
                        "startPin" -> { startLockTask(); result.success(null) }
                        "stopPin" -> { runCatching { stopLockTask() }; result.success(null) }
                        "pinState" -> {
                            val am = getSystemService(ActivityManager::class.java)
                            result.success(am.lockTaskModeState)
                        }
                        "openSecuritySettings" -> {
                            startActivity(Intent(Settings.ACTION_SECURITY_SETTINGS))
                            result.success(null)
                        }
                        "keepScreenOn" -> {
                            if (call.arguments as Boolean) window.addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
                            else window.clearFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
                            result.success(null)
                        }
                        "ensureMicPermission" -> ensureMic(result)
                        "startRecording" -> result.success(startRecording(call.arguments as String))
                        "stopRecording" -> { stopRecording(); result.success(null) }
                        "play" -> play(call.arguments as String, result)
                        "stopPlayback" -> { stopPlayback(); result.success(null) }
                        "deleteFile" -> { File(call.arguments as String).delete(); result.success(null) }
                        "speak" -> {
                            tts?.speak(call.arguments as String, TextToSpeech.QUEUE_FLUSH, null, "j")
                            result.success(null)
                        }
                        "tone" -> {
                            tone(
                                call.argument<Double>("hz")!!, call.argument<Double>("toHz")!!,
                                call.argument<Int>("ms")!!, call.argument<Boolean>("noise")!!
                            )
                            result.success(null)
                        }
                        // Reading the DND state needs no permission.
                        "dndOn" -> result.success(
                            getSystemService(NotificationManager::class.java).currentInterruptionFilter >
                                NotificationManager.INTERRUPTION_FILTER_ALL
                        )
                        "openDndSettings" -> {
                            runCatching { startActivity(Intent("android.settings.ZEN_MODE_SETTINGS")) }
                                .onFailure { startActivity(Intent(Settings.ACTION_SOUND_SETTINGS)) }
                            result.success(null)
                        }
                        else -> result.notImplemented()
                    }
                } catch (e: Exception) {
                    result.error("device", e.message, null)
                }
            }
    }

    // ---- microphone ----
    private fun ensureMic(result: MethodChannel.Result) {
        if (checkSelfPermission(Manifest.permission.RECORD_AUDIO) == PackageManager.PERMISSION_GRANTED) {
            result.success(true); return
        }
        micResult = result
        requestPermissions(arrayOf(Manifest.permission.RECORD_AUDIO), 7)
    }

    override fun onRequestPermissionsResult(code: Int, perms: Array<out String>, grants: IntArray) {
        super.onRequestPermissionsResult(code, perms, grants)
        if (code == 7) {
            micResult?.success(grants.firstOrNull() == PackageManager.PERMISSION_GRANTED)
            micResult = null
        }
    }

    private fun startRecording(name: String): String {
        stopRecording()
        val file = File(filesDir, "voices/$name.m4a").apply { parentFile?.mkdirs() }
        @Suppress("DEPRECATION")
        recorder = (if (Build.VERSION.SDK_INT >= 31) MediaRecorder(this) else MediaRecorder()).apply {
            setAudioSource(MediaRecorder.AudioSource.MIC)
            setOutputFormat(MediaRecorder.OutputFormat.MPEG_4)
            setAudioEncoder(MediaRecorder.AudioEncoder.AAC)
            setAudioSamplingRate(44100)
            setAudioEncodingBitRate(96000)
            setMaxDuration(10_000)
            setOutputFile(file.absolutePath)
            prepare()
            start()
        }
        return file.absolutePath
    }

    private fun stopRecording() {
        recorder?.let { runCatching { it.stop() }; it.release() }
        recorder = null
    }

    // ---- playback ----
    private fun play(path: String, result: MethodChannel.Result) {
        stopPlayback()
        playResult = result
        player = MediaPlayer().apply {
            setDataSource(path)
            setOnCompletionListener { stopPlayback() }
            prepare()
            start()
        }
    }

    private fun stopPlayback() {
        player?.release()
        player = null
        playResult?.success(null)
        playResult = null
    }

    // ---- tone: a short sine (optionally sliding in pitch) or a noise burst ----
    private fun tone(hz: Double, toHz: Double, ms: Int, noise: Boolean) = thread {
        val rate = 22050
        val n = rate * ms / 1000
        var phase = 0.0
        val rnd = java.util.Random(7)
        val buf = ShortArray(n) { i ->
            val t = i.toDouble() / n
            val env = min(1.0, i / 200.0) * (if (noise) (1 - t) * (1 - t) else 1.0 - t)
            val v = if (noise) rnd.nextGaussian() * 0.5 else {
                phase += 2 * PI * (hz + (toHz - hz) * t) / rate
                sin(phase)
            }
            (v.coerceIn(-1.0, 1.0) * env * 0.35 * Short.MAX_VALUE).toInt().toShort()
        }
        val track = AudioTrack.Builder()
            .setAudioAttributes(AudioAttributes.Builder().setUsage(AudioAttributes.USAGE_GAME).build())
            .setAudioFormat(
                AudioFormat.Builder().setSampleRate(rate)
                    .setEncoding(AudioFormat.ENCODING_PCM_16BIT)
                    .setChannelMask(AudioFormat.CHANNEL_OUT_MONO).build()
            )
            .setTransferMode(AudioTrack.MODE_STATIC)
            .setBufferSizeInBytes(n * 2)
            .build()
        track.write(buf, 0, n)
        track.play()
        Thread.sleep(ms + 50L)
        track.release()
    }

    override fun onDestroy() {
        stopRecording(); stopPlayback(); tts?.shutdown()
        super.onDestroy()
    }
}
