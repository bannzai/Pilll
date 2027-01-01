import Foundation

enum Const {
    static let widgetKind = "com.mizuki.Ohashi.Pilll.widget"

    static let userIsPremiumOrTrial = "userIsPremiumOrTrial"

    static let pillSheetGroupTodayPillNumber = "pillSheetGroupTodayPillNumber"
    static let pillSheetTodayPillNumber = "pillSheetTodayPillNumber"
    static let pillSheetEndDisplayPillNumber = "pillSheetEndDisplayPillNumber"
    // Epoch milli second
    static let pillSheetLastTakenDate = "pillSheetLastTakenDate"
    // Epoch milli second
    static let pillSheetValueLastUpdateDateTime = "pillSheetValueLastUpdateDateTime"

    static let settingPillSheetAppearanceMode = "settingPillSheetAppearanceMode" // number or date or sequential or cyclicSequential

    /// ピルの番号の書式のキー。値は lib/native/widget.dart がアプリの表示言語で渡す
    static let widgetPillNumberFormat = "widgetPillNumberFormat"
    /// 何日目かの書式のキー。値は lib/native/widget.dart がアプリの表示言語で渡す
    static let widgetDayNumberFormat = "widgetDayNumberFormat"
    /// 服用を終えたことを表す文言のキー。値は lib/native/widget.dart がアプリの表示言語で渡す
    static let widgetAlreadyTakenLabel = "widgetAlreadyTakenLabel"
    /// ピルシートが無いことを表す文言のキー。値は lib/native/widget.dart がアプリの表示言語で渡す
    static let widgetPillSheetNotFoundLabel = "widgetPillSheetNotFoundLabel"
    /// ウィジェットがプレミアム会員だけの機能であることを表す文言のキー。値は lib/native/widget.dart がアプリの表示言語で渡す
    static let widgetPremiumOnlyLabel = "widgetPremiumOnlyLabel"
}

enum Plist {
    static var appGroupKey: String {
        Bundle.main.infoDictionary!["AppGroupKey"] as! String
    }
}
