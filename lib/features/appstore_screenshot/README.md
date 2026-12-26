# appstore_screenshot

App Store 用スクリーンショットを生成するための Widget 群。

正式なストア用画像は`ScreenshotCatalogApp`をiPhone 15 Pro Max Simulatorで実描画し、
Maestroから1290×2796のPNGとして撮影する。widget test
（`test/appstore_screenshot/generate_screenshots_test.dart`）は同じWidgetを使う高速プレビューで、
レイアウト調整に使用する。日本語のメイン商品ページ用の横長（2688×1242）だけは、この寸法の Simulator が
無いため widget test がストア用画像を生成する。撮影・出力の仕組みや実行スクリプトは
`scripts/generate_screenshots/README.md`を参照。

## 役割・使い方

1 枚のスクリーンショットは次のレイヤ構造で構成する。

1. 背景（ページごとの 2 色のグラデーション。日本語のメイン商品ページ用の横長だけは、左上から光が当たる濃淡の付いたネイビーと円） … `screenshot_background.dart`
2. 上部にキャッチコピー（タイトル＋サブタイトル） … `screenshot_text.dart`
3. コード描画の iPhone フレーム（角丸・ベゼル・Dynamic Island・影） … `device_frame_overlay.dart`
4. フレーム内に論理サイズ 430×932 で描いた Mock 画面を実寸へ拡大 … `mock_screens/`

これらを組み合わせる共通コンテナが `frame_layout.dart`、ページ番号から
（背景・コピー・Mock）を合成して 1 枚分の Widget を返すのが `screenshot_page.dart`。

## ページ構成（5-A）

競合調査（`tmp/research/report.md` 5-A）の 5 枚構成 + 機能訴求 2 枚（カレンダー・服用履歴）+
服用の仕方が違う利用者への対応 2 枚（1日2回服用・ヤーズフレックス）に対応する。

| # | 役割 | Mock 画面 |
| --- | --- | --- |
| 1 | 社会的証明＋中核価値 | ピルシート画面＋通知バナー＋「14万人」バッジ |
| 2 | ピルシート UI | ピルシート画面（曜日ライン・錠番号つき） |
| 3 | 伏せた通知 | ロック画面の伏せ通知 |
| 4 | 複数回リマインド | 積み重なった通知バナー＋服用済み確認 |
| 5 | 生理管理 | 週カレンダー＋生理予定日カード |
| 6 | カレンダー | 生理予定日・次のシート開始日が見える月カレンダー |
| 7 | 服用履歴 | 服用履歴の一覧 |
| 8 | 1日2回服用 | 記録ページ（今日の 2 回のうち 1 回を服用済み。ピルマークに残りの回数） |
| 9 | ヤーズフレックス | 記録ページ（休薬明けからの通し番号。ピルシート 5 枚の連続服用） |
| 10 | ロック画面のウィジェット（日本語の横長だけ） | ロック画面の時計の下に、今日の番号を出す Pilll の丸いウィジェット |

## ファイル構成

| ファイル | 役割 |
| --- | --- |
| `screenshot_device.dart` | 出力寸法・レイアウト座標のデバイス定義 SSOT（iPhone 6.7" 縦、iPhone Duo 外側 縦・内側 横、日本語のメイン商品ページ用の iPhone 6.5" 横）と、画面の縦横比からの選択 |
| `screenshot_catalog_app.dart` | Simulator 実撮影用のカタログアプリ（Maestro からの操作と、ファイル同期による無人操作） |
| `screenshot_autoplay.dart` | ホスト側スクリプト（`capture_duo_screenshots.sh`）と Documents ディレクトリ経由で同期する無人操作の手順 |
| `screenshot_locale.dart` | arb 言語コード → ASC（fastlane）ロケール名の対応表 SSOT |
| `screenshot_variant.dart` | バリアント（CPP 別のページ並び順）の対応表 SSOT と、日本語のメイン商品ページの横長に並べるページの並び |
| `screenshot_background.dart` | ページ番号 → 背景グラデーション（2色）と、日本語のメイン商品ページ用の横長の背景（濃淡の付いたネイビーと円） |
| `screenshot_text.dart` | 言語×ページ → キャッチコピー（未定義言語はenフォールバック） |
| `device_frame_overlay.dart` | コード描画の iPhone フレームと、横長で使う立体の枠（縁・ボタン・影） |
| `frame_layout.dart` | 1 枚のレイヤ構造を組む共通コンテナ |
| `mock_screens/mock_components.dart` | Mock 共通部品（アプリアイコン・通知バナー・描画ヘルパー） |
| `mock_screens/mock_record_page_body.dart` | 渡されたピルシートグループで記録ページを再現する本体（#8・#9 が使う） |
| `mock_screens/mock_social_proof_screen.dart` | #1 社会的証明 |
| `mock_screens/mock_record_screen.dart` | #2 ピルシート画面 |
| `mock_screens/mock_lock_screen.dart` | #3 伏せた通知（ロック画面） |
| `mock_screens/mock_lock_screen_widget_screen.dart` | #10 ロック画面のウィジェット |
| `mock_screens/mock_multiple_reminder_screen.dart` | #4 複数回リマインド |
| `mock_screens/mock_menstruation_screen.dart` | #5 生理管理 |
| `mock_screens/mock_twice_daily_screen.dart` | #8 1日2回服用 |
| `mock_screens/mock_yaz_flex_screen.dart` | #9 ヤーズフレックス（連続服用） |
| `screenshot_page.dart` | ページ番号 → 1 枚分の Widget を合成 |

## 設計上の要点

- **論理サイズで描いて拡大**: Mock 画面は iPhone 相当の論理サイズ 430×932 で描き、
  フレーム内実寸へ `FittedBox` で拡大する。出力ピクセル寸法で直接描くと UI が極小になるため。
- **UI 言語とコピーの両方をロケール切替**: 撮影ハーネスが `MaterialApp.locale` と
  グローバル `L`（`lib/features/localizations/l.dart`）を対象ロケールへ差し替える。
  Mock 画面はフォントファミリーを明示せず、ハーネスが言語ごとに設定するテーマの
  `fontFamily` / `fontFamilyFallback` を継承する（CJK の字形を言語ごとに正しく出すため）。
  スクリーンショット固有のキャッチコピーはMockに渡す`lang`で切り替え、通知や日付などの
  アプリUI文言はARB・`DateTimeFormatter`から取得する。
- **タイトルの折り返し**: タイトルは明示改行（`\n`）だけで改行し、幅を超える行は
  `FittedBox(scaleDown)` で縮小して語中折り返しを防ぐ。
- **本番部品の再利用と豆腐回避**: ピルシートは本番の円マーク部品（`NormalPillMark` 等）で構成する。
  ただし flutter test 環境では SVG アセットと Material Icons が解決されず豆腐になるため、
  チェックマーク・タブ・バッジ等の記号は `CustomPainter` / `Container` で自前描画する。
  通知本文の絵文字は NotoEmoji フォントで描画する。

## 拡張の指針

- **言語追加**: ARB、`screenshot_locale.dart`の対応表、`screenshot_text.dart`の`_copies`を更新する。
  アプリUI文言はARBを利用し、Mock内に言語別文言を重複定義しない。
- **ページ追加**: `mock_screens/` に専用 Mock を追加し、`screenshot_page.dart` の
  `_mockScreen` と `screenshot_variant.dart` の並び順を更新する。
- **バリアント追加**: `screenshot_variant.dart` に「名前 → ページ並び順」を追記する。
- **デバイス追加**: `screenshot_device.dart` に同じフィールド構成で別インスタンスを追加する。Simulator に載せて撮るデバイスは `all` に加える
  （Simulator に無い寸法で widget test のハーネスからだけ使うデバイスは `all` に入れない。例: iPhone 6.5" 横）。
  帯とフレームの座標を直接持つため、縦（帯が上・フレームが下）と横（帯が左・フレームが右）のどちらも
  `frame_layout.dart` を変えずに定義できる。カタログアプリの全画面プレビューは載っている画面の縦横比で
  `all` から選ぶため、`all` に加えたデバイスは Simulator の機種を変えるだけで撮れる。
