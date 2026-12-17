package com.aymen.myclock.app

import android.Manifest
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.os.PowerManager
import android.provider.Settings
import android.view.WindowManager
import androidx.core.app.ActivityCompat
import androidx.core.app.NotificationManagerCompat
import androidx.core.content.ContextCompat
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel
import org.json.JSONArray

class MainActivity : FlutterActivity() {

    private var eventSink: EventChannel.EventSink? = null
    private var previewPlayer: TonePlayerHelper? = null
    private var pendingNotificationPermissionResult: MethodChannel.Result? = null

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        applyLockScreenFlags(AlarmForegroundService.activeAlarm != null)
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        val fromAlarm = intent.getBooleanExtra(AlarmForegroundService.EXTRA_FROM_ALARM_RING, false)
        if (fromAlarm) {
            applyLockScreenFlags(true)
            AlarmForegroundService.activeAlarm?.let { emitAlarmEvent(it) }
        }
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        previewPlayer = TonePlayerHelper(this)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, METHOD_CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "syncAlarms" -> {
                        val rawJson = call.argument<String>("alarmsJson") ?: "[]"
                        val list = parseAlarmsJson(rawJson)
                        AlarmScheduler.syncAndReschedule(this, list)
                        result.success(true)
                    }
                    "getActiveRingingAlarm" -> {
                        result.success(AlarmForegroundService.activeAlarm?.toMap())
                    }
                    "stopRingingAlarm" -> {
                        val alarmId = call.argument<Int>("alarmId") ?: -1
                        AlarmForegroundService.stopService(this, alarmId)
                        applyLockScreenFlags(false)
                        result.success(true)
                    }
                    "previewTone" -> {
                        val toneId = call.argument<String>("toneId") ?: "radar"
                        previewPlayer?.play(toneId, looping = false, fadeIn = false, initialVolume = 0.8f)
                        result.success(true)
                    }
                    "stopPreviewTone" -> {
                        previewPlayer?.stop()
                        result.success(true)
                    }
                    "canScheduleExactAlarms" -> {
                        result.success(AlarmScheduler.canScheduleExact(this))
                    }
                    "requestExactAlarmsPermission" -> {
                        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                            val intent = Intent(Settings.ACTION_REQUEST_SCHEDULE_EXACT_ALARM).apply {
                                data = Uri.parse("package:$packageName")
                            }
                            startActivity(intent)
                        }
                        result.success(true)
                    }
                    "isIgnoringBatteryOptimizations" -> {
                        val pm = getSystemService(Context.POWER_SERVICE) as PowerManager
                        result.success(pm.isIgnoringBatteryOptimizations(packageName))
                    }
                    "requestIgnoreBatteryOptimizations" -> {
                        val intent = Intent(Settings.ACTION_REQUEST_IGNORE_BATTERY_OPTIMIZATIONS).apply {
                            data = Uri.parse("package:$packageName")
                        }
                        startActivity(intent)
                        result.success(true)
                    }
                    "hasNotificationPermission" -> {
                        val enabledInOs = NotificationManagerCompat.from(this).areNotificationsEnabled()
                        val runtimeGranted = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                            ContextCompat.checkSelfPermission(
                                this,
                                Manifest.permission.POST_NOTIFICATIONS
                            ) == PackageManager.PERMISSION_GRANTED
                        } else {
                            true
                        }
                        result.success(enabledInOs && runtimeGranted)
                    }
                    "openNotificationSettings" -> {
                        val intent = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                            Intent(Settings.ACTION_APP_NOTIFICATION_SETTINGS).apply {
                                putExtra(Settings.EXTRA_APP_PACKAGE, packageName)
                            }
                        } else {
                            Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS).apply {
                                data = Uri.parse("package:$packageName")
                            }
                        }
                        startActivity(intent)
                        result.success(true)
                    }
                    "requestNotificationPermission" -> {
                        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.TIRAMISU) {
                            result.success(true)
                        } else {
                            val granted = ContextCompat.checkSelfPermission(
                                this,
                                Manifest.permission.POST_NOTIFICATIONS
                            ) == PackageManager.PERMISSION_GRANTED
                            if (granted) {
                                result.success(true)
                            } else {
                                pendingNotificationPermissionResult?.success(false)
                                pendingNotificationPermissionResult = result
                                ActivityCompat.requestPermissions(
                                    this,
                                    arrayOf(Manifest.permission.POST_NOTIFICATIONS),
                                    REQ_POST_NOTIFICATIONS
                                )
                            }
                        }
                    }
                    "openAppSettings" -> {
                        val intent = Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS).apply {
                            data = Uri.parse("package:$packageName")
                        }
                        startActivity(intent)
                        result.success(true)
                    }
                    "startTimerNotification" -> {
                        val timerId = call.argument<Int>("timerId") ?: 1
                        val label = call.argument<String>("label") ?: "Focus Timer"
                        val endAtMillis = call.argument<Number>("endAtMillis")?.toLong()
                            ?: System.currentTimeMillis()
                        TimerForegroundService.start(this, label, endAtMillis)
                        AlarmScheduler.scheduleTimerEnd(this, timerId, label, endAtMillis)
                        result.success(true)
                    }
                    "stopTimerNotification" -> {
                        val timerId = call.argument<Int>("timerId") ?: 1
                        AlarmScheduler.cancelTimerEnd(this, timerId)
                        TimerForegroundService.stop(this)
                        result.success(true)
                    }
                    "playTimerCompleteChime" -> {
                        val label = call.argument<String>("label") ?: "Focus Timer"
                        TimerForegroundService.complete(this, label)
                        result.success(true)
                    }
                    else -> result.notImplemented()
                }
            }

        EventChannel(flutterEngine.dartExecutor.binaryMessenger, EVENT_CHANNEL)
            .setStreamHandler(object : EventChannel.StreamHandler {
                override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
                    eventSink = events
                    AlarmForegroundService.alarmStateListener = { payload ->
                        runOnUiThread {
                            if (payload != null) {
                                applyLockScreenFlags(true)
                                emitAlarmEvent(payload)
                            } else {
                                applyLockScreenFlags(false)
                                eventSink?.success(mapOf("type" to "alarm_stopped"))
                            }
                        }
                    }
                    AlarmReceiver.timerCompletedListener = { label ->
                        runOnUiThread {
                            eventSink?.success(
                                mapOf("type" to "timer_finished", "label" to label)
                            )
                        }
                    }
                }

                override fun onCancel(arguments: Any?) {
                    eventSink = null
                    AlarmForegroundService.alarmStateListener = null
                    AlarmReceiver.timerCompletedListener = null
                }
            })
    }

    private fun emitAlarmEvent(payload: AlarmPayload) {
        eventSink?.success(
            mapOf(
                "type" to "alarm_ringing",
                "alarm" to payload.toMap()
            )
        )
    }

    private fun applyLockScreenFlags(ringing: Boolean) {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O_MR1) {
            setShowWhenLocked(ringing)
            setTurnScreenOn(ringing)
        }
        if (ringing) {
            window.addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
        } else {
            window.clearFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
        }
    }

    private fun parseAlarmsJson(rawJson: String): List<AlarmPayload> {
        return try {
            val arr = JSONArray(rawJson)
            (0 until arr.length()).map { AlarmPayload.fromJson(arr.getJSONObject(it)) }
        } catch (_: Exception) {
            emptyList()
        }
    }

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray
    ) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        if (requestCode == REQ_POST_NOTIFICATIONS) {
            val granted = grantResults.isNotEmpty() &&
                grantResults[0] == PackageManager.PERMISSION_GRANTED
            pendingNotificationPermissionResult?.success(granted)
            pendingNotificationPermissionResult = null
        }
    }

    override fun onDestroy() {
        previewPlayer?.stop()
        super.onDestroy()
    }

    companion object {
        private const val METHOD_CHANNEL = "com.aymen.myclock.app/alarm_engine"
        private const val EVENT_CHANNEL = "com.aymen.myclock.app/alarm_events"
        private const val REQ_POST_NOTIFICATIONS = 5101
    }
}
