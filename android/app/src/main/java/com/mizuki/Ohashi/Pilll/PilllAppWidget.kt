package com.mizuki.Ohashi.Pilll

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.Context
import android.content.Intent
import android.content.SharedPreferences
import android.graphics.Typeface
import android.os.Build
import android.text.TextPaint
import android.util.Log
import android.view.View
import android.widget.RemoteViews
import com.mizuki.Ohashi.Pilll.Const
import java.lang.Integer.max
import java.time.Instant
import java.time.LocalDate
import java.time.ZoneId
import java.time.format.DateTimeFormatter
import java.time.temporal.ChronoUnit
import es.antonborri.home_widget.HomeWidgetProvider

/**
 * ウィジェットに出す今日 [today] のピルの番号を返す。
 * アプリが [pillSheetValueLastUpdateDate] に渡した番号 [todayPillNumberBase] に、その日から経った日数を足す。端末の日付が戻された時は足さない。
 * [pillSheetEndDisplayPillNumber] は利用者が決めた最後の番号で、決めていなければ 0。最後の番号を超えた後は、アプリが番号を渡し直すまで 1 を返す。
 */
internal fun todayPillNumber(todayPillNumberBase: Int, pillSheetValueLastUpdateDate: LocalDate, pillSheetEndDisplayPillNumber: Int, today: LocalDate): Int {
    val todayPillNumber = todayPillNumberBase + max(0, ChronoUnit.DAYS.between(pillSheetValueLastUpdateDate, today).toInt())
    return if (pillSheetEndDisplayPillNumber in 1 until todayPillNumber) 1 else todayPillNumber
}

/**
 * Implementation of App Widget functionality.
 */
class PilllAppWidget : HomeWidgetProvider() {
    override fun onReceive(context: Context?, intent: Intent?) {
        super.onReceive(context, intent)
    }

    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
        widgetData: SharedPreferences,
    ) {
        for (appWidgetId in appWidgetIds) {
            updateAppWidget(context, appWidgetManager, appWidgetId, widgetData)
        }
    }

    override fun onEnabled(context: Context) {
        // Enter relevant functionality for when the first widget is created
    }

    override fun onDisabled(context: Context) {
        // Enter relevant functionality for when the last widget is disabled
    }

    private fun updateAppWidget(context: Context, appWidgetManager: AppWidgetManager, appWidgetId: Int, sharedPreferences: SharedPreferences) {
        if (!sharedPreferences.getBoolean(Const.userIsPremiumOrTrial, false)) {
            val views = RemoteViews(context.packageName, R.layout.pilll_app_invalid_widget).apply {
                val pendingIntent: PendingIntent = PendingIntent.getActivity(
                    /* context = */ context,
                    /* requestCode = */  0,
                    /* intent = */ Intent(context, MainActivity::class.java),
                    /* flags = */ PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
                )
                setOnClickPendingIntent(R.id.widget_dummy_button, pendingIntent)
                // 値が無い間は、レイアウトに書いた端末の言語の訳 (widget_strings.xml) のまま出す
                sharedPreferences.getString(Const.widgetPremiumOnlyLabel, null)?.let { setTextViewText(R.id.widget_premium_only, it) }
            }

            appWidgetManager.updateAppWidget(appWidgetId, views)
            return
        }
        val views = RemoteViews(context.packageName, R.layout.pilll_app_widget).apply {
            val pendingIntent: PendingIntent = PendingIntent.getActivity(
                /* context = */ context,
                /* requestCode = */  0,
                /* intent = */ Intent(context, MainActivity::class.java),
                /* flags = */ PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            )
            setOnClickPendingIntent(R.id.widget_dummy_button, pendingIntent)
        }


        // アップデートの後にアプリを一度も開いていない間は値が無いため、端末の言語の訳 (widget_strings.xml) で補う
        val dayNumberFormat = sharedPreferences.getString(Const.widgetDayNumberFormat, null) ?: context.getString(R.string.widget_day_number_format)

        val now = LocalDate.now()
        val dayOfWeekName = now.format(DateTimeFormatter.ofPattern("EEEE"))
        views.setTextViewText(R.id.widget_weekday, dayOfWeekName)
        views.setTextViewText(R.id.widget_day, now.dayOfMonth.toString())
        views.setViewVisibility(R.id.widget_check_on, View.INVISIBLE)
        views.setViewVisibility(R.id.widget_status, View.GONE)
        // ランチャーは前回の更新で変えた View を使い回すため、ピルシートが無い時の表示を戻す
        views.setViewVisibility(R.id.widget_todayPillNumber, View.VISIBLE)
        views.setInt(R.id.widget_status, "setMaxLines", 2)

        var pillSheetValueLastUpdateDateEpochMilliSecond = sharedPreferences.getLong(Const.pillSheetValueLastUpdateDateTime, -1)
        Log.d("[DEBUG]", "pillSheetValueLastUpdateDateEpochMilliSecond: $pillSheetValueLastUpdateDateEpochMilliSecond")
        if (pillSheetValueLastUpdateDateEpochMilliSecond > 0) {
            // 値は lib/entity/pill_sheet_group.codegen.dart の PillSheetAppearanceMode の名前。sequential は cyclicSequential に変わる前の古い値
            val isSequential = sharedPreferences.getString(Const.settingPillSheetAppearanceMode, null) in setOf("sequential", "cyclicSequential")
            val todayPillNumberBase = if (isSequential) {
                sharedPreferences.getInt(Const.pillSheetGroupTodayPillNumber, 0)
            } else {
                sharedPreferences.getInt(Const.pillSheetTodayPillNumber, 0)
            }
            Log.d("[DEBUG]", "todayPillNumberBase: $todayPillNumberBase")
            if (todayPillNumberBase == 0) {
                // ピルシートが無い時は番号の代わりに文言を出す。番号の欄は1行で長い訳が切れるため、折り返す欄に出す
                views.setViewVisibility(R.id.widget_todayPillNumber, View.GONE)
                views.setInt(R.id.widget_status, "setMaxLines", 3)
                views.setTextViewText(
                    R.id.widget_status,
                    sharedPreferences.getString(Const.widgetPillSheetNotFoundLabel, null) ?: context.getString(R.string.widget_pill_sheet_not_found_label)
                )
                views.setViewVisibility(R.id.widget_status, View.VISIBLE)
            } else {
                views.setTextViewText(
                    R.id.widget_todayPillNumber,
                    displayTodayPillNumber(
                        context = context,
                        format = if (isSequential) {
                            dayNumberFormat
                        } else {
                            sharedPreferences.getString(Const.widgetPillNumberFormat, null) ?: context.getString(R.string.widget_pill_number_format)
                        },
                        todayPillNumber = todayPillNumber(
                            todayPillNumberBase = todayPillNumberBase,
                            pillSheetValueLastUpdateDate = Instant.ofEpochMilli(pillSheetValueLastUpdateDateEpochMilliSecond).atZone(ZoneId.systemDefault()).toLocalDate(),
                            pillSheetEndDisplayPillNumber = sharedPreferences.getInt(Const.pillSheetEndDisplayPillNumber, 0),
                            today = now,
                        ),
                    )
                )
            }
        }

        val pillSheetLastTakenDateMilliSecond = sharedPreferences.getLong(Const.pillSheetLastTakenDate, -1)
        if (pillSheetLastTakenDateMilliSecond > 0) {
            val pillSheetLastTakenDate = Instant.ofEpochMilli(pillSheetLastTakenDateMilliSecond).atZone(ZoneId.systemDefault()).toLocalDate()
            if (now.isEqual(pillSheetLastTakenDate)) {
                views.setViewVisibility(R.id.widget_check_on, View.VISIBLE)
                views.setTextViewText(
                    R.id.widget_status,
                    sharedPreferences.getString(Const.widgetAlreadyTakenLabel, null) ?: context.getString(R.string.widget_already_taken_label)
                )
                views.setViewVisibility(R.id.widget_status, View.VISIBLE)
            }
        }

        // Instruct the widget manager to update the widget
        appWidgetManager.updateAppWidget(appWidgetId, views)
    }

    /**
     * 番号の書式 [format] の `{number}` を [todayPillNumber] に置き換えた文を返す。
     * 訳が長い言語と大きい文字の設定では、省略記号で番号まで消えるため、番号の欄の幅に収まらない時は番号だけを返す。
     * 幅・文字の大きさ・太さは、TextView が描く値 (大きさは整数のピクセルに丸めた値) に揃えて比べる。揃えないと、収まる文言も収まらないと判定する。
     */
    private fun displayTodayPillNumber(context: Context, format: String, todayPillNumber: Int): String {
        val text = format.replace("{number}", todayPillNumber.toString())
        return if (
            TextPaint().apply {
                textSize = context.resources.getDimensionPixelSize(R.dimen.widget_today_pill_number_text_size).toFloat()
                // textFontWeight は API 28 で足された属性で、それより前の OS では TextView が標準の太さで描く
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
                    typeface = Typeface.create(Typeface.DEFAULT, context.resources.getInteger(R.integer.widget_today_pill_number_font_weight), false)
                }
            }.measureText(text) <= context.resources.getDimensionPixelSize(R.dimen.widget_today_pill_number_width)
        ) {
            text
        } else {
            todayPillNumber.toString()
        }
    }
}
