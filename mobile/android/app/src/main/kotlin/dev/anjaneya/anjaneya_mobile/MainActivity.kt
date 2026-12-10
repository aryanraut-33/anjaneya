package dev.anjaneya.anjaneya_mobile

import android.content.Context
import android.hardware.Sensor
import android.hardware.SensorEvent
import android.hardware.SensorEventListener
import android.hardware.SensorManager
import android.media.AudioAttributes
import android.media.AudioManager
import android.media.MediaPlayer
import android.media.RingtoneManager
import android.media.ToneGenerator
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel
import kotlin.math.max
import kotlin.math.min

class MainActivity : FlutterActivity() {
    private val alarmChannelName = "dev.anjaneya/rest_alarm"
    private val tiltChannelName = "dev.anjaneya/tilt_sensor"
    private var alarmPlayer: MediaPlayer? = null
    private var toneGenerator: ToneGenerator? = null
    private var sensorManager: SensorManager? = null
    private var tiltListener: SensorEventListener? = null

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

        EventChannel(flutterEngine.dartExecutor.binaryMessenger, tiltChannelName)
            .setStreamHandler(object : EventChannel.StreamHandler {
                override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
                    startTiltSensor(events)
                }

                override fun onCancel(arguments: Any?) {
                    stopTiltSensor()
                }
            })
    }

    private fun startTiltSensor(events: EventChannel.EventSink?) {
        stopTiltSensor()
        if (events == null) return
        val manager = getSystemService(Context.SENSOR_SERVICE) as? SensorManager ?: return
        val sensor = manager.getDefaultSensor(Sensor.TYPE_GRAVITY)
            ?: manager.getDefaultSensor(Sensor.TYPE_ACCELEROMETER)
            ?: return

        var smoothX = 0.0
        var smoothY = 0.0
        var lastEmitMs = 0L

        val listener = object : SensorEventListener {
            override fun onSensorChanged(event: SensorEvent?) {
                if (event == null || event.values.size < 2) return
                val now = System.currentTimeMillis()
                if (now - lastEmitMs < 24L) return // ~40 Hz smooth cap
                lastEmitMs = now

                // Normalize gravity projection into [-1.0, 1.0]
                val rawX = max(-1.0, min(1.0, (-event.values[0] / 6.0).toDouble()))
                val rawY = max(-1.0, min(1.0, ((event.values[1] - 4.5) / 6.0).toDouble()))
                val alpha = 0.16
                smoothX += (rawX - smoothX) * alpha
                smoothY += (rawY - smoothY) * alpha
                events.success(listOf(smoothX, smoothY))
            }

            override fun onAccuracyChanged(sensor: Sensor?, accuracy: Int) {}
        }

        sensorManager = manager
        tiltListener = listener
        manager.registerListener(listener, sensor, SensorManager.SENSOR_DELAY_UI)
    }

    private fun stopTiltSensor() {
        val listener = tiltListener
        if (listener != null) {
            sensorManager?.unregisterListener(listener)
        }
        tiltListener = null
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
        stopTiltSensor()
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
