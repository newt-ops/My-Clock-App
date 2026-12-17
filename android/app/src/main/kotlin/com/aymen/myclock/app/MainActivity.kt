package com.aymen.myclock.app

import android.Manifest
import android.app.NotificationManager
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.os.PowerManager
import android.provider.Settings
import android.view.KeyEvent
import android.view.WindowManager
import androidx.activity.OnBackPressedCallback
import androidx.core.app.ActivityCompat
import androidx.core.app.NotificationManagerCompat
import androidx.core.content.ContextCompat
import androidx.core.view.WindowCompat
import androidx.core.view.WindowInsetsCompat
import androidx.core.view.WindowInsetsControllerCompat
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel
import org.json.JSONArray

class MainActivity : FlutterFragmentActivity() {

    private var eventSink: EventChannel.EventSink? = null
    private var previewPlayer: TonePlayerHelper? = null
    private var pendingNotificationPermissionResult: MethodChannel.Result? = null

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        WindowCompat.setDecorFitsSystemWindows(window, false)
        applyLockScreenFlags(AlarmForegroundService.activeAlarm != null)

        // Intercept Android system back button / predictive back gesture whenever an alarm is ringing
        onBackPressedDispatcher.addCallback(
            this,
            object : OnBackPressedCallback(true) {
                override fun handleOnBackPressed() {
                    if (AlarmForegroundService.activeAlarm != null) {
                        // Swallow back press so user cannot skip the ringing alarm
                        return
                    }
                    isEnabled = false
                    onBackPressedDispatcher.onBackPressed()
                    isEnabled = true
                }
            }
        )
    }

    override fun onKeyDown(keyCode: Int, event: KeyEvent?): Boolean {
        if (keyCode == KeyEvent.KEYCODE_BACK && AlarmForegroundService.activeAlarm != null) {
            return true
        }
        return super.onKeyDown(keyCode, event)
    }

    override fun onUserLeaveHint() {
        super.onUserLeaveHint()
        // If user presses Home / Recents while an alarm is actively ringing and overlay permission is granted,
        // bring MainActivity back immediately so the alarm remains un-skippable.
        val active = AlarmForegroundService.activeAlarm
        if (active != null && (Build.VERSION.SDK_INT < Build.VERSION_CODES.Q || Settings.canDrawOverlays(this))) {
            val relaunch = Intent(this, MainActivity::class.java).apply {
                flags = Intent.FLAG_ACTIVITY_NEW_TASK or
                    Intent.FLAG_ACTIVITY_REORDER_TO_FRONT or
                    Intent.FLAG_ACTIVITY_SINGLE_TOP
                putExtra(AlarmForegroundService.EXTRA_FROM_ALARM_RING, true)
                putExtra(AlarmForegroundService.EXTRA_ALARM_ID, active.id)
            }
            window.decorView.postDelayed({
                if (AlarmForegroundService.activeAlarm != null) {
                    try {
                        startActivity(relaunch)
                    } catch (_: Exception) {
                    }
                }
            }, 150L)
        }
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        val fromAlarm = intent.getBooleanExtra(AlarmForegroundService.EXTRA_FROM_ALARM_RING, false)
        if (fromAlarm || AlarmForegroundService.activeAlarm != null) {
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
                    "canDrawOverlays" -> {
                        result.success(
                            Build.VERSION.SDK_INT < Build.VERSION_CODES.M ||
                                Settings.canDrawOverlays(this)
                        )
                    }
                    "requestDrawOverlaysPermission" -> {
                        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                            val intent = Intent(Settings.ACTION_MANAGE_OVERLAY_PERMISSION).apply {
                                data = Uri.parse("package:$packageName")
                            }
                            startActivity(intent)
                        }
                        result.success(true)
                    }
                    "canUseFullScreenIntent" -> {
                        val allowed = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE) {
                            val nm = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
                            nm.canUseFullScreenIntent()
                        } else {
                            true
                        }
                        result.success(allowed)
                    }
                    "requestFullScreenIntentPermission" -> {
                        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE) {
                            val intent = Intent(Settings.ACTION_MANAGE_APP_USE_FULL_SCREEN_INTENT).apply {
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

    @Suppress("DEPRECATION")
    private fun applyLockScreenFlags(ringing: Boolean) {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O_MR1) {
            setShowWhenLocked(ringing)
            setTurnScreenOn(ringing)
        }
        val controller = WindowCompat.getInsetsController(window, window.decorView)
        if (ringing) {
            window.addFlags(
                WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON or
                    WindowManager.LayoutParams.FLAG_SHOW_WHEN_LOCKED or
                    WindowManager.LayoutParams.FLAG_TURN_SCREEN_ON or
                    WindowManager.LayoutParams.FLAG_ALLOW_LOCK_WHILE_SCREEN_ON
            )
            controller.systemBarsBehavior =
                WindowInsetsControllerCompat.BEHAVIOR_SHOW_TRANSIENT_BARS_BY_SWIPE
            controller.hide(WindowInsetsCompat.Type.systemBars())
        } else {
            window.clearFlags(
                WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON or
                    WindowManager.LayoutParams.FLAG_SHOW_WHEN_LOCKED or
                    WindowManager.LayoutParams.FLAG_TURN_SCREEN_ON or
                    WindowManager.LayoutParams.FLAG_ALLOW_LOCK_WHILE_SCREEN_ON
            )
            controller.show(WindowInsetsCompat.Type.systemBars())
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
