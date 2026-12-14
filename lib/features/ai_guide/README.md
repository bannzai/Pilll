# ai_guide

やりたい操作を文章で書くと、端末内の言語モデルが内容を読み取り、既存の入力画面を読み取った値で開く機能 (bannzai/Pilll#2209)。

## 役割

- 読み取れる操作は「今日飲むピル番号の変更」「服用お休みの開始」「服用の再開」の 3 つ
- この機能は保存しない。読み取った値は既存の入力画面・確認ダイアログの初期値になり、利用者がその画面で確定した時に、既存の処理が保存する。モデルの読み取りは誤ることがあるため (下の「読み取りの実測」)、利用者が値を見てから確定する形にしている
- 音声での入力は、キーボードの音声入力 (マイクのボタン) で行う。音声認識の実装は持たない

## 表示の条件

記録画面の設定の一覧 (`lib/features/record/components/setting/sheet.dart`) に行 (`AIGuideRow`) を出す。次のどちらかに当たる時は行を出さない。

- 端末内の言語モデルを使えない (`isAIGuideAvailableProvider` が true でない)。iOS 以外、Simulator、iOS 26 未満、Apple Intelligence に対応しない端末、Apple Intelligence が無効、モデルの準備中が当たる。Simulator を外す理由は `ios/Runner/AIGuide.swift` の `isAvailable` のコメント
- 表示言語が日本語でない。モデルへの指示文と例文が日本語で、読み取りを試したのも日本語の文だけのため

## 構成

- `ios/Runner/AIGuide.swift`: Foundation Models の `SystemLanguageModel` を呼ぶ。操作の分類と値の取り出しを別々の問い合わせに分けている (理由は同ファイルのコメント)
- `lib/native/ai_guide.dart`: MethodChannel の呼び出し (`isAIGuideAvailable`・`requestAIGuideAnswer`)
- `ai_guide_proposal.dart`: モデルの答えを今のピルシートに照らして検証し、既存の入力画面に渡せる値にする関数 (`aiGuideProposal`)。ピル番号の範囲、連番の表示での番号の読み替え、服用再開予定日の換算と範囲を見る
- `page.dart`: 文章の入力欄と読み取るボタンのページ (`AIGuidePage`)。読み取った操作ごとに、今日飲むピル番号の変更ページ (`SettingTodayPillNumberPage`)、服用お休みを始める確認のダイアログ (`showBeginManualRestDurationDialog`)、服用を再開する確認のダイアログ (`AIGuideResumeTakingConfirmDialog`) を開く

## Private Cloud Compute を使っていない理由

issue の案は Apple のサーバーのモデル (Private Cloud Compute) だが、使うには Apple に申請して付けてもらう entitlement が要り、無いまま呼ぶと最初の送信でアプリが fatal error になる (出典: https://developer.apple.com/documentation/foundationmodels/detecting-available-apple-foundation-models )。そのため申請の要らない端末内のモデルで作っている。モデルに渡す型と指示文はどちらのモデルでも同じ形で書けるため、entitlement が付いた後は `AIGuide.answer` の `LanguageModelSession` に渡すモデルを差し替えて比べられる。

## 読み取りの実測

2026-12-06 に macOS 27.0 の `SystemLanguageModel` で、`AIGuide.answer` と同じ型・指示文に日本語の 24 文を渡し、21 文を正しく読み取った。誤った 3 文は次のとおりで、どれも開いた先の画面で利用者が値を直せる。

- 「旅行なので金曜まで飲まない」: 最後に休む日 (金曜) ではなく、5 日間として取り出した
- 「28番からやり直す」: 番号に加えて、書かれていない「28 枚目」も取り出した (存在しないピルとして入力欄の下に理由が出る)
- 「3日まで休薬」: 最後に休む日 (3 日) ではなく、3 日間として取り出した

iPhone の実機での読み取りは確かめていない。

## 開発者オプション

端末内の言語モデルを使えない端末 (Simulator 等) では行が出ないため、開発用ビルドの設定タブの「文章で入力する (AIガイド)」(`lib/features/settings/components/rows/ai_guide_for_debug_row.dart`) から、モデルの答えを固定の値に差し替えてページを開ける。
