/// スクリーンショットのバリアント（Custom Product Page 別の構成）定義。
///
/// バリアント名 → そのバリアントで生成するページ番号の並び順。
/// CPP ごとに主役ページを先頭へ並べ替える（v1 はコピー差し替えなし・順序のみ）。
/// 設計は cpp/plan.md、ページ内容は screenshot_page.dart の 5-A 構成に対応する。
///
/// この対応表が「どのバリアントがどの順でページを並べるか」の SSOT。
/// 撮影ハーネス（test/appstore_screenshot）と generate スクリプトが参照する。
/// 出力ファイル名の index は「このリストの位置」（0 始まり）にする。
const Map<String, List<int>> screenshotVariants = {
  // 通常配信。5-A のページ順 + 服用の仕方が違う利用者への対応（8 1日2回服用 / 9 ヤーズフレックス）+
  // 機能訴求（6 カレンダー / 7 服用履歴）。
  'main': [1, 2, 3, 4, 5, 8, 9, 6, 7],
  // 飲み忘れ防止・王道: 複数回リマインド（p4）を主役に。服用漏れチェックの履歴（p7）を続ける。
  'cpp-reminder': [4, 7, 2, 1, 3, 5, 6, 8, 9],
  // 伏せた通知・独自性: 伏せた通知（p3）を主役に。
  'cpp-privacy': [3, 1, 2, 4, 5, 6, 7, 8, 9],
  // 生理管理・クロスセル: 生理管理（p5）を主役に。生理予定日が見えるカレンダー（p6）を続ける。
  'cpp-menstruation': [5, 6, 2, 1, 4, 3, 7, 8, 9],
  // ピル服用スタート・初心者: ピルシート（p2）を主役に。
  'cpp-beginner': [2, 4, 1, 3, 5, 6, 7, 8, 9],
  // 英語圏 Birth Control（en 専用）: 社会的証明（p1）→伏せた通知（p3）。
  'cpp-birthcontrol': [1, 3, 2, 4, 5, 6, 7, 8, 9],
};

/// バリアントの表示順（ページ番号リスト）を返す。未知のバリアントは null。
List<int>? screenshotVariantOrder({required String variant}) => screenshotVariants[variant];

/// 日本語のメイン商品ページに 1 枚目から並べる横長のページ番号の並び。
///
/// 先頭の 4 ページ（4 複数回リマインド / 10 ロック画面のウィジェット / 3 伏せた通知 / 5 生理管理）は、
/// 2026-12 時点で掲載していた画像（cpp/assets/ja-appstore-202607 の 1.png〜4.png）と同じ訴求を同じ順に並べる。
/// その後ろに服用の仕方が違う利用者への対応（8 1日2回服用 / 9 ヤーズフレックス）→ 機能訴求（6 カレンダー / 7 服用履歴）を続ける。
/// Simulator で撮った縦の画像を並べ替える [screenshotVariants] とは生成の経路が違う（widget test のハーネスが
/// iphone65-landscape の寸法で直接描く）ため、同じ対応表には入れない。
const List<int> japaneseLandscapePages = [4, lockScreenWidgetPage, 3, 5, 8, 9, 6, 7];

/// ロック画面のウィジェットのページ番号。日本語のメイン商品ページの横長だけに並べる。
///
/// iOS のウィジェットは今日の番号を「18番」の形で、端末の言語に関わらず日本語で表示する
/// （ios/Widget/Global.swift の displayTodayPillNumber）。ほかの言語のストアに並べると表示と言語が食い違うため、
/// [screenshotVariants] には入れず、番号を縦長のページ（1〜allScreenshotPageCount）の後ろにする。
const int lockScreenWidgetPage = 10;

/// iPhone Duo のスクリーンショットに並べるページ番号の並び。
///
/// iPhone Duo の撮影（scripts/generate_screenshots/capture_duo_screenshots.sh）は 1〜7 ページだけを撮る。
/// 8・9 ページを足した main の並びをそのまま使うと、撮っていないページを配置しようとして失敗するため、
/// 配置（scripts/generate_screenshots/organize_duo_screenshots.dart）はこの並びを使う。
const List<int> iPhoneDuoPages = [1, 2, 3, 4, 5, 6, 7];
