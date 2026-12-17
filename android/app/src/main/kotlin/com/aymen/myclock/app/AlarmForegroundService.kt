package com.aymen.myclock.app

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.Context
import android.content.Intent
import android.os.Build
import android.os.IBinder
import android.os.PowerManager
import android.os.VibrationEffect
import android.os.Vibrator
import android.os.VibratorManager
import android.provider.Settings
import androidx.core.app.NotificationCompat

class AlarmForegroundService : Service() {

    private var cpuWakeLock: PowerManager.WakeLock? = null
    private var screenWakeLock: PowerManager.WakeLock? = null
    private var tonePlayer: TonePlayerHelper? = null
    private var vibrator: Vibrator? = null

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onCreate() {
        super.onCreate()
        tonePlayer = TonePlayerHelper(this)
        ensureNotificationChannel()
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        when (intent?.action) {
            ACTION_STOP -> {
                val alarmId = intent.getIntExtra(EXTRA_ALARM_ID, -1)
                handleStopRequest(alarmId)
                return START_NOT_STICKY
            }
            ACTION_START -> {
                val payload = extractPayload(intent) ?: return START_NOT_STICKY
                if (activeAlarm != null && activeAlarm?.id != payload.id) {
                    queuedAlarms.addLast(payload)
                    return START_STICKY
                }
                startRinging(payload)
            }
        }
        return START_STICKY
    }

    private fun startRinging(payload: AlarmPayload) {
        activeAlarm = payload
        acquireWakeLocks()

        val launchIntent = buildLaunchIntent(payload.id)
        val notification = buildAlarmNotification(payload, launchIntent)
        startForeground(NOTIFICATION_ID, notification)

        tonePlayer?.play(
            toneId = payload.toneId,
            looping = true,
            fadeIn = payload.fadeIn
        )

        if (payload.vibrate) {
            startVibration()
        } else {
            stopVibration()
        }

        // Launch MainActivity directly if overlay permission is granted (works over any unlocked app)
        // or on older Android versions; fullScreenIntent handles lock-screen launch.
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.Q || Settings.canDrawOverlays(this)) {
            try {
                startActivity(launchIntent)
            } catch (_: Exception) {
            }
        }

        alarmStateListener?.invoke(payload)
    }

    private fun handleStopRequest(alarmId: Int) {
        if (activeAlarm != null && alarmId != -1 && activeAlarm?.id != alarmId) {
            queuedAlarms.removeAll { it.id == alarmId }
            return
        }
        stopToneAndVibration()

        val next = queuedAlarms.removeFirstOrNull()
        if (next != null) {
            startRinging(next)
            return
        }

        activeAlarm = null
        alarmStateListener?.invoke(null)
        releaseWakeLocks()
        stopForeground(STOP_FOREGROUND_REMOVE)
        stopSelf()
    }

    private fun stopToneAndVibration() {
        tonePlayer?.stop()
        stopVibration()
    }

    private fun startVibration() {
        val vib = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            val vm = getSystemService(Context.VIBRATOR_MANAGER_SERVICE) as VibratorManager
            vm.defaultVibrator
        } else {
            @Suppress("DEPRECATION")
            getSystemService(Context.VIBRATOR_SERVICE) as Vibrator
        }
        vibrator = vib
        val pattern = longArrayOf(0, 600, 400, 600, 700)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            vib.vibrate(VibrationEffect.createWaveform(pattern, 0))
        } else {
            @Suppress("DEPRECATION")
            vib.vibrate(pattern, 0)
        }
    }

    private fun stopVibration() {
        try {
            vibrator?.cancel()
        } catch (_: Exception) {
        }
        vibrator = null
    }

    @Suppress("DEPRECATION")
    private fun acquireWakeLocks() {
        val pm = getSystemService(Context.POWER_SERVICE) as PowerManager
        if (cpuWakeLock?.isHeld != true) {
            cpuWakeLock = pm.newWakeLock(
                PowerManager.PARTIAL_WAKE_LOCK,
                "MyClock::AlarmCpuWakeLock"
            ).apply {
                acquire(15 * 60 * 1000L)
            }
        }
        // Wake the screen immediately when alarm fires so full-screen intent displays with zero delay
        if (screenWakeLock?.isHeld != true) {
            screenWakeLock = pm.newWakeLock(
                PowerManager.SCREEN_BRIGHT_WAKE_LOCK or PowerManager.ACQUIRE_CAUSES_WAKEUP,
                "MyClock::AlarmScreenWakeLock"
            ).apply {
                acquire(30_000L)
            }
        }
    }

    private fun releaseWakeLocks() {
        try {
            if (cpuWakeLock?.isHeld == true) cpuWakeLock?.release()
        } catch (_: Exception) {
        }
        cpuWakeLock = null
        try {
            if (screenWakeLock?.isHeld == true) screenWakeLock?.release()
        } catch (_: Exception) {
        }
        screenWakeLock = null
    }

    private fun buildLaunchIntent(alarmId: Int): Intent {
        return Intent(this, MainActivity::class.java).apply {
            flags = Intent.FLAG_ACTIVITY_NEW_TASK or
                Intent.FLAG_ACTIVITY_REORDER_TO_FRONT or
                Intent.FLAG_ACTIVITY_SINGLE_TOP
            putExtra(EXTRA_FROM_ALARM_RING, true)
            putExtra(EXTRA_ALARM_ID, alarmId)
        }
    }

    private fun buildAlarmNotification(
        payload: AlarmPayload,
        fullScreenIntent: Intent
    ): Notification {
        val fullScreenPendingIntent = PendingIntent.getActivity(
            this,
            payload.id,
            fullScreenIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )

        val h12 = (payload.hour % 12).let { if (it == 0) 12 else it }
        val period = if (payload.hour < 12) "AM" else "PM"
        val formattedTime = String.format("%d:%02d %s", h12, payload.minute, period)
        val title = if (payload.label.isNotBlank()) "${payload.label} • $formattedTime" else "Alarm • $formattedTime"

        return NotificationCompat.Builder(this, CHANNEL_ID)
            .setSmallIcon(R.mipmap.ic_launcher)
            .setContentTitle(title)
            .setContentText("Tap to type wake-up phrase and stop alarm")
            .setPriority(NotificationCompat.PRIORITY_MAX)
            .setCategory(NotificationCompat.CATEGORY_ALARM)
            .setVisibility(NotificationCompat.VISIBILITY_PUBLIC)
            .setOngoing(true)
            .setAutoCancel(false)
            .setContentIntent(fullScreenPendingIntent)
            .setFullScreenIntent(fullScreenPendingIntent, true)
            .build()
    }

    private fun ensureNotificationChannel() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val nm = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
            if (nm.getNotificationChannel(CHANNEL_ID) == null) {
                val channel = NotificationChannel(
                    CHANNEL_ID,
                    "Alarms",
                    NotificationManager.IMPORTANCE_HIGH
                ).apply {
                    description = "Active ringing alarms"
                    setSound(null, null)
                    enableVibration(false)
                    lockscreenVisibility = Notification.VISIBILITY_PUBLIC
                }
                nm.createNotificationChannel(channel)
            }
        }
    }

    private fun extractPayload(intent: Intent): AlarmPayload? {
        val id = intent.getIntExtra(EXTRA_ALARM_ID, -1)
        if (id == -1) return null
        val stored = AlarmStorage.findAlarm(this, id)
        val scheduledAt = intent.getLongExtra(EXTRA_SCHEDULED_AT, System.currentTimeMillis())
        return stored?.copy(scheduledAtMillis = scheduledAt) ?: AlarmPayload(
            id = id,
            hour = intent.getIntExtra("hour", 7),
            minute = intent.getIntExtra("minute", 0),
            label = intent.getStringExtra("label") ?: "Alarm",
            phrase = intent.getStringExtra("phrase") ?: "I am awake",
            isEnabled = true,
            repeatDays = emptyList(),
            toneId = intent.getStringExtra("toneId") ?: "radar",
            vibrate = intent.getBooleanExtra("vibrate", true),
            fadeIn = intent.getBooleanExtra("fadeIn", true),
            scheduledAtMillis = scheduledAt
        )
    }

    override fun onDestroy() {
        stopToneAndVibration()
        releaseWakeLocks()
        super.onDestroy()
    }

    companion object {
        const val CHANNEL_ID = "alarm_ring_channel_v1"
        const val NOTIFICATION_ID = 4201
        const val ACTION_START = "com.aymen.myclock.app.ALARM_SERVICE_START"
        const val ACTION_STOP = "com.aymen.myclock.app.ALARM_SERVICE_STOP"
        const val EXTRA_ALARM_ID = "alarm_id"
        const val EXTRA_SCHEDULED_AT = "scheduled_at"
        const val EXTRA_FROM_ALARM_RING = "from_alarm_ring"

        @Volatile
        var activeAlarm: AlarmPayload? = null
            private set

        private val queuedAlarms = ArrayDeque<AlarmPayload>()

        @Volatile
        var alarmStateListener: ((AlarmPayload?) -> Unit)? = null

        fun stopService(context: Context, alarmId: Int = -1) {
            val intent = Intent(context, AlarmForegroundService::class.java).apply {
                action = ACTION_STOP
                putExtra(EXTRA_ALARM_ID, alarmId)
            }
            context.startService(intent)
        }
    }
}
