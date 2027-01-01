package com.mizuki.Ohashi.Pilll

abstract class Const {
    companion object {
        const val userIsPremiumOrTrial = "userIsPremiumOrTrial"

        const val pillSheetGroupTodayPillNumber = "pillSheetGroupTodayPillNumber"
        const val pillSheetTodayPillNumber = "pillSheetTodayPillNumber"
        const val pillSheetEndDisplayPillNumber = "pillSheetEndDisplayPillNumber"

        // Epoch milli second
        const val pillSheetLastTakenDate = "pillSheetLastTakenDate"

        // Epoch milli second
        const val pillSheetValueLastUpdateDateTime = "pillSheetValueLastUpdateDateTime"

        const val settingPillSheetAppearanceMode =
            "settingPillSheetAppearanceMode" // number or date or sequential or cyclicSequential

        /** ピルの番号の書式のキー。値は lib/native/widget.dart がアプリの表示言語で渡す */
        const val widgetPillNumberFormat = "widgetPillNumberFormat"

        /** 何日目かの書式のキー。値は lib/native/widget.dart がアプリの表示言語で渡す */
        const val widgetDayNumberFormat = "widgetDayNumberFormat"

        /** 服用を終えたことを表す文言のキー。値は lib/native/widget.dart がアプリの表示言語で渡す */
        const val widgetAlreadyTakenLabel = "widgetAlreadyTakenLabel"

        /** ピルシートが無いことを表す文言のキー。値は lib/native/widget.dart がアプリの表示言語で渡す */
        const val widgetPillSheetNotFoundLabel = "widgetPillSheetNotFoundLabel"

        /** ウィジェットがプレミアム会員だけの機能であることを表す文言のキー。値は lib/native/widget.dart がアプリの表示言語で渡す */
        const val widgetPremiumOnlyLabel = "widgetPremiumOnlyLabel"
    }
}