package com.aymen.myclock.app

import android.content.Context
import org.json.JSONArray
import org.json.JSONObject

data class AlarmPayload(
    val id: Int,
    val hour: Int,
    val minute: Int,
    val label: String,
    val phrase: String,
    val isEnabled: Boolean,
    val repeatDays: List<Int>,
    val toneId: String,
    val vibrate: Boolean,
    val fadeIn: Boolean,
    val scheduledAtMillis: Long = System.currentTimeMillis()
) {
    fun toMap(): Map<String, Any?> = mapOf(
        "id" to id,
        "hour" to hour,
        "minute" to minute,
        "label" to label,
        "phrase" to phrase,
        "isEnabled" to isEnabled,
        "repeatDays" to repeatDays,
        "toneId" to toneId,
        "vibrate" to vibrate,
        "fadeIn" to fadeIn,
        "scheduledAtMillis" to scheduledAtMillis
    )

    fun toJson(): JSONObject = JSONObject().apply {
        put("id", id)
        put("hour", hour)
        put("minute", minute)
        put("label", label)
        put("phrase", phrase)
        put("isEnabled", isEnabled)
        put("repeatDays", JSONArray(repeatDays))
        put("toneId", toneId)
        put("vibrate", vibrate)
        put("fadeIn", fadeIn)
        put("scheduledAtMillis", scheduledAtMillis)
    }

    companion object {
        fun fromJson(obj: JSONObject): AlarmPayload {
            val daysArr = obj.optJSONArray("repeatDays") ?: JSONArray()
            val days = mutableListOf<Int>()
            for (i in 0 until daysArr.length()) {
                days.add(daysArr.getInt(i))
            }
            return AlarmPayload(
                id = obj.getInt("id"),
                hour = obj.getInt("hour"),
                minute = obj.getInt("minute"),
                label = obj.optString("label", "Alarm"),
                phrase = obj.optString("phrase", "I am awake"),
                isEnabled = obj.optBoolean("isEnabled", true),
                repeatDays = days,
                toneId = obj.optString("toneId", "radar"),
                vibrate = obj.optBoolean("vibrate", true),
                fadeIn = obj.optBoolean("fadeIn", true),
                scheduledAtMillis = obj.optLong("scheduledAtMillis", System.currentTimeMillis())
            )
        }
    }
}

object AlarmStorage {
    private const val PREFS_NAME = "my_clock_native_alarms"
    private const val KEY_ALARMS = "alarms_json"

    fun saveAlarms(context: Context, alarms: List<AlarmPayload>) {
        val arr = JSONArray()
        alarms.forEach { arr.put(it.toJson()) }
        context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            .edit()
            .putString(KEY_ALARMS, arr.toString())
            .apply()
    }

    fun loadAlarms(context: Context): List<AlarmPayload> {
        val raw = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            .getString(KEY_ALARMS, null) ?: return emptyList()
        return try {
            val arr = JSONArray(raw)
            (0 until arr.length()).map { AlarmPayload.fromJson(arr.getJSONObject(it)) }
        } catch (_: Exception) {
            emptyList()
        }
    }

    fun findAlarm(context: Context, alarmId: Int): AlarmPayload? =
        loadAlarms(context).firstOrNull { it.id == alarmId }

    fun markDisabled(context: Context, alarmId: Int) {
        val updated = loadAlarms(context).map {
            if (it.id == alarmId) it.copy(isEnabled = false) else it
        }
        saveAlarms(context, updated)
    }
}
