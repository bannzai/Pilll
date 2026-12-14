import Foundation
#if canImport(FoundationModels)
import FoundationModels
#endif

/// 利用者が書いた文章を端末内の言語モデル (Foundation Models の SystemLanguageModel) に渡し、頼まれた操作と値を読み取る。
/// 読み取った値は Dart 側 (lib/features/ai_guide/) が検証し、既存の入力画面に入れて利用者に確認させる。ここでは保存しない。
/// Private Cloud Compute のモデルは、entitlement (com.apple.developer.private-cloud-compute) が無いと最初の送信で fatal error になるため使っていない
/// https://developer.apple.com/documentation/foundationmodels/detecting-available-apple-foundation-models
enum AIGuide {
  /// 端末内の言語モデルを今この端末で使えるか。Simulator・iOS 26 未満・Apple Intelligence に対応しない端末・Apple Intelligence が無効・モデルの準備中は false
  static func isAvailable() -> Bool {
    // Simulator は availability を信用せず false にする。GitHub Actions の macOS Runner の Simulator (iOS 26.4) では availability が available を返したのに、
    // 「今日は15番にして」の生成が GenerationError (NSError の code -1。公開されている case の code は 0 から 7) で失敗した (qa-20261211-0300 の QA)
    #if !targetEnvironment(simulator) && canImport(FoundationModels)
    if #available(iOS 26.0, *) {
      if case .available = SystemLanguageModel.default.availability {
        return true
      }
    }
    #endif
    return false
  }
}

#if canImport(FoundationModels)
/// 利用者の文が頼んでいる操作。rawValue は Dart 側の aiGuideProposal が読む
@available(iOS 26.0, *)
@Generable
enum AIGuideOperation: String {
  case changeTodayPillNumber
  case beginRestDuration
  case endRestDuration
  case unsupported
}

/// 操作の分類だけをモデルに答えさせるための型。値の取り出しと分けるのは、1 つの型で操作と値を同時に答えさせると端末内のモデルが操作を取り違えたため
/// (2026-12-06 に macOS 27.0 の SystemLanguageModel で日本語の文を試し、1 つの型では 13 文のうち 6 文、分けた形では 24 文のうち 3 文を誤った)
@available(iOS 26.0, *)
@Generable
struct AIGuideOperationAnswer {
  /// 文が頼んでいる操作
  var operation: AIGuideOperation
}

/// 「今日飲むピル番号の変更」で文から取り出す値
@available(iOS 26.0, *)
@Generable
struct AIGuideTodayPillNumberAnswer {
  /// 何枚目のピルシートか (1 始まり)。文に書かれていない時は nil
  @Guide(description: "「◯枚目」「◯シート目」と書かれている時の ◯。書かれていなければ null")
  var pillSheetNumber: Int?
  /// 文に書かれたピルの番号。連番の表示ではピルシートをまたいだ番号のことがあり、どちらかは Dart 側の aiGuideProposal が決める
  @Guide(description: "「◯番」と書かれている ◯")
  var pillNumberInPillSheet: Int
}

/// 服用お休みの終わりが文にどう書かれているか。rawValue は Dart 側の aiGuideProposal が読む
@available(iOS 26.0, *)
@Generable
enum AIGuideRestDurationEndKind: String {
  case notSpecified
  case dayCount
  case lastRestDate
  case resumeDate
}

/// 「服用お休みの開始」で文から取り出す値。日数から日付を計算させるとモデルが誤るため、書かれた形のまま取り出し、服用再開予定日への換算は Dart 側で行う
@available(iOS 26.0, *)
@Generable
struct AIGuideBeginRestDurationAnswer {
  /// 服用お休みの終わりが文にどう書かれているか
  @Guide(description: "お休みの終わりの書き方。notSpecified: 終わりが書かれていない。dayCount: 「◯日間」「◯週間」と期間で書かれている。lastRestDate: 「◯日まで休む」と最後に休む日が書かれている。resumeDate: 「◯日から再開」「◯日から飲む」と再開する日が書かれている")
  var endKind: AIGuideRestDurationEndKind
  /// 休む日数。endKind が dayCount の時だけ使う
  @Guide(description: "endKind が dayCount の時の日数。1週間は 7。それ以外は null")
  var dayCount: Int?
  /// 最後に休む日か、服用を再開する日 (yyyy-MM-dd)。どちらかは endKind が決め、endKind が lastRestDate か resumeDate の時だけ使う
  @Guide(description: "endKind が lastRestDate か resumeDate の時の日付 (yyyy-MM-dd)。それ以外は null")
  var date: String?
}

@available(iOS 26.0, *)
extension AIGuide {
  /// 文がどの操作を頼んでいるかを選ばせる指示文
  private static let operationInstructions = """
  ピルの服用管理アプリで、利用者の文がどの操作を頼んでいるかを 1 つ選ぶ。
  - changeTodayPillNumber: 今日飲むピルの番号を変える。例: 「今日は15番にして」「番号を7に変更」「今日飲むのは2枚目の3番」
  - beginRestDuration: 服用お休み (休薬) をこれから始める。例: 「今日から休薬したい」「5日間お休みします」「12月10日まで休む」「来週の月曜から再開するのでそれまでお休み」
  - endRestDuration: 服用お休みを終えて、服用を再開する。例: 「服用を再開する」「休薬おわり」「今日からまた飲みます」「お休みをやめる」
  - unsupported: 上のどれでもない。例: 「生理を記録して」「通知の時間を変えて」「こんにちは」
  """

  /// 文から今日飲むピルの番号を取り出させる指示文
  private static let todayPillNumberInstructions = """
  利用者の文から、今日飲むピルの番号を取り出す。文に書かれていない値は null にする。
  例: 「今日は15番にして」→ pillSheetNumber: null, pillNumberInPillSheet: 15
  例: 「今日飲むのは2枚目の3番です」→ pillSheetNumber: 2, pillNumberInPillSheet: 3
  """

  /// [today] から 3 週間分の日付を、曜日と「今日」「明日」「来週」の呼び方を添えて 1 行ずつ並べる。
  /// 「来週の月曜」のような相対的な日付をモデルに計算させず、一覧から選ばせるため。
  /// 週は日曜始まりで数える。月曜始まりも試したが、2026-12-06 (日曜) を今日にした「来週の月曜から再開」で、
  /// 一覧のどの月曜でもない 12-09 を選んだ (日曜始まりでは 12-14 を選んだ)
  static func dateList(today: Date, calendar: Calendar) -> String {
    let formatter = DateFormatter()
    // 年は西暦で書く。端末の暦法が和暦・仏暦だと calendar の年が元号の年・仏暦の年になり、モデルが返す日付を Dart 側の DateTime.tryParse が西暦として誤って読むため
    formatter.calendar = Calendar(identifier: .gregorian)
    formatter.timeZone = calendar.timeZone
    formatter.locale = Locale(identifier: "ja_JP")
    formatter.dateFormat = "yyyy-MM-dd (E)"
    // weekday は日曜が 1。日曜を 0 にした、今日の週の中の位置
    let todayOffsetFromSunday = calendar.component(.weekday, from: today) - 1
    return (0...21).compactMap { offset -> String? in
      guard let date = calendar.date(byAdding: .day, value: offset, to: today) else {
        return nil
      }
      // 呼び方の無い日 (3 日後以降・3 週間後以降) は、日付と曜日だけの行にするため空文字にする
      return formatter.string(from: date)
        + ([0: " 今日", 1: " 明日", 2: " 明後日"][offset] ?? "")
        + ([0: " 今週", 1: " 来週", 2: " 再来週"][(todayOffsetFromSunday + offset) / 7] ?? "")
    }.joined(separator: "\n")
  }

  /// 文から服用お休みの終わりの書き方を取り出させる指示文を返す。[today] からの日付の一覧を含む
  private static func beginRestDurationInstructions(today: Date, calendar: Calendar) -> String {
    """
    利用者の文から、服用お休み (休薬) の終わりの書き方を取り出す。文に書かれていない値は null にする。日付は下の一覧から選ぶ。
    例: 「今日から休薬したい」→ endKind: notSpecified
    例: 「3日間お休み」→ endKind: dayCount, dayCount: 3
    例: 「明日まで休む」→ endKind: lastRestDate, date: 明日の日付
    例: 「明後日から再開」→ endKind: resumeDate, date: 明後日の日付
    日付の一覧:
    \(dateList(today: today, calendar: calendar))
    """
  }

  /// [text] が頼んでいる操作と値を読み取り、MethodChannel で Dart に返す形 (文字列と数値だけの辞書) にする。
  /// 同じ文には同じ結果を返すよう、もっとも確率の高い語を選ぶ生成 (greedy) にしている
  static func answer(text: String, today: Date, calendar: Calendar) async throws -> [String: Any] {
    // iOS 27 の SDK では init(samplingMode:) への置き換えを促す警告が出る。CI (macos-26 の runner) の iOS 26 の SDK には init(samplingMode:) が無いため、両方でビルドできる init(sampling:) を使う
    let options = GenerationOptions(sampling: .greedy)
    let operation = try await LanguageModelSession(instructions: operationInstructions)
      .respond(to: text, generating: AIGuideOperationAnswer.self, options: options)
      .content.operation
    var answer: [String: Any] = ["operation": operation.rawValue]
    switch operation {
    case .changeTodayPillNumber:
      let todayPillNumber = try await LanguageModelSession(instructions: todayPillNumberInstructions)
        .respond(to: text, generating: AIGuideTodayPillNumberAnswer.self, options: options)
        .content
      answer["pillNumberInPillSheet"] = todayPillNumber.pillNumberInPillSheet
      if let pillSheetNumber = todayPillNumber.pillSheetNumber {
        answer["pillSheetNumber"] = pillSheetNumber
      }
    case .beginRestDuration:
      let beginRestDuration = try await LanguageModelSession(instructions: beginRestDurationInstructions(today: today, calendar: calendar))
        .respond(to: text, generating: AIGuideBeginRestDurationAnswer.self, options: options)
        .content
      answer["endKind"] = beginRestDuration.endKind.rawValue
      if let dayCount = beginRestDuration.dayCount {
        answer["dayCount"] = dayCount
      }
      if let date = beginRestDuration.date {
        answer["date"] = date
      }
    case .endRestDuration, .unsupported:
      break
    }
    return answer
  }
}
#endif
