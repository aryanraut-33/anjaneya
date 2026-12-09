package dev.anjaneya.anjaneya_mobile

import android.media.AudioAttributes
import android.media.AudioManager
import android.media.MediaPlayer
import android.media.RingtoneManager
import android.media.ToneGenerator
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private val alarmChannelName = "dev.anjaneya/rest_alarm"
    private var alarmPlayer: MediaPlayer? = null
    private var toneGenerator: ToneGenerator? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, alarmChannelName)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "playCue" -> {
                        val step = call.argument<Int>("step") ?: 1
                        playCueTone(step)
                        result.success(null)
                    }
                    "startAlarm" -> {
                        startAlarmSound()
                        result.success(null)
                    }
                    "stopAlarm" -> {
                        stopAlarmSound()
                        result.success(null)
                    }
                    else -> result.notImplemented()
                }
            }
    }

    private fun playCueTone(step: Int) {
        try {
            if (toneGenerator == null) {
                toneGenerator = ToneGenerator(AudioManager.STREAM_ALARM, 90)
            }
            val tone = if (step >= 2) {
                ToneGenerator.TONE_PROP_BEEP2
            } else {
                ToneGenerator.TONE_PROP_BEEP
            }
            toneGenerator?.startTone(tone, if (step >= 2) 320 else 180)
        } catch (_: Throwable) {
            // Gracefully ignore if audio hardware is temporarily busy.
        }
    }

    private fun startAlarmSound() {
        stopAlarmSound()
        try {
            val uri = RingtoneManager.getDefaultUri(RingtoneManager.TYPE_ALARM)
                ?: RingtoneManager.getDefaultUri(RingtoneManager.TYPE_RINGTONE)
                ?: RingtoneManager.getDefaultUri(RingtoneManager.TYPE_NOTIFICATION)
                ?: return

            val player = MediaPlayer().apply {
                setAudioAttributes(
                    AudioAttributes.Builder()
                        .setUsage(AudioAttributes.USAGE_ALARM)
                        .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
                        .build()
                )
                setDataSource(applicationContext, uri)
                isLooping = true
                prepare()
                start()
            }
            alarmPlayer = player
        } catch (_: Throwable) {
            // Fallback to loud alarm tone if ringtone URI cannot be prepared.
            playCueTone(2)
        }
    }

    private fun stopAlarmSound() {
        try {
            alarmPlayer?.let { player ->
                if (player.isPlaying) {
                    player.stop()
                }
                player.release()
            }
        } catch (_: Throwable) {
            // Ignore cleanup errors.
        } finally {
            alarmPlayer = null
        }
    }

    override fun onDestroy() {
        stopAlarmSound()
        try {
            toneGenerator?.release()
        } catch (_: Throwable) {
        } finally {
            toneGenerator = null
        }
        super.onDestroy()
    }
}
