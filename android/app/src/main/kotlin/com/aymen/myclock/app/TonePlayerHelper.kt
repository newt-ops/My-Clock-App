package com.aymen.myclock.app

import android.content.Context
import android.media.AudioAttributes
import android.media.MediaPlayer
import android.media.RingtoneManager
import android.net.Uri
import android.os.Handler
import android.os.Looper

class TonePlayerHelper(private val context: Context) {
    private var mediaPlayer: MediaPlayer? = null
    private val fadeHandler = Handler(Looper.getMainLooper())
    private var fadeRunnable: Runnable? = null

    fun play(
        toneId: String,
        looping: Boolean,
        fadeIn: Boolean = false,
        initialVolume: Float = if (fadeIn) 0.12f else 1.0f
    ) {
        stop()
        val uri = resolveToneUri(toneId)
        try {
            val player = MediaPlayer().apply {
                setAudioAttributes(
                    AudioAttributes.Builder()
                        .setUsage(AudioAttributes.USAGE_ALARM)
                        .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
                        .build()
                )
                setDataSource(context, uri)
                isLooping = looping
                setVolume(initialVolume, initialVolume)
                prepare()
                start()
            }
            mediaPlayer = player

            if (!looping) {
                player.setOnCompletionListener { stop() }
            }

            if (fadeIn) {
                startFadeIn(player, initialVolume)
            }
        } catch (_: Exception) {
            // Fallback to system default alarm tone if bundled resource fails
            if (toneId != "system") {
                play("system", looping, fadeIn, initialVolume)
            }
        }
    }

    private fun startFadeIn(player: MediaPlayer, startVol: Float) {
        var step = 0
        val totalSteps = 25 // 25 seconds gradual ramp
        val runnable = object : Runnable {
            override fun run() {
                if (mediaPlayer !== player) return
                step++
                val progress = (step.toFloat() / totalSteps).coerceIn(0f, 1f)
                val vol = startVol + (1.0f - startVol) * progress
                try {
                    player.setVolume(vol, vol)
                } catch (_: Exception) {
                    return
                }
                if (step < totalSteps) {
                    fadeHandler.postDelayed(this, 1000L)
                }
            }
        }
        fadeRunnable = runnable
        fadeHandler.postDelayed(runnable, 1000L)
    }

    fun stop() {
        fadeRunnable?.let { fadeHandler.removeCallbacks(it) }
        fadeRunnable = null
        mediaPlayer?.let { player ->
            try {
                if (player.isPlaying) {
                    player.stop()
                }
            } catch (_: Exception) {
            }
            try {
                player.release()
            } catch (_: Exception) {
            }
        }
        mediaPlayer = null
    }

    private fun resolveToneUri(toneId: String): Uri {
        val rawResId = when (toneId) {
            "radar" -> R.raw.tone_radar
            "chimes" -> R.raw.tone_chimes
            "sunrise" -> R.raw.tone_sunrise
            "beacon" -> R.raw.tone_beacon
            "timer_complete" -> R.raw.timer_complete
            else -> null
        }
        return if (rawResId != null) {
            Uri.parse("android.resource://${context.packageName}/$rawResId")
        } else {
            RingtoneManager.getDefaultUri(RingtoneManager.TYPE_ALARM)
                ?: RingtoneManager.getDefaultUri(RingtoneManager.TYPE_NOTIFICATION)
                ?: RingtoneManager.getDefaultUri(RingtoneManager.TYPE_RINGTONE)
        }
    }
}
