package com.aymen.myclock.app

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.os.PowerManager
import androidx.core.content.ContextCompat

class AlarmReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent?) {
        val pm = context.getSystemService(Context.POWER_SERVICE) as PowerManager
        val wakeLock = pm.newWakeLock(
            PowerManager.PARTIAL_WAKE_LOCK,
            "MyClock::ReceiverWakeLock"
        ).apply { acquire(10_000L) }

        try {
            when (intent?.action) {
                AlarmScheduler.ACTION_FIRE_ALARM -> {
                    val alarmId = intent.getIntExtra(AlarmScheduler.EXTRA_ALARM_ID, -1)
                    if (alarmId == -1) return
                    val scheduledAt = intent.getLongExtra(
                        AlarmScheduler.EXTRA_SCHEDULED_AT,
                        System.currentTimeMillis()
                    )

                    val stored = AlarmStorage.findAlarm(context, alarmId)
                    if (stored != null) {
                        if (stored.repeatDays.isEmpty()) {
                            AlarmStorage.markDisabled(context, alarmId)
                        } else {
                            AlarmScheduler.scheduleAlarm(context, stored)
                        }
                    }

                    val serviceIntent = Intent(context, AlarmForegroundService::class.java).apply {
                        action = AlarmForegroundService.ACTION_START
                        putExtra(AlarmForegroundService.EXTRA_ALARM_ID, alarmId)
                        putExtra(AlarmForegroundService.EXTRA_SCHEDULED_AT, scheduledAt)
                    }
                    ContextCompat.startForegroundService(context, serviceIntent)
                }
                AlarmScheduler.ACTION_FIRE_TIMER -> {
                    val label = intent.getStringExtra(AlarmScheduler.EXTRA_TIMER_LABEL) ?: "Focus Timer"
                    TimerForegroundService.complete(context, label)
                    timerCompletedListener?.invoke(label)
                }
            }
        } finally {
            if (wakeLock.isHeld) {
                wakeLock.release()
            }
        }
    }

    companion object {
        @Volatile
        var timerCompletedListener: ((String) -> Unit)? = null
    }
}
