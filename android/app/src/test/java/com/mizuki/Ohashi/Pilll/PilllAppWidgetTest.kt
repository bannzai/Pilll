package com.mizuki.Ohashi.Pilll

import android.appwidget.AppWidgetManager
import android.content.SharedPreferences
import android.graphics.Rect
import android.view.View
import android.view.ViewGroup
import android.widget.TextView
import es.antonborri.home_widget.HomeWidgetPlugin
import java.io.File
import java.time.LocalDate
import java.time.ZoneId
import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.RuntimeEnvironment
import org.robolectric.Shadows.shadowOf
import org.robolectric.annotation.Config
import org.robolectric.annotation.GraphicsMode

/** [todayPillNumber] が返す、日付が進んだ後の番号のテスト */
class TodayPillNumberTest {
    /** 番号 5 を渡した日と今日から、今日の番号を求める */
    private fun todayPillNumberFromFive(pillSheetValueLastUpdateDate: String, today: String, pillSheetEndDisplayPillNumber: Int = 0 /* 最後の番号を決めていない利用者の値 */): Int =
        todayPillNumber(
            todayPillNumberBase = 5,
            pillSheetValueLastUpdateDate = LocalDate.parse(pillSheetValueLastUpdateDate),
            pillSheetEndDisplayPillNumber = pillSheetEndDisplayPillNumber,
            today = LocalDate.parse(today),
        )

    @Test
    fun `年をまたいだ翌日は1つ進む`() {
        assertEquals(6, todayPillNumberFromFive(pillSheetValueLastUpdateDate = "2026-12-31", today = "2027-01-01"))
    }

    @Test
    fun `月をまたいだ後は経った日数だけ進む`() {
        assertEquals(6, todayPillNumberFromFive(pillSheetValueLastUpdateDate = "2027-04-30", today = "2027-05-01"))
        assertEquals(8, todayPillNumberFromFive(pillSheetValueLastUpdateDate = "2027-02-27", today = "2027-03-02"))
        assertEquals(8, todayPillNumberFromFive(pillSheetValueLastUpdateDate = "2028-02-28", today = "2028-03-02"))
    }

    @Test
    fun `次の月の同じ日は1か月分進む`() {
        assertEquals(36, todayPillNumberFromFive(pillSheetValueLastUpdateDate = "2027-01-15", today = "2027-02-15"))
    }

    @Test
    fun `同じ月の中では経った日数だけ進む`() {
        assertEquals(5, todayPillNumberFromFive(pillSheetValueLastUpdateDate = "2027-01-10", today = "2027-01-10"))
        assertEquals(6, todayPillNumberFromFive(pillSheetValueLastUpdateDate = "2027-01-10", today = "2027-01-11"))
        assertEquals(35, todayPillNumberFromFive(pillSheetValueLastUpdateDate = "2027-01-01", today = "2027-01-31"))
    }

    @Test
    fun `端末の日付が戻された時は進まない`() {
        assertEquals(5, todayPillNumberFromFive(pillSheetValueLastUpdateDate = "2027-01-10", today = "2027-01-09"))
        assertEquals(5, todayPillNumberFromFive(pillSheetValueLastUpdateDate = "2027-02-01", today = "2027-01-31"))
    }

    @Test
    fun `最後の番号までは進み、超えたら1になる`() {
        assertEquals(6, todayPillNumberFromFive(pillSheetValueLastUpdateDate = "2026-12-31", today = "2027-01-01", pillSheetEndDisplayPillNumber = 6))
        assertEquals(1, todayPillNumberFromFive(pillSheetValueLastUpdateDate = "2026-12-31", today = "2027-01-02", pillSheetEndDisplayPillNumber = 6))
    }
}

/** MainActivity を起動せずに [PilllAppWidget] の更新だけを実行した時の表示のテスト */
// Robolectric の SDK 36 は Java 21 を要求し、CI の Java 17 では動かないため 35 で実行する
@RunWith(RobolectricTestRunner::class)
@Config(sdk = [35], qualifiers = "ja")
class PilllAppWidgetTest {
    /** プレミアムの利用者の値に [edit] を足した状態でウィジェットを更新し、描画された View を返す */
    private fun updatedWidgetView(edit: SharedPreferences.Editor.() -> Unit): View {
        HomeWidgetPlugin.getData(RuntimeEnvironment.getApplication()).edit().putBoolean(Const.userIsPremiumOrTrial, true).apply(edit).commit()
        return shadowOf(AppWidgetManager.getInstance(RuntimeEnvironment.getApplication())).run {
            getViewFor(createWidget(PilllAppWidget::class.java, R.layout.pilll_app_widget))
        }
    }

    /** 番号の表示の設定が [settingPillSheetAppearanceMode] で、シートの番号が 2、通しの番号が 30 の時にウィジェットに出る番号の文を返す */
    private fun todayPillNumberText(settingPillSheetAppearanceMode: String): String =
        updatedWidgetView {
            putString(Const.settingPillSheetAppearanceMode, settingPillSheetAppearanceMode)
            putInt(Const.pillSheetTodayPillNumber, 2)
            putInt(Const.pillSheetGroupTodayPillNumber, 30)
            // 実行中に日付が変わっても番号が進まないように、明日を更新した日にする
            putLong(Const.pillSheetValueLastUpdateDateTime, System.currentTimeMillis() + 24 * 60 * 60 * 1000)
        }.findViewById<TextView>(R.id.widget_todayPillNumber).text.toString()

    @Test
    fun `アプリの画面を開いていなくても今日の日付が出る`() {
        val dayBeforeUpdate = LocalDate.now().dayOfMonth.toString()
        val widgetDay = updatedWidgetView {}.findViewById<TextView>(R.id.widget_day).text.toString()
        // 更新の途中で日付が変わった時は、後の日付が出る
        assertTrue(widgetDay, widgetDay in setOf(dayBeforeUpdate, LocalDate.now().dayOfMonth.toString()))
    }

    /** 前回の更新が40日前、その時の番号が 5、最後の番号が [pillSheetEndDisplayPillNumber] の時にウィジェットに出る番号の文を返す */
    private fun todayPillNumberTextAfter40Days(pillSheetEndDisplayPillNumber: Int): String =
        updatedWidgetView {
            putInt(Const.pillSheetTodayPillNumber, 5)
            putInt(Const.pillSheetEndDisplayPillNumber, pillSheetEndDisplayPillNumber)
            putLong(Const.pillSheetValueLastUpdateDateTime, LocalDate.now().minusDays(40).atTime(12, 0).atZone(ZoneId.systemDefault()).toInstant().toEpochMilli())
        }.findViewById<TextView>(R.id.widget_todayPillNumber).text.toString()

    @Test
    fun `保存した前回の更新から経った日数だけ番号が進む`() {
        // 更新の途中で日付が変わった時は46番になる
        assertTrue(todayPillNumberTextAfter40Days(pillSheetEndDisplayPillNumber = 0) in setOf("45番", "46番"))
    }

    @Test
    fun `保存した最後の番号を超えたら1番になる`() {
        assertEquals("1番", todayPillNumberTextAfter40Days(pillSheetEndDisplayPillNumber = 28))
    }

    @Test
    fun `cyclicSequentialは通しの番号を何日目の書式で出す`() {
        assertEquals("30日目", todayPillNumberText(settingPillSheetAppearanceMode = "cyclicSequential"))
    }

    @Test
    fun `古い値のsequentialも通しの番号を何日目の書式で出す`() {
        assertEquals("30日目", todayPillNumberText(settingPillSheetAppearanceMode = "sequential"))
    }

    @Test
    fun `numberとdateはシートの番号を番の書式で出す`() {
        assertEquals("2番", todayPillNumberText(settingPillSheetAppearanceMode = "number"))
        assertEquals("2番", todayPillNumberText(settingPillSheetAppearanceMode = "date"))
    }

    /** ピルシートが無い時に、アプリが保存する値 (番号と服用日は無く、更新日時だけがある) を入れる */
    private fun SharedPreferences.Editor.putPillSheetNotFound() {
        remove(Const.pillSheetTodayPillNumber)
        remove(Const.pillSheetGroupTodayPillNumber)
        remove(Const.pillSheetLastTakenDate)
        putLong(Const.pillSheetValueLastUpdateDateTime, System.currentTimeMillis())
    }

    @Test
    fun `ピルシートが無い時は、番号と服用済みの印を出さずにアプリが保存した文言を出す`() {
        val view = updatedWidgetView {
            putPillSheetNotFound()
            putString(Const.widgetPillSheetNotFoundLabel, "No pill pack")
        }
        assertEquals(View.GONE, view.findViewById<View>(R.id.widget_todayPillNumber).visibility)
        assertEquals(View.INVISIBLE, view.findViewById<View>(R.id.widget_check_on).visibility)
        assertEquals(View.VISIBLE, view.findViewById<View>(R.id.widget_status).visibility)
        assertEquals("No pill pack", view.findViewById<TextView>(R.id.widget_status).text.toString())
    }

    @Test
    fun `ピルシートが無く、アプリが保存した文言も無い時は、端末の言語の文言を出す`() {
        assertEquals("シートがありません", updatedWidgetView { putPillSheetNotFound() }.findViewById<TextView>(R.id.widget_status).text.toString())
    }

    @Test
    fun `ピルシートが無い状態の後にピルシートを作ると、同じウィジェットに番号が出る`() {
        val application = RuntimeEnvironment.getApplication()
        val appWidgetManager = AppWidgetManager.getInstance(application)
        val sharedPreferences = HomeWidgetPlugin.getData(application)
        sharedPreferences.edit().putBoolean(Const.userIsPremiumOrTrial, true).apply { putPillSheetNotFound() }.commit()
        val appWidgetId = shadowOf(appWidgetManager).createWidget(PilllAppWidget::class.java, R.layout.pilll_app_widget)
        sharedPreferences.edit().putInt(Const.pillSheetTodayPillNumber, 2).commit()
        PilllAppWidget().onUpdate(application, appWidgetManager, intArrayOf(appWidgetId), sharedPreferences)

        val view = shadowOf(appWidgetManager).getViewFor(appWidgetId)
        assertEquals(View.VISIBLE, view.findViewById<View>(R.id.widget_todayPillNumber).visibility)
        assertEquals(View.GONE, view.findViewById<View>(R.id.widget_status).visibility)
    }

    @Test
    @GraphicsMode(GraphicsMode.Mode.NATIVE) // 文字の幅を実際のフォントで測るため
    fun `ピルシートが無い時の文言は、訳のあるどの言語でも途中で切れず日付にも重ならない`() {
        val resourceDirectories = File("src/main/res").listFiles { directory -> File(directory, "widget_strings.xml").exists() }.orEmpty()
        assertTrue(resourceDirectories.size > 1)
        assertEquals(
            emptyList<String>(),
            resourceDirectories.sorted().mapNotNull { directory ->
                RuntimeEnvironment.setQualifiers(directory.name.removePrefix("values").removePrefix("-"))
                val view = updatedWidgetView { putPillSheetNotFound() } as ViewGroup
                val size = View.MeasureSpec.makeMeasureSpec((160 * view.resources.displayMetrics.density).toInt(), View.MeasureSpec.EXACTLY)
                view.measure(size, size)
                view.layout(0, 0, view.measuredWidth, view.measuredHeight)
                val status = view.findViewById<TextView>(R.id.widget_status)
                val day = view.findViewById<TextView>(R.id.widget_day)
                val ellipsisCount = (0 until status.layout.lineCount).sumOf { status.layout.getEllipsisCount(it) }
                val statusTop = Rect().also { view.offsetDescendantRectToMyCoords(status, it) }.top
                // 日付は数字だけでベースラインより下に字が無いため、View の下端ではなくベースラインを字の下端とする
                val dayBottom = Rect(0, day.baseline, 0, day.baseline).also { view.offsetDescendantRectToMyCoords(day, it) }.top
                if (ellipsisCount == 0 && statusTop >= dayBottom) null else "${directory.name}: ${status.text} 切れた文字数=$ellipsisCount 文言の上端=$statusTop 日付の下端=$dayBottom"
            },
        )
    }
}
