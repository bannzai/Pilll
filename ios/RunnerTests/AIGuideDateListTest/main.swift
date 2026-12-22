import Foundation

// ios/Runner/AIGuide.swift の AIGuide.dateList のテスト。Runner に XCTest の target が無いため、
// swiftc で AIGuide.swift と一緒にコンパイルして実行する (.github/workflows/ci.yml の test-ios-ai-guide-date-list)。
// 期待と違う行があれば内容を出し、終了コード 1 で終わる

/// 期待と違った確認の数
var failureCount = 0

/// [actual] が [expected] と同じかを確かめ、違えば [name] と両方の値を出す
func expectEqual(actual: String?, expected: String, name: String) {
  if actual != expected {
    failureCount += 1
    print("FAIL: \(name)\n  expected: \(expected)\n  actual:   \(actual ?? "nil")")
  }
}

/// 日本時間の [year]-[month]-[day] 0 時を、[identifier] の暦法の Calendar と一緒に返す
func todayAndCalendar(year: Int, month: Int, day: Int, identifier: Calendar.Identifier) -> (Date, Calendar) {
  var gregorian = Calendar(identifier: .gregorian)
  gregorian.timeZone = TimeZone(identifier: "Asia/Tokyo")!
  var calendar = Calendar(identifier: identifier)
  calendar.timeZone = TimeZone(identifier: "Asia/Tokyo")!
  return (gregorian.date(from: DateComponents(year: year, month: month, day: day))!, calendar)
}

/// AIGuide.dateList を 1 行ずつに分けて返す
func dateListLines(year: Int, month: Int, day: Int, identifier: Calendar.Identifier = .gregorian) -> [String] {
  let (today, calendar) = todayAndCalendar(year: year, month: month, day: day, identifier: identifier)
  return AIGuide.dateList(today: today, calendar: calendar).components(separatedBy: "\n")
}

// 今日が日曜 (週の最初の日): 今日から土曜までが今週、次の日曜から来週、その次の日曜から再来週、3 週間後の日曜は呼び方なし
do {
  let lines = dateListLines(year: 2026, month: 12, day: 6)
  expectEqual(actual: String(lines.count), expected: "22", name: "日曜: 今日から 21 日後までの 22 行")
  expectEqual(actual: lines[0], expected: "2026-12-06 (日) 今日 今週", name: "日曜: 今日")
  expectEqual(actual: lines[1], expected: "2026-12-07 (月) 明日 今週", name: "日曜: 明日")
  expectEqual(actual: lines[2], expected: "2026-12-08 (火) 明後日 今週", name: "日曜: 明後日")
  expectEqual(actual: lines[3], expected: "2026-12-09 (水) 今週", name: "日曜: 3 日後は日の呼び方なし")
  expectEqual(actual: lines[6], expected: "2026-12-12 (土) 今週", name: "日曜: 今週の最後の土曜")
  expectEqual(actual: lines[7], expected: "2026-12-13 (日) 来週", name: "日曜: 来週の最初の日曜")
  expectEqual(actual: lines[8], expected: "2026-12-14 (月) 来週", name: "日曜: 来週の月曜")
  expectEqual(actual: lines[13], expected: "2026-12-19 (土) 来週", name: "日曜: 来週の最後の土曜")
  expectEqual(actual: lines[14], expected: "2026-12-20 (日) 再来週", name: "日曜: 再来週の最初の日曜")
  expectEqual(actual: lines[20], expected: "2026-12-26 (土) 再来週", name: "日曜: 再来週の最後の土曜")
  expectEqual(actual: lines[21], expected: "2026-12-27 (日)", name: "日曜: 3 週間後の日曜は週の呼び方なし")
}

// 今日が土曜 (週の最後の日): 今週は今日だけで、明日の日曜から来週になる
do {
  let lines = dateListLines(year: 2026, month: 12, day: 12)
  expectEqual(actual: lines[0], expected: "2026-12-12 (土) 今日 今週", name: "土曜: 今日")
  expectEqual(actual: lines[1], expected: "2026-12-13 (日) 明日 来週", name: "土曜: 明日の日曜は来週")
  expectEqual(actual: lines[7], expected: "2026-12-19 (土) 来週", name: "土曜: 来週の最後の土曜")
  expectEqual(actual: lines[8], expected: "2026-12-20 (日) 再来週", name: "土曜: 再来週の最初の日曜")
  expectEqual(actual: lines[14], expected: "2026-12-26 (土) 再来週", name: "土曜: 再来週の最後の土曜")
  expectEqual(actual: lines[15], expected: "2026-12-27 (日)", name: "土曜: 3 週目の日曜から週の呼び方なし")
  expectEqual(actual: lines[21], expected: "2027-01-02 (土)", name: "土曜: 最後の行は 21 日後で年をまたぐ")
}

// 月・年をまたぐ: 2026-12-28 (月) から 4 日後が 2027-01-01
do {
  let lines = dateListLines(year: 2026, month: 12, day: 28)
  expectEqual(actual: lines[3], expected: "2026-12-31 (木) 今週", name: "年末: 大晦日")
  expectEqual(actual: lines[4], expected: "2027-01-01 (金) 今週", name: "年末: 元日は西暦の翌年")
  expectEqual(actual: lines[6], expected: "2027-01-03 (日) 来週", name: "年末: 年をまたいだ日曜から来週")
}

// うるう年: 2028-02-28 (月) の翌日が 2028-02-29
do {
  let lines = dateListLines(year: 2028, month: 2, day: 28)
  expectEqual(actual: lines[1], expected: "2028-02-29 (火) 明日 今週", name: "うるう年: 2 月 29 日")
  expectEqual(actual: lines[2], expected: "2028-03-01 (水) 明後日 今週", name: "うるう年: 3 月 1 日")
}

// 端末の暦法が和暦・仏暦でも、年は西暦で書く
do {
  expectEqual(
    actual: dateListLines(year: 2026, month: 12, day: 6, identifier: .japanese).first,
    expected: "2026-12-06 (日) 今日 今週",
    name: "和暦の端末でも西暦の年"
  )
  expectEqual(
    actual: dateListLines(year: 2026, month: 12, day: 6, identifier: .buddhist).first,
    expected: "2026-12-06 (日) 今日 今週",
    name: "仏暦の端末でも西暦の年"
  )
}

/// AIGuide.weekdayDate が返す日を yyyy-MM-dd で返す。nil の時は nil
func weekdayDateText(text: String, year: Int, month: Int, day: Int) -> String? {
  let (today, calendar) = todayAndCalendar(year: year, month: month, day: day, identifier: .gregorian)
  let formatter = DateFormatter()
  formatter.calendar = calendar
  formatter.timeZone = calendar.timeZone
  formatter.dateFormat = "yyyy-MM-dd"
  return AIGuide.weekdayDate(text: text, today: today, calendar: calendar).map { formatter.string(from: $0) }
}

// AIGuide.weekdayDate: 「来週」「再来週」の無い曜日は、明日から 7 日後までのその曜日の日
do {
  // 2026-12-16 は水曜
  expectEqual(actual: weekdayDateText(text: "金曜日まで休む", year: 2026, month: 12, day: 16), expected: "2026-12-18", name: "水曜: 今週の金曜")
  expectEqual(actual: weekdayDateText(text: "月曜日まで休む", year: 2026, month: 12, day: 16), expected: "2026-12-21", name: "水曜: 次の月曜は週をまたぐ")
  expectEqual(actual: weekdayDateText(text: "木曜から飲む", year: 2026, month: 12, day: 16), expected: "2026-12-17", name: "水曜: 明日の木曜")
  expectEqual(actual: weekdayDateText(text: "水曜まで休む", year: 2026, month: 12, day: 16), expected: "2026-12-23", name: "水曜: 今日と同じ曜日は 7 日後")
  expectEqual(actual: weekdayDateText(text: "火曜まで休む", year: 2026, month: 12, day: 16), expected: "2026-12-22", name: "水曜: 昨日と同じ曜日は 6 日後")
  // 2026-12-28 は月曜。年をまたぐ
  expectEqual(actual: weekdayDateText(text: "金曜まで休む", year: 2026, month: 12, day: 28), expected: "2027-01-01", name: "年末の月曜: 金曜は翌年")
}

// AIGuide.weekdayDate: 「来週」「再来週」は dateList と同じ日曜始まりの週で数える
do {
  expectEqual(actual: weekdayDateText(text: "来週の月曜から再開", year: 2026, month: 12, day: 16), expected: "2026-12-21", name: "水曜: 来週の月曜")
  expectEqual(actual: weekdayDateText(text: "来週の月曜から再開", year: 2026, month: 12, day: 6), expected: "2026-12-14", name: "日曜: 来週の月曜は 8 日後")
  expectEqual(actual: weekdayDateText(text: "来週の日曜まで休む", year: 2026, month: 12, day: 12), expected: "2026-12-13", name: "土曜: 来週の日曜は明日")
  expectEqual(actual: weekdayDateText(text: "再来週の水曜から飲む", year: 2026, month: 12, day: 16), expected: "2026-12-30", name: "水曜: 再来週の水曜")
  expectEqual(actual: weekdayDateText(text: "来週の月曜から再開", year: 2026, month: 12, day: 28), expected: "2027-01-04", name: "年末の月曜: 来週の月曜は翌年")
}

// AIGuide.weekdayDate: 曜日が無い・2 つ以上ある時は nil
do {
  expectEqual(actual: weekdayDateText(text: "明日まで休む", year: 2026, month: 12, day: 16) ?? "nil", expected: "nil", name: "曜日が無い")
  expectEqual(actual: weekdayDateText(text: "月曜から金曜まで休む", year: 2026, month: 12, day: 16) ?? "nil", expected: "nil", name: "曜日が 2 つ")
}

if failureCount > 0 {
  print("\(failureCount) failure(s)")
  exit(1)
}
print("All AIGuide.dateList tests passed")
