import Foundation
import WidgetKit

struct Entry: TimelineEntry {
  // Timeline Entry required property
  let date: Date

  // PillSheet property
  let pillSheetTodayPillNumber: Int?
  let pillSheetGroupTodayPillNumber: Int?
  let pillSheetEndDisplayPillNumber: Int?
  let pillSheetLastTakenDate: Date?

  // Setting property
  var settingPillSheetAppearanceMode: SettingPillSheetAppearanceMode = .number
  enum SettingPillSheetAppearanceMode: String {
    case number, date, sequential, cyclicSequential
  }

  // Timestamp
  let pillSheetValueLastUpdateDateTime: Date?

  // Localized text property
  /// ピルの番号の書式。`{number}` を番号に置き換えて使う
  let pillNumberFormat: String
  /// 何日目かの書式。`{number}` を日数に置き換えて使う
  let dayNumberFormat: String
  /// 服用を終えたことを表す文言
  let alreadyTakenLabel: String
  /// ピルシートが無いことを表す文言
  let pillSheetNotFoundLabel: String
  /// ウィジェットがプレミアム会員だけの機能であることを表す文言
  let premiumOnlyLabel: String

  init(date: Date) {
    self.date = date

    func contains(_ key: String) -> Bool {
      UserDefaults(suiteName: Plist.appGroupKey)?.dictionaryRepresentation().keys.contains(key) == true
    }

    if contains(Const.pillSheetTodayPillNumber), let pillSheetTodayPillNumber = UserDefaults(suiteName: Plist.appGroupKey)?.integer(forKey: Const.pillSheetTodayPillNumber) {
      self.pillSheetTodayPillNumber = pillSheetTodayPillNumber
    } else {
      self.pillSheetTodayPillNumber = nil
    }

    if contains(Const.pillSheetGroupTodayPillNumber), let pillSheetGroupTodayPillNumber = UserDefaults(suiteName: Plist.appGroupKey)?.integer(forKey: Const.pillSheetGroupTodayPillNumber) {
      self.pillSheetGroupTodayPillNumber = pillSheetGroupTodayPillNumber
    } else {
      self.pillSheetGroupTodayPillNumber = nil
    }

    if contains(Const.pillSheetEndDisplayPillNumber), let pillSheetEndDisplayPillNumber = UserDefaults(suiteName: Plist.appGroupKey)?.integer(forKey: Const.pillSheetEndDisplayPillNumber) {
      self.pillSheetEndDisplayPillNumber = pillSheetEndDisplayPillNumber
    } else {
      self.pillSheetEndDisplayPillNumber = nil
    }

    if contains(Const.pillSheetLastTakenDate), let pillSheetLastTakenDateEpochMilliSecond = UserDefaults(suiteName: Plist.appGroupKey)?.integer(forKey: Const.pillSheetLastTakenDate) {
      self.pillSheetLastTakenDate = Date(timeIntervalSince1970: TimeInterval(pillSheetLastTakenDateEpochMilliSecond / 1000))
    } else {
      self.pillSheetLastTakenDate = nil
    }

    if contains(Const.settingPillSheetAppearanceMode), let settingPillSheetAppearanceMode = UserDefaults(suiteName: Plist.appGroupKey)?.string(forKey: Const.settingPillSheetAppearanceMode) {
      self.settingPillSheetAppearanceMode = .init(rawValue: settingPillSheetAppearanceMode) ?? .number
    }

    if contains(Const.pillSheetValueLastUpdateDateTime), let pillSheetValueLastUpdateDateTimeEpochMilliSecond = UserDefaults(suiteName: Plist.appGroupKey)?.integer(forKey: Const.pillSheetValueLastUpdateDateTime) {
      self.pillSheetValueLastUpdateDateTime = Date(timeIntervalSince1970: TimeInterval(pillSheetValueLastUpdateDateTimeEpochMilliSecond / 1000))
    } else {
      self.pillSheetValueLastUpdateDateTime = nil
    }

    // アップデートの後にアプリを一度も開いていない間は値が無いため、端末の言語の訳 (Localizable.xcstrings) で補う
    self.pillNumberFormat = UserDefaults(suiteName: Plist.appGroupKey)?.string(forKey: Const.widgetPillNumberFormat) ?? NSLocalizedString("withNumber", comment: "")
    self.dayNumberFormat = UserDefaults(suiteName: Plist.appGroupKey)?.string(forKey: Const.widgetDayNumberFormat) ?? NSLocalizedString("withDay", comment: "")
    self.alreadyTakenLabel = UserDefaults(suiteName: Plist.appGroupKey)?.string(forKey: Const.widgetAlreadyTakenLabel) ?? NSLocalizedString("alreadyTaken", comment: "")
    self.pillSheetNotFoundLabel = UserDefaults(suiteName: Plist.appGroupKey)?.string(forKey: Const.widgetPillSheetNotFoundLabel) ?? NSLocalizedString("homeWidgetPillSheetNotFound", comment: "")
    self.premiumOnlyLabel = UserDefaults(suiteName: Plist.appGroupKey)?.string(forKey: Const.widgetPremiumOnlyLabel) ?? NSLocalizedString("homeWidgetPremiumOnly", comment: "")
  }

}

extension Entry {
  private var todayPillNumber: Int? {
    guard let pillSheetValueLastUpdateDateTime = pillSheetValueLastUpdateDateTime else {
      return nil
    }

    let todayPillNumberBase: Int
    switch settingPillSheetAppearanceMode {
    case .number, .date:
      guard let pillSheetTodayPillNumber = pillSheetTodayPillNumber else {
        return nil
      }
      todayPillNumberBase = pillSheetTodayPillNumber
    case .sequential, .cyclicSequential:
      guard let recordedPillSheetGroupTodayPillNumber = pillSheetGroupTodayPillNumber else {
        return nil
      }
      todayPillNumberBase = recordedPillSheetGroupTodayPillNumber
    }

    // 夏時間が0時に始まる地域 (America/Santiago など) では、その日の始まりが1時になり、startOfDay どうしの差は翌日までが0日になる。どの地域にもある正午どうしで数える
    guard let pillSheetValueLastUpdateNoon = calendar.date(bySettingHour: 12, minute: 0, second: 0, of: pillSheetValueLastUpdateDateTime),
          let noon = calendar.date(bySettingHour: 12, minute: 0, second: 0, of: date),
          let diff = calendar.dateComponents([.day], from: pillSheetValueLastUpdateNoon, to: noon).day else {
      return todayPillNumberBase
    }
    let todayPillNumber = todayPillNumberBase + max(0, diff)

    if let pillSheetEndDisplayPillNumber = pillSheetEndDisplayPillNumber, todayPillNumber > pillSheetEndDisplayPillNumber {
      // 更新されるまで常に1で良い
      return 1
    } else {
      return todayPillNumber
    }
  }

  private var alreadyTaken: Bool {
    guard let pillSheetLastTakenDate = pillSheetLastTakenDate else {
      return false
    }
    return calendar.isDate(date, inSameDayAs: pillSheetLastTakenDate)
  }

  /// 今日のピルの番号 [todayPillNumber] を、番号の表示の設定に合った書式の文にする
  func displayTodayPillNumber(todayPillNumber: Int) -> String {
    let format: String
    switch settingPillSheetAppearanceMode {
    case .number, .date:
      format = pillNumberFormat
    case .sequential, .cyclicSequential:
      format = dayNumberFormat
    }
    return format.replacingOccurrences(of: "{number}", with: "\(todayPillNumber)")
  }

  var status: Status {
    guard let userIsPremium = UserDefaults(suiteName: Plist.appGroupKey)?.bool(forKey: Const.userIsPremiumOrTrial), userIsPremium else {
      return .userIsNotPremiumOrTrial
    }

    return .pill(todayPillNumber: todayPillNumber, alreadyTaken: alreadyTaken)
  }
}
