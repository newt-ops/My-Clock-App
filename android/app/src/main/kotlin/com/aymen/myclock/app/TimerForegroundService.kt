package com.aymen.myclock.app

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.Context
import android.content.Intent
import android.os.Build
import android.os.Handler
import android.os.IBinder
import android.os.Looper
import android.os.VibrationEffect
import android.os.Vibrator
import android.os.VibratorManager
import androidx.core.app.NotificationCompat

class TimerForegroundService : Service() {

    private var chimePlayer: TonePlayerHelper? = null
    private val handler = Handler(Looper.getMainLooper())

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onCreate() {
        super.onCreate()
        chimePlayer = TonePlayerHelper(this)
        ensureChannels()
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        when (intent?.action) {
            ACTION_STOP -> {
                chimePlayer?.stop()
                stopForeground(STOP_FOREGROUND_REMOVE)
                stopSelf()
                return START_NOT_STICKY
            }
            ACTION_START -> {
                chimePlayer?.stop()
                val label = intent.getStringExtra(EXTRA_LABEL) ?: "Focus Timer"
                val endAtMillis = intent.getLongExtra(EXTRA_END_AT, System.currentTimeMillis())
                startForeground(NOTIFICATION_ID, buildOngoingNotification(label, endAtMillis))
            }
            ACTION_COMPLETE -> {
                val label = intent.getStringExtra(EXTRA_LABEL) ?: "Focus Timer"
                startForeground(NOTIFICATION_ID, buildOngoingNotification(label, System.currentTimeMillis()))
                showCompletedNotification(this, label)
                chimePlayer?.play("timer_complete", looping = false, fadeIn = false, initialVolume = 0.85f)
                vibrateOnce()
                handler.postDelayed({
                    chimePlayer?.stop()
                    stopForeground(STOP_FOREGROUND_REMOVE)
                    stopSelf()
                }, 2800L)
            }
        }
        return START_NOT_STICKY
    }

    private fun vibrateOnce() {
        val vib = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            val vm = getSystemService(Context.VIBRATOR_MANAGER_SERVICE) as VibratorManager
            vm.defaultVibrator
        } else {
            @Suppress("DEPRECATION")
            getSystemService(Context.VIBRATOR_SERVICE) as Vibrator
        }
        val pattern = longArrayOf(0, 220, 120, 280)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            vib.vibrate(VibrationEffect.createWaveform(pattern, -1))
        } else {
            @Suppress("DEPRECATION")
            vib.vibrate(pattern, -1)
        }
    }

    override fun onDestroy() {
        handler.removeCallbacksAndMessages(null)
        chimePlayer?.stop()
        super.onDestroy()
    }

    private fun buildOngoingNotification(label: String, endAtMillis: Long): Notification {
        val openIntent = Intent(this, MainActivity::class.java).apply {
            flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP
            putExtra("open_tab", 1)
        }
        val pi = PendingIntent.getActivity(
            this,
            NOTIFICATION_ID,
            openIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )

        val builder = NotificationCompat.Builder(this, ONGOING_CHANNEL_ID)
            .setSmallIcon(R.mipmap.ic_launcher)
            .setContentTitle(label)
            .setContentText("Focus session running")
            .setOngoing(true)
            .setOnlyAlertOnce(true)
            .setUsesChronometer(true)
            .setWhen(endAtMillis)
            .setShowWhen(true)
            .setCategory(NotificationCompat.CATEGORY_PROGRESS)
            .setVisibility(NotificationCompat.VISIBILITY_PUBLIC)
            .setContentIntent(pi)

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.N) {
            builder.setChronometerCountDown(true)
        }

        return builder.build()
    }

    private fun ensureChannels() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val nm = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
            if (nm.getNotificationChannel(ONGOING_CHANNEL_ID) == null) {
                val ch = NotificationChannel(
                    ONGOING_CHANNEL_ID,
                    "Active Focus Timer",
                    NotificationManager.IMPORTANCE_LOW
                ).apply {
                    description = "Shows the remaining countdown for your active timer"
                    setSound(null, null)
                }
                nm.createNotificationChannel(ch)
            }
            if (nm.getNotificationChannel(COMPLETE_CHANNEL_ID) == null) {
                val ch = NotificationChannel(
                    COMPLETE_CHANNEL_ID,
                    "Timer Finished",
                    NotificationManager.IMPORTANCE_HIGH
                ).apply {
                    description = "Alerts when a focus timer finishes"
                    setSound(null, null)
                }
                nm.createNotificationChannel(ch)
            }
        }
    }

    companion object {
        const val ONGOING_CHANNEL_ID = "timer_ongoing_channel_v1"
        const val COMPLETE_CHANNEL_ID = "timer_complete_channel_v1"
        const val NOTIFICATION_ID = 4301
        const val COMPLETE_NOTIFICATION_ID = 4302
        const val ACTION_START = "com.aymen.myclock.app.TIMER_SERVICE_START"
        const val ACTION_STOP = "com.aymen.myclock.app.TIMER_SERVICE_STOP"
        const val ACTION_COMPLETE = "com.aymen.myclock.app.TIMER_SERVICE_COMPLETE"
        const val EXTRA_LABEL = "label"
        const val EXTRA_END_AT = "end_at"

        fun start(context: Context, label: String, endAtMillis: Long) {
            val intent = Intent(context, TimerForegroundService::class.java).apply {
                action = ACTION_START
                putExtra(EXTRA_LABEL, label)
                putExtra(EXTRA_END_AT, endAtMillis)
            }
            androidx.core.content.ContextCompat.startForegroundService(context, intent)
        }

        fun complete(context: Context, label: String) {
            val intent = Intent(context, TimerForegroundService::class.java).apply {
                action = ACTION_COMPLETE
                putExtra(EXTRA_LABEL, label)
            }
            androidx.core.content.ContextCompat.startForegroundService(context, intent)
        }

        fun stop(context: Context) {
            val intent = Intent(context, TimerForegroundService::class.java).apply {
                action = ACTION_STOP
            }
            context.startService(intent)
        }

        fun showCompletedNotification(context: Context, label: String) {
            val nm = context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O &&
                nm.getNotificationChannel(COMPLETE_CHANNEL_ID) == null
            ) {
                val ch = NotificationChannel(
                    COMPLETE_CHANNEL_ID,
                    "Timer Finished",
                    NotificationManager.IMPORTANCE_HIGH
                ).apply {
                    description = "Alerts when a focus timer finishes"
                    setSound(null, null)
                }
                nm.createNotificationChannel(ch)
            }
            val openIntent = Intent(context, MainActivity::class.java).apply {
                flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP
                putExtra("open_tab", 1)
            }
            val pi = PendingIntent.getActivity(
                context,
                COMPLETE_NOTIFICATION_ID,
                openIntent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            )
            val notification = NotificationCompat.Builder(context, COMPLETE_CHANNEL_ID)
                .setSmallIcon(R.mipmap.ic_launcher)
                .setContentTitle("$label Complete")
                .setContentText("Focus session logged to Analytics")
                .setPriority(NotificationCompat.PRIORITY_HIGH)
                .setAutoCancel(true)
                .setContentIntent(pi)
                .build()
            nm.notify(COMPLETE_NOTIFICATION_ID, notification)
        }
    }
}
