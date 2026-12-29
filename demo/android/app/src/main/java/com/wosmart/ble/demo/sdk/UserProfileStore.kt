package com.wosmart.ble.demo.sdk

import android.content.Context
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.net.Uri
import androidx.compose.ui.graphics.Color
import com.wosmart.ble.sdk.generated.WSGender
import java.io.File
import java.io.FileOutputStream
import java.util.Calendar
import kotlin.math.max
import kotlin.math.roundToInt

data class AvatarPreset(
    val id: Int,
    val emoji: String,
    val startColor: Color,
    val endColor: Color,
)

val AVATAR_PRESETS = listOf(
    AvatarPreset(0, "🏃", Color(0xFF2563EB), Color(0xFF4F46E5)),
    AvatarPreset(1, "🌿", Color(0xFF059669), Color(0xFF14B8A6)),
    AvatarPreset(2, "🌙", Color(0xFF6D28D9), Color(0xFF8B5CF6)),
    AvatarPreset(3, "🔥", Color(0xFFE11D48), Color(0xFFF97316)),
    AvatarPreset(4, "🌊", Color(0xFF0284C7), Color(0xFF06B6D4)),
)

data class LocalUserProfile(
    val nickname: String = "Alex",
    val gender: WSGender = WSGender.male,
    val birthYear: Int = 1998,
    val heightCm: Int = 175,
    val weightKg: Int = 67,
    val stepGoal: Int = 8000,
    val sleepGoalHours: Float = 8.0f,
    val calorieGoal: Int = 400,
    val avatarPresetId: Int = 0,
    val avatarFilePath: String? = null,
    val autoSyncOnConnect: Boolean = true,
    val preferMetric: Boolean = true,
    val preferCelsius: Boolean = true,
    val prefer24Hour: Boolean = true,
) {
    val age: Int
        get() = (Calendar.getInstance().get(Calendar.YEAR) - birthYear).coerceIn(1, 120)

    val bmi: Double
        get() {
            val h = (heightCm.coerceAtLeast(100)) / 100.0
            return weightKg.coerceAtLeast(25) / (h * h)
        }

    fun bmiStatus(): String = when {
        bmi < 18.5 -> DisplayLabels.t("偏瘦", "Underweight")
        bmi < 24.0 -> DisplayLabels.t("正常", "Normal")
        bmi < 28.0 -> DisplayLabels.t("偏重", "Overweight")
        else -> DisplayLabels.t("偏胖", "Obese")
    }

    fun genderLabel(): String = when (gender) {
        WSGender.female -> DisplayLabels.t("女", "Female")
        else -> DisplayLabels.t("男", "Male")
    }

    fun preset(): AvatarPreset = AVATAR_PRESETS.firstOrNull { it.id == avatarPresetId } ?: AVATAR_PRESETS.first()
}

object UserProfileStore {
    private const val PREFS_NAME = "fitkeep_user_profile"
    private const val AVATAR_FILE_NAME = "avatar.jpg"

    private const val KEY_NICKNAME = "nickname"
    private const val KEY_GENDER = "gender"
    private const val KEY_BIRTH_YEAR = "birth_year"
    private const val KEY_HEIGHT_CM = "height_cm"
    private const val KEY_WEIGHT_KG = "weight_kg"
    private const val KEY_STEP_GOAL = "step_goal"
    private const val KEY_SLEEP_GOAL = "sleep_goal_hours"
    private const val KEY_CALORIE_GOAL = "calorie_goal"
    private const val KEY_AVATAR_PRESET = "avatar_preset_id"
    private const val KEY_AVATAR_PATH = "avatar_file_path"
    private const val KEY_AUTO_SYNC = "auto_sync_on_connect"
    private const val KEY_METRIC = "prefer_metric"
    private const val KEY_CELSIUS = "prefer_celsius"
    private const val KEY_24H = "prefer_24h"

    fun load(context: Context): LocalUserProfile {
        val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
        val storedPath = prefs.getString(KEY_AVATAR_PATH, null)?.takeIf { File(it).exists() }
        val genderStr = prefs.getString(KEY_GENDER, WSGender.male.name)
        val gender = if (genderStr == WSGender.female.name) WSGender.female else WSGender.male
        return LocalUserProfile(
            nickname = prefs.getString(KEY_NICKNAME, null)?.takeIf { it.isNotBlank() } ?: "Alex",
            gender = gender,
            birthYear = prefs.getInt(KEY_BIRTH_YEAR, 1998).coerceIn(1930, 2020),
            heightCm = prefs.getInt(KEY_HEIGHT_CM, 175).coerceIn(100, 230),
            weightKg = prefs.getInt(KEY_WEIGHT_KG, 67).coerceIn(25, 200),
            stepGoal = prefs.getInt(KEY_STEP_GOAL, 8000).coerceIn(1000, 100_000),
            sleepGoalHours = prefs.getFloat(KEY_SLEEP_GOAL, 8.0f).coerceIn(4.0f, 12.0f),
            calorieGoal = prefs.getInt(KEY_CALORIE_GOAL, 400).coerceIn(100, 5000),
            avatarPresetId = prefs.getInt(KEY_AVATAR_PRESET, 0).coerceIn(0, AVATAR_PRESETS.lastIndex),
            avatarFilePath = storedPath,
            autoSyncOnConnect = prefs.getBoolean(KEY_AUTO_SYNC, true),
            preferMetric = prefs.getBoolean(KEY_METRIC, true),
            preferCelsius = prefs.getBoolean(KEY_CELSIUS, true),
            prefer24Hour = prefs.getBoolean(KEY_24H, true),
        )
    }

    fun save(context: Context, profile: LocalUserProfile) {
        context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            .edit()
            .putString(KEY_NICKNAME, profile.nickname.trim().ifBlank { "Alex" })
            .putString(KEY_GENDER, profile.gender.name)
            .putInt(KEY_BIRTH_YEAR, profile.birthYear.coerceIn(1930, 2020))
            .putInt(KEY_HEIGHT_CM, profile.heightCm.coerceIn(100, 230))
            .putInt(KEY_WEIGHT_KG, profile.weightKg.coerceIn(25, 200))
            .putInt(KEY_STEP_GOAL, profile.stepGoal.coerceIn(1000, 100_000))
            .putFloat(KEY_SLEEP_GOAL, profile.sleepGoalHours.coerceIn(4.0f, 12.0f))
            .putInt(KEY_CALORIE_GOAL, profile.calorieGoal.coerceIn(100, 5000))
            .putInt(KEY_AVATAR_PRESET, profile.avatarPresetId.coerceIn(0, AVATAR_PRESETS.lastIndex))
            .putString(KEY_AVATAR_PATH, profile.avatarFilePath)
            .putBoolean(KEY_AUTO_SYNC, profile.autoSyncOnConnect)
            .putBoolean(KEY_METRIC, profile.preferMetric)
            .putBoolean(KEY_CELSIUS, profile.preferCelsius)
            .putBoolean(KEY_24H, profile.prefer24Hour)
            .apply()
    }

    /** Copies and downscales picked photo to app internal filesDir/avatar.jpg so it persists locally. */
    fun saveLocalAvatar(context: Context, sourceUri: Uri): String? {
        return runCatching {
            val rawBitmap = context.contentResolver.openInputStream(sourceUri)?.use { input ->
                BitmapFactory.decodeStream(input)
            } ?: return null
            val maxDim = 512
            val scale = maxDim.toFloat() / max(rawBitmap.width, rawBitmap.height).coerceAtLeast(1)
            val bitmap = if (scale < 1f) {
                Bitmap.createScaledBitmap(
                    rawBitmap,
                    (rawBitmap.width * scale).roundToInt().coerceAtLeast(1),
                    (rawBitmap.height * scale).roundToInt().coerceAtLeast(1),
                    true,
                ).also { rawBitmap.recycle() }
            } else {
                rawBitmap
            }
            val outFile = File(context.filesDir, AVATAR_FILE_NAME)
            FileOutputStream(outFile).use { fos ->
                bitmap.compress(Bitmap.CompressFormat.JPEG, 88, fos)
            }
            bitmap.recycle()
            outFile.absolutePath
        }.getOrNull()
    }

    fun deleteLocalAvatar(context: Context) {
        runCatching {
            val file = File(context.filesDir, AVATAR_FILE_NAME)
            if (file.exists()) file.delete()
        }
    }
}
