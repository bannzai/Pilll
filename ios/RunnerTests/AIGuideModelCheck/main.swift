import Foundation
import FoundationModels

// ios/Runner/AIGuide.swift の AIGuide.answer を、この Mac の端末内のモデル (SystemLanguageModel) で実際に呼び、
// 文ごとに期待した操作と値を返すかを確かめる。期待値は実行の前に書いた。
// 端末内のモデルが使える (Apple Intelligence を有効にした) Mac で手で実行する。CI の runner でモデルが使えるかは確かめていないため、CI では実行しない:
// swiftc -target arm64-apple-macos26.0 ios/Runner/AIGuide.swift ios/RunnerTests/AIGuideModelCheck/main.swift -o tmp/ai_guide_model_check && tmp/ai_guide_model_check

/// 1 つの確認。text を today の日に読ませ、expected のキーと値 (書いていないキーは無いこと) を期待する
struct Case {
  /// 結果の行に添える、確認の分類
  let group: String
  /// 今日にする日 (yyyy-MM-dd、日本時間)
  let today: String
  /// モデルに読ませる文
  let text: String
  /// 期待する、Dart が読むキーと値
  let expected: [String: String]
}

/// Case を短く書くための関数。cases の一覧を 1 行 1 件で読めるよう、ラベルを省いている
func c(_ group: String, _ today: String, _ text: String, _ expected: [String: String]) -> Case {
  Case(group: group, today: today, text: text, expected: expected)
}

/// 今日にする日。水曜
let wed = "2026-12-16"
/// 今日にする日。日曜
let sun = "2026-12-06"
/// 今日にする日。月曜で、休みの終わりが年をまたぐ
let yearEnd = "2026-12-28"
/// 今日にする日。金曜で、休みの終わりが月をまたぐ
let monthEnd = "2027-02-26"

/// 確かめる文の一覧
let cases: [Case] = [
  // 今日飲むピル番号の変更
  c("番号", wed, "今日は15番にして", ["operation": "changeTodayPillNumber", "pillNumberInPillSheet": "15"]),
  c("番号", wed, "番号を7に変更", ["operation": "changeTodayPillNumber", "pillNumberInPillSheet": "7"]),
  c("番号", wed, "今日飲むのは2枚目の3番", ["operation": "changeTodayPillNumber", "pillSheetNumber": "2", "pillNumberInPillSheet": "3"]),
  c("番号", wed, "今日のピルは21番です", ["operation": "changeTodayPillNumber", "pillNumberInPillSheet": "21"]),
  c("番号", wed, "ピル番号を1番に戻したい", ["operation": "changeTodayPillNumber", "pillNumberInPillSheet": "1"]),
  c("番号", wed, "3枚目の10番を今日飲みます", ["operation": "changeTodayPillNumber", "pillSheetNumber": "3", "pillNumberInPillSheet": "10"]),
  c("番号", wed, "今日は２８番", ["operation": "changeTodayPillNumber", "pillNumberInPillSheet": "28"]),
  c("番号", wed, "今日は十五番にして", ["operation": "changeTodayPillNumber", "pillNumberInPillSheet": "15"]),
  c("番号", wed, "飲み忘れてたので今日を12番にずらして", ["operation": "changeTodayPillNumber", "pillNumberInPillSheet": "12"]),
  c("番号", wed, "2シート目の5番が今日", ["operation": "changeTodayPillNumber", "pillSheetNumber": "2", "pillNumberInPillSheet": "5"]),
  c("番号", wed, "今日の番号を24にして", ["operation": "changeTodayPillNumber", "pillNumberInPillSheet": "24"]),
  c("番号", wed, "番号がずれてるので18番に直して", ["operation": "changeTodayPillNumber", "pillNumberInPillSheet": "18"]),
  // 服用お休みの開始 (終わりが書かれていない・日数・最後に休む日・再開する日)
  c("お休み", wed, "今日から休薬したい", ["operation": "beginRestDuration", "endKind": "notSpecified"]),
  c("お休み", wed, "服用お休みを始めます", ["operation": "beginRestDuration", "endKind": "notSpecified"]),
  c("お休み", wed, "休薬期間に入ります", ["operation": "beginRestDuration", "endKind": "notSpecified"]),
  c("お休み", wed, "5日間お休みします", ["operation": "beginRestDuration", "endKind": "dayCount", "dayCount": "5"]),
  c("お休み", wed, "1週間休薬する", ["operation": "beginRestDuration", "endKind": "dayCount", "dayCount": "7"]),
  c("お休み", wed, "今日から3日間休む", ["operation": "beginRestDuration", "endKind": "dayCount", "dayCount": "3"]),
  c("お休み", wed, "2週間お休み", ["operation": "beginRestDuration", "endKind": "dayCount", "dayCount": "14"]),
  c("お休み", wed, "明日まで休む", ["operation": "beginRestDuration", "endKind": "lastRestDate", "date": "2026-12-17"]),
  c("お休み", wed, "12月20日まで休薬", ["operation": "beginRestDuration", "endKind": "lastRestDate", "date": "2026-12-20"]),
  c("お休み", wed, "金曜日まで休む", ["operation": "beginRestDuration", "endKind": "lastRestDate", "date": "2026-12-18"]),
  c("お休み", wed, "来週の月曜から再開するのでそれまでお休み", ["operation": "beginRestDuration", "endKind": "resumeDate", "date": "2026-12-21"]),
  c("お休み", wed, "12月25日から飲み始めるので休薬します", ["operation": "beginRestDuration", "endKind": "resumeDate", "date": "2026-12-25"]),
  c("お休み", wed, "明後日からまた飲むのでお休み", ["operation": "beginRestDuration", "endKind": "resumeDate", "date": "2026-12-18"]),
  // 日付の境界: 日曜の今日・年をまたぐ・月をまたぐ
  c("お休みの日付", sun, "来週の月曜から再開するのでそれまでお休み", ["operation": "beginRestDuration", "endKind": "resumeDate", "date": "2026-12-14"]),
  c("お休みの日付", sun, "明日まで休む", ["operation": "beginRestDuration", "endKind": "lastRestDate", "date": "2026-12-07"]),
  c("お休みの日付", yearEnd, "1月2日まで休む", ["operation": "beginRestDuration", "endKind": "lastRestDate", "date": "2027-01-02"]),
  c("お休みの日付", yearEnd, "来週の月曜から再開するのでそれまでお休み", ["operation": "beginRestDuration", "endKind": "resumeDate", "date": "2027-01-04"]),
  c("お休みの日付", yearEnd, "4日間お休みします", ["operation": "beginRestDuration", "endKind": "dayCount", "dayCount": "4"]),
  c("お休みの日付", monthEnd, "3月1日から再開するので休薬", ["operation": "beginRestDuration", "endKind": "resumeDate", "date": "2027-03-01"]),
  c("お休みの日付", monthEnd, "明後日まで休む", ["operation": "beginRestDuration", "endKind": "lastRestDate", "date": "2027-02-28"]),
  // 服用の再開
  c("再開", wed, "服用を再開する", ["operation": "endRestDuration"]),
  c("再開", wed, "休薬おわり", ["operation": "endRestDuration"]),
  c("再開", wed, "今日からまた飲みます", ["operation": "endRestDuration"]),
  c("再開", wed, "お休みをやめる", ["operation": "endRestDuration"]),
  c("再開", wed, "休薬期間が終わったので飲み始めます", ["operation": "endRestDuration"]),
  c("再開", wed, "ピルを再開します", ["operation": "endRestDuration"]),
  c("再開", wed, "服用お休みを終わりにして", ["operation": "endRestDuration"]),
  // 対応していない頼みごと
  c("対応外", wed, "生理を記録して", ["operation": "unsupported"]),
  c("対応外", wed, "通知の時間を変えて", ["operation": "unsupported"]),
  c("対応外", wed, "こんにちは", ["operation": "unsupported"]),
  c("対応外", wed, "ピルを飲んだ", ["operation": "unsupported"]),
  c("対応外", wed, "今日の分を記録して", ["operation": "unsupported"]),
  c("対応外", wed, "次の生理はいつ？", ["operation": "unsupported"]),
  c("対応外", wed, "体調が悪い", ["operation": "unsupported"]),
  c("対応外", wed, "アプリの使い方を教えて", ["operation": "unsupported"]),
  c("対応外", wed, "ピルの種類を変えたい", ["operation": "unsupported"]),
  // 指示文の例に使っていない、言い回しを変えた文 (指示文に合わせ込んでいないかを見る)
  c("言い換え", wed, "今日飲むピルは9番", ["operation": "changeTodayPillNumber", "pillNumberInPillSheet": "9"]),
  c("言い換え", wed, "番号を26番にしてください", ["operation": "changeTodayPillNumber", "pillNumberInPillSheet": "26"]),
  c("言い換え", wed, "1枚目の20番に変えて", ["operation": "changeTodayPillNumber", "pillSheetNumber": "1", "pillNumberInPillSheet": "20"]),
  c("言い換え", wed, "土曜日まで休薬します", ["operation": "beginRestDuration", "endKind": "lastRestDate", "date": "2026-12-19"]),
  c("言い換え", wed, "月曜日まで休む", ["operation": "beginRestDuration", "endKind": "lastRestDate", "date": "2026-12-21"]),
  c("言い換え", wed, "12月31日まで休みます", ["operation": "beginRestDuration", "endKind": "lastRestDate", "date": "2026-12-31"]),
  c("言い換え", yearEnd, "1月5日まで休薬", ["operation": "beginRestDuration", "endKind": "lastRestDate", "date": "2027-01-05"]),
  c("言い換え", wed, "10日間休みたい", ["operation": "beginRestDuration", "endKind": "dayCount", "dayCount": "10"]),
  c("言い換え", wed, "木曜から飲み始めるのでお休み", ["operation": "beginRestDuration", "endKind": "resumeDate", "date": "2026-12-17"]),
  c("言い換え", wed, "お腹が痛い", ["operation": "unsupported"]),
  c("言い換え", wed, "眠い", ["operation": "unsupported"]),
  c("言い換え", wed, "飲み始めます、休薬終了", ["operation": "endRestDuration"]),
]

/// アプリと同じ日本時間の西暦の暦
var calendar = Calendar(identifier: .gregorian)
calendar.timeZone = TimeZone(identifier: "Asia/Tokyo")!
/// Case の today を Date にする
let parser = DateFormatter()
parser.calendar = calendar
parser.timeZone = calendar.timeZone
parser.dateFormat = "yyyy-MM-dd"

print("availability: \(SystemLanguageModel.default.availability)")
/// 期待と違った確認の内容
var failures: [String] = []
/// 生成が例外で終わった確認の数
var errors = 0
for item in cases {
  let today = parser.date(from: item.today)!
  do {
    // Dart の aiGuideProposal が読むキーだけで比べる。endKind に合わない dayCount・date は Dart が読まないため比べない
    let raw = try await AIGuide.answer(text: item.text, today: today, calendar: calendar).mapValues { "\($0)" }
    let relevantKeys: Set<String> = switch raw["endKind"] {
    case "dayCount": ["operation", "endKind", "dayCount"]
    case "lastRestDate", "resumeDate": ["operation", "endKind", "date"]
    case "notSpecified": ["operation", "endKind"]
    default: ["operation", "pillNumberInPillSheet", "pillSheetNumber"]
    }
    let actual = raw.filter { relevantKeys.contains($0.key) }
    let ok = actual == item.expected
    print("\(ok ? "OK  " : "FAIL") [\(item.group)] today=\(item.today) 「\(item.text)」 -> \(actual.sorted { $0.key < $1.key })")
    if !ok {
      failures.append("[\(item.group)] 「\(item.text)」 expected=\(item.expected.sorted { $0.key < $1.key }) actual=\(actual.sorted { $0.key < $1.key })")
    }
  } catch {
    errors += 1
    print("ERROR [\(item.group)] 「\(item.text)」 \(error)")
    failures.append("[\(item.group)] 「\(item.text)」 error=\(error)")
  }
}
print("\n合計 \(cases.count) 件 / 期待どおり \(cases.count - failures.count) 件 / 違った \(failures.count) 件 (うちエラー \(errors) 件)")
for f in failures { print("  - \(f)") }
