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

/// 日本語のメイン商品ページで、掲載中の横長 4 枚（cpp/assets/ja-appstore-202607）の後ろに続ける横長のページ番号の並び。
///
/// 掲載中の 4 枚（複数回リマインド・ロック画面・伏せた通知・生理管理）と内容が重ならないページだけを、
/// 服用の仕方が違う利用者への対応（8 1日2回服用 / 9 ヤーズフレックス）→ 機能訴求（6 カレンダー / 7 服用履歴）の順に並べる。
/// Simulator で撮った縦の画像を並べ替える [screenshotVariants] とは生成の経路が違う（widget test のハーネスが
/// iphone65-landscape の寸法で直接描く）ため、同じ対応表には入れない。
const List<int> japaneseLandscapeExtraPages = [8, 9, 6, 7];

/// 掲載中の横長スクリーンショットの枚数。[japaneseLandscapeExtraPages] の出力ファイルの番号をこの次から振るために使う。
/// 枚数は cpp/assets/ja-appstore-202607 のファイル数（1.png〜4.png）。
const int japaneseLandscapeLiveScreenshotCount = 4;

/// iPhone Duo のスクリーンショットに並べるページ番号の並び。
///
/// iPhone Duo の撮影（scripts/generate_screenshots/capture_duo_screenshots.sh）は 1〜7 ページだけを撮る。
/// 8・9 ページを足した main の並びをそのまま使うと、撮っていないページを配置しようとして失敗するため、
/// 配置（scripts/generate_screenshots/organize_duo_screenshots.dart）はこの並びを使う。
const List<int> iPhoneDuoPages = [1, 2, 3, 4, 5, 6, 7];
